# Values classified accounts in the main currency, on any day up to a date.
# Metal prices and exchange rates are the ones for that date throughout, so a
# change in them alone never moves an earlier day across the nisab.
class Zakat::Valuation
  attr_reader :date

  # since: the earliest day that will be asked for.
  def initialize(accounts, settings:, since:, date:)
    @accounts = accounts
    @settings = settings
    @since = since
    @date = date
    @rates = {}
  end

  # Why the account can't be valued, as a key in zakat.not_calculated, or nil.
  def problem(account)
    if weighed?(account)
      "missing_metal_price" unless metal_price(account)
    elsif balance(account, date).nil?
      "missing_balance"
    elsif rate(account.currency).nil?
      "missing_exchange_rate"
    end
  end

  # 0 before the account's first balance and once it is closed. Weighed gold and
  # silver have no history, so they are taken as held throughout.
  def amount(account, on: date)
    return 0 if closed?(account, on)
    return weighed_amount(account) if weighed?(account)

    # An overdrawn account is not negative wealth, nor an overpaid card a negative debt.
    [ balance(account, on) || 0, 0 ].max * rate(account.currency)
  end

  def metal_price(account)
    settings.price(account.zakat_classification.metal) if weighed?(account)
  end

  def rate(currency)
    @rates.fetch(currency) do
      @rates[currency] = Money.new(1, currency).exchange_to(settings.currency, date: date).amount
    rescue Money::ConversionError
      @rates[currency] = nil
    end
  end

  def closed?(account, day)
    account.disabled? && account.disabled_at.to_date <= day
  end

  # Whether the balance history reaches back to the earliest day.
  def full_history?(account)
    weighed?(account) || balance(account, since).present?
  end

  private
    attr_reader :accounts, :settings, :since

    def weighed?(account)
      account.zakat_classification&.grams.present?
    end

    def weighed_amount(account)
      classification = account.zakat_classification
      classification.grams * classification.karat / 24 * metal_price(account).per_gram
    end

    # The last balance on or before the day.
    def balance(account, day)
      history = balances.fetch(account.id, [])
      later = history.bsearch_index { |_, date, _| date > day } || history.size
      history[later - 1].last if later.positive?
    end

    # [ account_id, date, balance ] rows by account, oldest first, starting with
    # the last one on or before `since`.
    def balances
      @balances ||= begin
        scope = Balance.joins(:account).where(account_id: accounts.map(&:id)).where("balances.currency = accounts.currency")
        opening = scope.where(date: ..since).select("DISTINCT ON (balances.account_id) balances.*").order(:account_id, date: :desc)
        later = scope.where("balances.date > ? AND balances.date <= ?", since, date).order(:date)

        (opening.map { |row| [ row.account_id, row.date, row.end_balance ] } + later.pluck(:account_id, :date, :end_balance)).group_by(&:first)
      end
    end
end
