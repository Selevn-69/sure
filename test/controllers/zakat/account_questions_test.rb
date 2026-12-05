require "test_helper"

# The zakat question on the account forms of the types whose zakat Sure can't
# tell from the type: properties and other assets.
class Zakat::AccountQuestionsTest < ActionDispatch::IntegrationTest
  setup do
    ensure_tailwind_build
    @user = users(:family_admin)
    Zakat::Settings.new(@user).save_opt_in(enabled: true, madhhab: nil)
    sign_in @user
  end

  test "new and edit forms ask only when zakat is on" do
    get new_other_asset_url
    assert_select "select[name='account[zakat_classification_attributes][category]'] option[value='receivable_good']"
    assert_select "input[name='account[zakat_classification_attributes][grams]']"

    get edit_property_url(accounts(:property))
    assert_select "select[name='account[zakat_classification_attributes][category]'] option[value='rental_property']"
    assert_select "input[name='account[zakat_classification_attributes][grams]']", count: 0

    Zakat::Settings.new(@user).save_opt_in(enabled: false, madhhab: nil)
    get new_other_asset_url
    assert_select "select[name='account[zakat_classification_attributes][category]']", count: 0
  end

  test "a property's dropdown puts its usual answers first, in plain words, then every other category" do
    get edit_property_url(accounts(:property))

    select = "select[name='account[zakat_classification_attributes][category]']"
    assert_select "#{select} optgroup[label='Usual for this kind of account'] option", count: 5
    assert_select "#{select} option[value='rental_property']", text: /Rented out to tenants/
    assert_select "#{select} option[value='business_assets']", text: /shop, office, warehouse/
    assert_select "#{select} option[value='trade_goods_waiting']", text: /holding for a better price/
    assert_select "#{select} optgroup[label='Other categories'] option[value='cash']"
  end

  test "forms for types with an automatic category don't ask" do
    get edit_depository_url(accounts(:depository))

    assert_response :success
    assert_select "select[name='account[zakat_classification_attributes][category]']", count: 0
  end

  test "a new other asset saves its answer with weight and purity" do
    post other_assets_url, params: { account: {
      name: "Gold coins", balance: 1_000, currency: "USD", accountable_type: "OtherAsset",
      zakat_classification_attributes: { category: "gold_stored", grams: "50", purity: "22" }
    } }

    classification = Account.find_by!(name: "Gold coins").zakat_classification
    assert_equal [ "gold_stored", 50, 22 ], [ classification.category, classification.grams, classification.karat ]
  end

  test "a new property saves how it is used" do
    post properties_url, params: { account: {
      name: "Flat", currency: "USD", accountable_type: "Property",
      accountable_attributes: { subtype: "condominium" },
      zakat_classification_attributes: { category: "rental_property" }
    } }

    assert_equal "rental_property", Account.find_by!(name: "Flat").zakat_classification.category
  end

  test "editing changes or clears the answer, and keeps an override the form doesn't offer" do
    property = accounts(:property)

    patch property_url(property), params: { account: { name: property.name, zakat_classification_attributes: { category: "trade_goods" } } }
    assert_equal "trade_goods", property.reload.zakat_classification.category

    patch property_url(property), params: { account: { name: property.name, zakat_classification_attributes: { category: "" } } }
    assert_nil property.reload.zakat_classification

    property.create_zakat_classification!(category: "business_assets", classified_by: @user)
    get edit_property_url(property)
    assert_select "option[value='business_assets'][selected]"
  end

  test "a bad weight is shown on the form instead of saving" do
    other_asset = accounts(:other_asset)

    patch other_asset_url(other_asset), params: { account: { zakat_classification_attributes: { category: "gold_stored", grams: "-1", purity: "21" } } }

    assert_response :unprocessable_entity
    assert_nil other_asset.reload.zakat_classification
  end

  test "answers are ignored when zakat is off" do
    Zakat::Settings.new(@user).save_opt_in(enabled: false, madhhab: nil)

    patch property_url(accounts(:property)), params: { account: { name: "Home", zakat_classification_attributes: { category: "trade_goods" } } }

    assert_equal "Home", accounts(:property).reload.name
    assert_nil accounts(:property).zakat_classification
  end

  test "someone the account is shared with can't answer for the owner" do
    member = users(:family_member)
    property = accounts(:property)
    property.account_shares.where(user: member).destroy_all
    property.account_shares.create!(user: member, permission: "full_control")
    Zakat::Settings.new(member).save_opt_in(enabled: true, madhhab: nil)
    sign_in member

    get edit_property_url(property)
    assert_select "select[name='account[zakat_classification_attributes][category]']", count: 0

    patch property_url(property), params: { account: { name: property.name, zakat_classification_attributes: { category: "trade_goods" } } }
    assert_nil property.reload.zakat_classification
  end
end
