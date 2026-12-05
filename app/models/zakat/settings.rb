# A user's zakat settings, stored under "zakat" in users.preferences.
# They are valid only when there is enough to work out the nisab. Zakat is off
# until the user turns it on (see #save_opt_in).
class Zakat::Settings
  include ActiveModel::Model
  include ActiveModel::Attributes
  include ActiveModel::Dirty

  METALS = %w[gold silver].freeze
  # Metal prices move daily, so one entered earlier than this before the zakat
  # date gets a warning.
  PRICE_MAX_AGE = 7.days

  # A solar year is longer, so its rate is higher (AAOIFI 35, section 3/2/4).
  Year = Data.define(:days, :rate)
  YEARS = {
    "lunar" => Year.new(days: 354, rate: BigDecimal("0.025")),
    "solar" => Year.new(days: 365, rate: BigDecimal("0.02577"))
  }.freeze

  Price = Data.define(:metal, :per_gram, :entered_on, :outdated)

  attribute :enabled, :boolean, default: false
  attribute :madhhab, :string
  attribute :nisab_metal, :string
  attribute :zakat_date, :date
  attribute :calendar, :string, default: "lunar"
  # Per gram of pure metal, in the family's main currency. Kept as typed, because
  # a decimal attribute would read "1,000" as 1 before it could be rejected.
  attribute :gold_price
  attribute :silver_price
  # Set on save, not by the user.
  attribute :gold_price_date, :date
  attribute :silver_price_date, :date

  validates :madhhab, inclusion: { in: Zakat::Rulings::MADHHABS }
  validates :nisab_metal, inclusion: { in: METALS }, allow_nil: true
  validates :zakat_date, presence: true
  validates :calendar, inclusion: { in: YEARS.keys }
  validates :gold_price, :silver_price, numericality: { greater_than: 0 }, allow_blank: true
  validates :gold_price, presence: true, if: -> { nisab_metal == "gold" }
  validates :silver_price, presence: true, if: -> { nisab_metal == "silver" }

  def initialize(user)
    @user = user
    stored = user.preferences["zakat"] || {}
    # Prices entered in another currency would be wrong by the exchange rate.
    stored = stored.except(*METALS.flat_map { |metal| [ "#{metal}_price", "#{metal}_price_date" ] }) if stored["currency"] != currency

    super(stored.except("currency"))
    changes_applied
  end

  # The user's choice, or their madhhab's default. Only the choice is stored, so
  # the default follows a change of madhhab.
  def nisab_metal
    super.presence || Zakat::Rulings.default_nisab_metal(madhhab)
  end

  def year
    YEARS.fetch(calendar)
  end

  # nil when the user has not entered a price for the metal.
  def price(metal)
    per_gram = attributes.fetch("#{metal}_price").presence&.to_d
    return unless per_gram

    entered_on = attributes["#{metal}_price_date"]
    outdated = [ entered_on, zakat_date ].all? && entered_on < zakat_date - PRICE_MAX_AGE
    Price.new(metal: metal, per_gram: per_gram, entered_on: entered_on, outdated: outdated)
  end

  def currency
    @user.family.primary_currency_code
  end

  # Saves only whether zakat is on and the madhhab, from Preferences or
  # onboarding, so it works before the rest of the settings are filled in.
  def save_opt_in(enabled:, madhhab:)
    madhhab = madhhab.presence
    if madhhab && Zakat::Rulings::MADHHABS.exclude?(madhhab)
      errors.add(:madhhab, :inclusion, value: madhhab)
      return false
    end

    assign_attributes(enabled: enabled, madhhab: madhhab)
    @user.with_locked_preferences do |prefs|
      prefs["zakat"] = (prefs["zakat"] || {}).merge("enabled" => self.enabled == true, "madhhab" => madhhab)
    end
    changes_applied
    true
  end

  def save
    return false unless valid?

    METALS.each do |metal|
      next unless attribute_changed?("#{metal}_price")

      assign_attributes("#{metal}_price_date" => (Date.current if price(metal)))
    end

    @user.with_locked_preferences { |prefs| prefs["zakat"] = attributes.merge("currency" => currency) }
    changes_applied
    true
  end
end
