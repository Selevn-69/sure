# The zakat category an owner gives one of their accounts: an answer to the
# question on the account form, or an override from the Zakat page. Accounts
# without one take the automatic category for their type, if it has one.
class Zakat::Classification < ApplicationRecord
  self.table_name = "zakat_classifications"

  # What Sure's account type already says about zakat. Every type is either here
  # or in QUESTIONS.
  AUTO_CATEGORIES = {
    "Depository" => "cash",
    "Investment" => "stocks_trading",
    "Crypto" => "crypto",
    "Vehicle" => "personal_use",
    "CreditCard" => "debt_short_term",
    "Loan" => "debt_long_term",
    "OtherLiability" => "debt_short_term"
  }.freeze

  # Investment subtypes that are retirement accounts. Scholars differ on zakat
  # before the money can be withdrawn, so they take the flagged pension category
  # rather than counting as traded shares.
  RETIREMENT_SUBTYPES = %w[
    401k roth_401k 403b 457b tsp ira roth_ira sep_ira simple_ira
    sipp workplace_pension_uk
    rrsp dpsp prpp lira rrif lif lrif prif rlif
    super smsf
    pillar_3a riester
    nps apy epf
    pension retirement
  ].freeze

  # Types whose zakat depends on what the owner does with them, so the account
  # form asks. Each answer is a category; these are listed first, in words that
  # fit the type, and every other category that fits follows them.
  QUESTIONS = {
    "Property" => %w[personal_use rental_property trade_goods trade_goods_waiting business_assets],
    "OtherAsset" => %w[
      gold_stored gold_jewelry_worn silver_stored silver_jewelry_worn trade_goods trade_goods_waiting
      receivable_good receivable_doubtful business_assets personal_use
    ]
  }.freeze

  # The user making the change. Required to save or destroy, so a classification
  # can't be changed without checking who is asking.
  attr_accessor :classified_by

  belongs_to :account

  # Deleting the account takes its classification with it.
  before_destroy :ensure_destroyed_by_owner, unless: :destroyed_by_association

  validates :category, inclusion: { in: Zakat::Rulings::CATEGORIES }
  validates :account_id, uniqueness: true
  validates :grams, numericality: { greater_than: 0 }, allow_nil: true
  validates :karat, numericality: { in: 1..24 }, allow_nil: true
  validates :karat, presence: true, if: -> { grams.present? }
  validates :grams, :karat, absence: true, unless: :metal
  validate :classified_by_owner
  validate :category_fits_account

  # Debts have their own categories. Any other would add a debt to the user's
  # wealth, or deduct an asset from it.
  def self.categories_for(account)
    # An account's classification column is only set when it is saved.
    liability = (account.classification || account.accountable&.classification).to_s == "liability"
    Zakat::Rulings::CATEGORIES.select { |category| category.start_with?("debt_") == liability }
  end

  # nil for a type the account form asks about.
  def self.auto_category(account)
    return "pension" if account.accountable_type == "Investment" && account.subtype.in?(RETIREMENT_SUBTYPES)

    AUTO_CATEGORIES[account.accountable_type]
  end

  # The owner's choice, or else the automatic one, or nil while unanswered.
  def self.category_for(account)
    account.zakat_classification&.category || auto_category(account)
  end

  # The answers the account form offers, or [] when it asks nothing.
  def self.answers_for(account)
    QUESTIONS.fetch(account.accountable_type, [])
  end

  # Nested attributes for an answer from an account form, or nil to leave things
  # as they are. A blank answer removes a saved one.
  def self.answer_attributes(answer, existing:, by:)
    return answer.merge(classified_by: by) if answer[:category].present?

    { id: existing.id, _destroy: true, classified_by: by } if existing
  end

  # Karat, or fineness in parts per thousand, which silver is sold by. Anything
  # above 24 can only be fineness.
  def purity=(value)
    number = BigDecimal(value.to_s, exception: false)
    self.karat = number && number > 24 ? number / 1000 * 24 : value
  end

  def purity
    return karat unless karat && metal == "silver"

    (karat / 24 * 1000).round
  end

  # "gold", "silver" or nil.
  def metal
    category.to_s[/\A(gold|silver)_/, 1]
  end

  private
    def classified_by_owner
      errors.add(:account, "can only be classified by its owner") unless account&.owned_by?(classified_by)
    end

    def ensure_destroyed_by_owner
      throw :abort unless account.owned_by?(classified_by)
    end

    def category_fits_account
      return if account.nil? || !category.in?(Zakat::Rulings::CATEGORIES)

      errors.add(:category, "doesn't fit this type of account") unless category.in?(self.class.categories_for(account))
    end
end
