# The zakat category an owner gives one of their accounts.
class Zakat::Classification < ApplicationRecord
  self.table_name = "zakat_classifications"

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
    Zakat::Rulings::CATEGORIES.select { |category| category.start_with?("debt_") == account.liability? }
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
