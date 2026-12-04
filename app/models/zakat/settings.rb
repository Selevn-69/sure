# A user's zakat settings, stored under "zakat" in users.preferences.
# They are valid only when there is enough to work out the nisab.
class Zakat::Settings
  include ActiveModel::Model
  include ActiveModel::Attributes

  METALS = %w[gold silver].freeze

  attribute :madhhab, :string
  attribute :nisab_metal, :string
  attribute :zakat_date, :date
  # Per gram of pure metal, in the family's main currency. Kept as typed, because
  # a decimal attribute would read "1,000" as 1 before it could be rejected.
  attribute :gold_price
  attribute :silver_price

  validates :madhhab, inclusion: { in: Zakat::Rulings::MADHHABS }
  validates :nisab_metal, inclusion: { in: METALS }, allow_nil: true
  validates :zakat_date, presence: true
  validates :gold_price, :silver_price, numericality: { greater_than: 0 }, allow_blank: true
  validates :gold_price, presence: true, if: -> { nisab_metal == "gold" }
  validates :silver_price, presence: true, if: -> { nisab_metal == "silver" }

  def initialize(user)
    @user = user
    stored = user.preferences["zakat"] || {}
    # Prices entered in another currency would be wrong by the exchange rate.
    stored = stored.except("gold_price", "silver_price") if stored["currency"] != currency

    super(stored.except("currency"))
  end

  # The user's choice, or their madhhab's default. Only the choice is stored, so
  # the default follows a change of madhhab.
  def nisab_metal
    super.presence || Zakat::Rulings.default_nisab_metal(madhhab)
  end

  def price_per_gram(metal)
    { "gold" => gold_price, "silver" => silver_price }.fetch(metal).presence&.to_d
  end

  def currency
    @user.family.primary_currency_code
  end

  def save
    return false unless valid?

    @user.with_locked_preferences { |prefs| prefs["zakat"] = attributes.merge("currency" => currency) }
    true
  end
end
