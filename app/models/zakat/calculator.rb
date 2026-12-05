# Works out what a user owes on the accounts they own, as of their zakat date.
# Nothing is stored, so the result always follows the current data.
class Zakat::Calculator
  # Pure metal, AAOIFI Shari'ah Standard No. 35, section 3/2/2.
  NISAB_GRAMS = { "gold" => 85, "silver" => 595 }.freeze

  def initialize(user, settings: Zakat::Settings.new(user))
    raise ArgumentError, "zakat settings are incomplete" unless settings.valid?

    @user = user
    @settings = settings
  end

  delegate :currency, :madhhab, :zakat_date, :nisab_metal, to: :settings

  # One per account, including those that don't count.
  def lines
    @lines ||= accounts.reject { |account| valuation.closed?(account, valued_on) }.map { |account| line_for(account) }
  end

  def total
    lines.sum(Money.new(0, currency), &:contribution)
  end

  def nisab
    Money.new(NISAB_GRAMS.fetch(nisab_price.metal) * nisab_price.per_gram, currency)
  end

  def nisab_price
    settings.price(nisab_metal)
  end

  # Prices this result relies on that were entered too long before the zakat date.
  def outdated_prices
    [ nisab_price, *lines.map(&:price) ].compact.uniq.select(&:outdated)
  end

  def zakat
    hawl.complete? && total >= nisab ? total * settings.year.rate : Money.new(0, currency)
  end

  # Debts are only deducted on the zakat date, so they play no part here.
  def hawl
    @hawl ||= Zakat::Hawl.new(
      madhhab: madhhab,
      nisab: nisab.amount,
      totals: (year_start..settings.zakat_date).index_with do |day|
        counted_accounts.sum { |account| valuation.amount(account, on: day) }
      end
    )
  end

  # Their wealth before Sure's first balance is unknown and taken as 0, which can
  # make the hawl look shorter than it was.
  def accounts_without_full_history
    counted_accounts.reject { |account| valuation.full_history?(account) }
  end

  # A zakat date still to come is estimated from today's values.
  def valued_on
    [ settings.zakat_date, Date.current ].min
  end

  private
    attr_reader :user, :settings

    def year_start
      settings.zakat_date - settings.year.days
    end

    # Includes accounts closed during the year, because they held wealth until then.
    def accounts
      @accounts ||= begin
        owned = user.owned_accounts
        owned.visible
          .or(owned.where(status: "disabled", disabled_at: [ year_start, valued_on ].min.beginning_of_day..))
          .includes(:zakat_classification, :accountable)
          .alphabetically
          .to_a
      end
    end

    def counted_accounts
      @counted_accounts ||= accounts.select do |account|
        category = category_for(account)
        category && ruling(category).treatment == "count" && valuation.problem(account).nil?
      end
    end

    def valuation
      @valuation ||= Zakat::Valuation.new(accounts, settings: settings, since: [ year_start, valued_on ].min, date: valued_on)
    end

    def ruling(category)
      Zakat::Rulings.find(category:, madhhab:)
    end

    # The owner's choice, or else the automatic one for the account's type.
    def category_for(account)
      account.zakat_classification&.category || Zakat::Classification.auto_category(account)
    end

    def line_for(account)
      category = category_for(account)
      unless category
        return Zakat::Line.new(account:, madhhab:, treatment: "not_calculated", reason: "unanswered_#{account.accountable_type.underscore}")
      end

      treatment = ruling(category).treatment
      chosen = account.zakat_classification.present?
      line = Zakat::Line.new(account:, madhhab:, category:, treatment:, source: ruling(category).source, chosen:)
      long_term_debt = category == "debt_long_term"
      reason = valuation.problem(account) || ("missing_loan_schedule" if long_term_debt && loan_schedule(account).nil?)

      # An account that doesn't count needs no value.
      return treatment.in?(%w[count deduct]) ? line.with(treatment: "not_calculated", reason:) : line if reason

      amount = valuation.amount(account)
      amount = [ amount, principal_due_within_a_year(account) ].min if long_term_debt
      line.with(amount: Money.new(amount, currency), price: valuation.metal_price(account))
    end

    def loan_schedule(account)
      account.accountable.amortization_schedule if account.loan?
    end

    # Interest is not deducted, so only the principal in each instalment counts.
    def principal_due_within_a_year(account)
      principal = loan_schedule(account).payments
        .select { |payment| payment.date.after?(valued_on) && payment.date <= valued_on >> 12 }
        .sum { |payment| payment.principal.amount }

      principal * valuation.rate(account.currency)
    end
end
