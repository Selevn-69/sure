# How one account was treated in a zakat calculation.
#
# treatment is one from the rulings matrix, or "not_calculated" with a reason.
# amount is the account's value on the zakat date, whether or not it counts.
# price is the metal price behind the amount, when there is one.
Zakat::Line = Data.define(:account, :madhhab, :category, :treatment, :source, :amount, :price, :reason) do
  def initialize(category: nil, source: nil, amount: nil, price: nil, reason: nil, **)
    super
  end

  # What this account adds to zakatable wealth.
  def contribution
    case treatment
    when "count" then amount
    when "deduct" then -amount
    else 0
    end
  end

  # The most specific explanation there is for this category.
  def rule
    return I18n.t("zakat.not_calculated.#{reason}") if reason

    I18n.t("zakat.rules.#{category}.#{madhhab}",
      default: [ :"zakat.rules.#{category}.#{treatment}", :"zakat.rules.#{treatment}" ])
  end
end
