require "test_helper"

class Zakat::ClassificationTest < ActiveSupport::TestCase
  setup do
    @owner = users(:family_admin)
    @account = accounts(:other_asset)
  end

  test "the owner can classify an account" do
    assert build(category: "gold_stored", grams: 100, karat: 21).save
    assert_equal "gold_stored", @account.reload.zakat_classification.category
  end

  test "nobody else can classify an account, even with full control" do
    member = users(:family_member)
    @account.account_shares.where(user: member).destroy_all
    @account.account_shares.create!(user: member, permission: "full_control")

    assert_invalid :account, classified_by: member
    assert_invalid :account, classified_by: nil
  end

  test "another user cannot change an existing classification" do
    build.save!
    classification = Zakat::Classification.find_by!(account: @account)

    assert_not classification.update(category: "personal_use", classified_by: users(:family_member))
    assert_equal "cash", classification.reload.category
  end

  test "only the owner can remove a classification" do
    build.save!
    classification = Zakat::Classification.find_by!(account: @account)

    assert_not classification.destroy
    classification.classified_by = users(:family_member)
    assert_not classification.destroy
    classification.classified_by = @owner
    assert classification.destroy
  end

  test "deleting an account removes its classification" do
    build.save!

    assert_difference("Zakat::Classification.count", -1) { @account.reload.destroy! }
  end

  test "category must be in the rulings matrix" do
    assert_invalid :category, category: "nope"
    assert_invalid :category, category: nil
  end

  test "karat must be between 1 and 24" do
    [ 1, 22.2, 24 ].each { |karat| assert build(category: "silver_stored", grams: 10, karat: karat).valid?, karat }
    [ 0, 0.99, 24.01, 25 ].each { |karat| assert_invalid :karat, category: "gold_stored", grams: 10, karat: karat }
  end

  test "grams must be above 0" do
    [ 0, -1 ].each { |grams| assert_invalid :grams, category: "gold_stored", grams: grams, karat: 24 }
  end

  test "grams need a karat, but gold can be recorded by value alone" do
    assert_invalid :karat, category: "gold_stored", grams: 10
    assert build(category: "gold_stored").valid?
  end

  test "only gold and silver have grams and karat" do
    assert_invalid :grams, category: "cash", grams: 10, karat: 24
    assert_invalid :karat, category: "cash", karat: 24
  end

  test "debt categories are only for debts" do
    assert_invalid :category, category: "debt_short_term"
    assert_invalid :category, account: accounts(:credit_card), category: "cash"
    assert build(account: accounts(:credit_card), category: "debt_short_term").valid?
  end

  test "an account has one classification" do
    build.save!

    assert_invalid :account_id
  end

  private
    def build(**attributes)
      Zakat::Classification.new(account: @account, category: "cash", classified_by: @owner, **attributes)
    end

    def assert_invalid(attribute, **attributes)
      classification = build(**attributes)

      assert_not classification.valid?, attributes.inspect
      assert classification.errors.include?(attribute), classification.errors.full_messages.inspect
    end
end
