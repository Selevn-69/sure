# Reads the zakat question on an account form. The question is only shown to
# the account's owner with zakat on, so anything else submitted is ignored.
module ZakatAnswerable
  extend ActiveSupport::Concern

  private
    # Nested attributes to merge into the account's, or {}. account is nil for
    # an account being created, which the current user will own.
    def zakat_answer_params(account)
      answer = params.dig(:account, :zakat_classification_attributes)
      return {} unless answer.respond_to?(:permit) && Current.user.zakat_enabled?
      return {} unless account.nil? || account.owned_by?(Current.user)

      attributes = Zakat::Classification.answer_attributes(
        answer.permit(:category, :grams, :purity).to_h.symbolize_keys,
        existing: account&.zakat_classification,
        by: Current.user
      )
      attributes ? { zakat_classification_attributes: attributes } : {}
    end
end
