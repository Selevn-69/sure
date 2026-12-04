require "test_helper"

class Zakat::RulingsTest < ActiveSupport::TestCase
  test "every category has a valid, sourced ruling in every madhhab" do
    Zakat::Rulings::CATEGORIES.each do |category|
      Zakat::Rulings::MADHHABS.each do |madhhab|
        ruling = Zakat::Rulings.find(category: category, madhhab: madhhab)

        assert_includes Zakat::Rulings::TREATMENTS, ruling.treatment, "#{category}/#{madhhab}"
        assert ruling.source.present?, "#{category}/#{madhhab}"
      end
    end
  end

  test "worn jewelry counts only for Hanafis" do
    assert_treatments "gold_jewelry_worn", hanafi: "count", maliki: "exempt", shafii: "exempt", hanbali: "exempt"
  end

  test "debts are deducted except for Shafi'is" do
    %w[debt_short_term debt_long_term].each do |category|
      assert_treatments category, hanafi: "deduct", maliki: "deduct", shafii: "exempt", hanbali: "deduct"
    end
  end

  test "Malikis flag loans they gave and goods waiting for a better price" do
    %w[receivable_good trade_goods_waiting].each do |category|
      assert_treatments category, hanafi: "count", maliki: "flag", shafii: "count", hanbali: "count"
    end
  end

  test "unknown categories and madhhabs raise" do
    assert_raises(KeyError) { Zakat::Rulings.find(category: "nope", madhhab: "hanafi") }
    assert_raises(KeyError) { Zakat::Rulings.find(category: "cash", madhhab: "nope") }
  end

  private
    def assert_treatments(category, expected)
      actual = expected.keys.index_with { |madhhab| Zakat::Rulings.find(category: category, madhhab: madhhab).treatment }

      assert_equal expected, actual, category
    end
end
