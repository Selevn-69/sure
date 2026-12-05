module ZakatHelper
  # Choices for an account's zakat category dropdown. For a type the account form
  # asks about, its usual answers come first, worded for the type, then every
  # other category that fits; otherwise one list of the categories that fit.
  def zakat_category_options(account)
    answers = Zakat::Classification.answers_for(account)
    others = Zakat::Classification.categories_for(account) - answers
    type_key = account.accountable_type.underscore
    choices = ->(categories) do
      categories.map { |category| [ t("zakat.answers.#{type_key}.#{category}", default: t("zakat.categories.#{category}")), category ] }
    end

    return choices.(others) if answers.empty?

    [ [ t("zakat.category_groups.suggested"), choices.(answers) ], [ t("zakat.category_groups.other"), choices.(others) ] ]
  end
end
