# Works out what a user owes on the accounts they own, as of their zakat date.
# Nothing is stored, so the result always follows the current data.
class Zakat::Calculator
  # Pure metal, AAOIFI Shari'ah Standard No. 35, section 3/2/2.
  NISAB_GRAMS = { "gold" => 85, "silver" => 595 }.freeze
  RATE = BigDecimal("0.025")

  # Raised with the reason an account has no value, a key in zakat.not_calculated.
  class Unvalued < StandardError; end

  def initialize(user, settings: Zakat::Settings.new(user))
    raise ArgumentError, "zakat settings are incomplete" unless settings.valid?

    @user = user
    @settings = settings
  end

  # One per account, including those that don't count.
  def lines
    @lines ||= accounts.map { |account| line_for(account) }
  end

  def total
    lines.sum(Money.new(0, currency), &:contribution)
  end

  def nisab
    Money.new(NISAB_GRAMS.fetch(nisab_price.metal) * nisab_price.per_gram, currency)
  end

  def nisab_price
    settings.price(settings.nisab_metal)
  end

  def zakat
    total >= nisab ? total * RATE : Money.new(0, currency)
  end

  # A zakat date still to come is estimated from today's values.
  def valued_on
    [ settings.zakat_date, Date.current ].min
  end

  private
    attr_reader :user, :settings
    delegate :currency, :madhhab, to: :settings, private: true

    # Includes accounts closed since, because they held wealth on the date.
    def accounts
      owned = user.owned_accounts
      owned.visible
        .or(owned.where(status: "disabled", disabled_at: valued_on.end_of_day..))
        .includes(:zakat_classification, :accountable)
        .alphabetically
    end

    def line_for(account)
      classification = account.zakat_classification
      return Zakat::Line.new(account:, madhhab:, treatment: "not_calculated", reason: "unclassified") unless classification

      category = classification.category
      ruling = Zakat::Rulings.find(category:, madhhab:)
      line = Zakat::Line.new(account:, madhhab:, category:, treatment: ruling.treatment, source: ruling.source)

      begin
        line.with(amount: value(classification), price: metal_price(classification))
      rescue Unvalued => error
        # An account that doesn't count needs no value.
        line.treatment.in?(%w[count deduct]) ? line.with(treatment: "not_calculated", reason: error.message) : line
      end
    end

    def value(classification)
      if classification.grams
        price = metal_price(classification) || raise(Unvalued, "missing_metal_price")
        return Money.new(classification.grams * classification.karat / 24 * price.per_gram, currency)
      end

      account = classification.account
      amount = balances[account.id]&.end_balance || raise(Unvalued, "missing_balance")
      # An overdrawn account is not negative wealth, nor an overpaid card a negative debt.
      amount = [ amount, 0 ].max
      amount = [ amount, principal_due_within_a_year(account) ].min if classification.category == "debt_long_term"

      Money.new(amount, account.currency).exchange_to(currency, date: valued_on)
    rescue Money::ConversionError
      raise Unvalued, "missing_exchange_rate"
    end

    def metal_price(classification)
      settings.price(classification.metal) if classification.grams
    end

    # Interest is not deducted, so only the principal in each instalment counts.
    def principal_due_within_a_year(account)
      schedule = account.accountable.amortization_schedule if account.loan?
      raise Unvalued, "missing_loan_schedule" unless schedule

      schedule.payments
        .select { |payment| payment.date.after?(valued_on) && payment.date <= valued_on >> 12 }
        .sum { |payment| payment.principal.amount }
    end

    # The last balance of each account on or before the valuation date.
    def balances
      @balances ||= Balance.joins(:account)
        .where(account_id: accounts.reorder(nil).select(:id), date: ..valued_on)
        .where("balances.currency = accounts.currency")
        .select("DISTINCT ON (balances.account_id) balances.*")
        .order(:account_id, date: :desc)
        .index_by(&:account_id)
    end
end
