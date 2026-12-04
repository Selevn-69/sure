# The zakat category an owner gives one of their accounts.
class Zakat::Classification < ApplicationRecord
  self.table_name = "zakat_classifications"

  # The user making the change. Required on every save, so a classification
  # can't be written without checking who is asking.
  attr_accessor :classified_by

  belongs_to :account

  validates :category, inclusion: { in: Zakat::Rulings::CATEGORIES }
  validates :account_id, uniqueness: true
  validates :grams, numericality: { greater_than: 0 }, allow_nil: true
  validates :karat, numericality: { in: 1..24 }, allow_nil: true
  validates :karat, presence: true, if: -> { grams.present? }
  validates :grams, :karat, absence: true, unless: :metal
  validate :classified_by_owner
  validate :debt_category_matches_account

  # "gold", "silver" or nil.
  def metal
    category.to_s[/\A(gold|silver)_/, 1]
  end

  private
    def classified_by_owner
      errors.add(:account, "can only be classified by its owner") unless account&.owned_by?(classified_by)
    end

    # Otherwise a debt could be added to the user's wealth, or an asset deducted.
    def debt_category_matches_account
      return if account.nil? || category.blank?

      errors.add(:category, "doesn't fit this type of account") if category.start_with?("debt_") != account.liability?
    end
end
