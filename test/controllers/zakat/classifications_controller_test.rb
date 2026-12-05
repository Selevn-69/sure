require "test_helper"

class Zakat::ClassificationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    ensure_tailwind_build
    @owner = users(:family_admin)
    @account = accounts(:depository)
    Zakat::Settings.new(@owner).save_opt_in(enabled: true, madhhab: nil)
    sign_in @owner
  end

  test "is closed while zakat is off" do
    Zakat::Settings.new(@owner).save_opt_in(enabled: false, madhhab: nil)

    get edit_zakat_account_classification_url(@account)

    assert_redirected_to settings_preferences_url
  end

  test "the owner tags and untags an account" do
    get edit_zakat_account_classification_url(@account)
    assert_response :success

    tag_account(category: "cash")
    assert_redirected_to zakat_url
    assert_equal "cash", category

    delete zakat_account_classification_url(@account)
    assert_redirected_to zakat_url
    assert_nil category
  end

  test "an override can go back to the automatic category, and an answer can be cleared" do
    @account.create_zakat_classification!(category: "trade_goods", classified_by: @owner)
    get edit_zakat_account_classification_url(@account)
    assert_match "Use automatic: Cash and bank balance", response.body

    property = accounts(:property)
    property.create_zakat_classification!(category: "rental_property", classified_by: @owner)
    get edit_zakat_account_classification_url(property)
    assert_match "Clear answer", response.body
  end

  test "the Change dialog offers the same full, grouped list as the account form" do
    get edit_zakat_account_classification_url(accounts(:property))

    assert_select "optgroup[label='Usual for this kind of account'] option[value='rental_property']", text: /Rented out to tenants/
    assert_select "optgroup[label='Other categories'] option[value='gold_stored']"

    get edit_zakat_account_classification_url(@account)
    assert_select "optgroup", count: 0
    assert_select "option[value='cash']"
  end

  test "silver fineness is saved as karat and shown as fineness" do
    tag_account(category: "silver_stored", grams: "100", purity: "925")
    assert_equal BigDecimal("22.2"), @account.reload.zakat_classification.karat

    get edit_zakat_account_classification_url(@account)
    assert_select "input[name='zakat_classification[purity]'][value='925']"
  end

  test "gold takes karat" do
    tag_account(category: "gold_stored", grams: "100", purity: "21")

    assert_equal 21, @account.reload.zakat_classification.karat
  end

  test "changing gold to another category drops its weight" do
    tag_account(category: "gold_stored", grams: "100", purity: "21")
    tag_account(category: "cash", grams: "100", purity: "21")

    assert_equal "cash", category
    assert_nil @account.zakat_classification.grams
  end

  test "shows errors instead of saving" do
    [ { purity: "25" }, { purity: "1001" }, { purity: "abc" }, { grams: "0" } ].each do |invalid|
      tag_account(category: "gold_stored", grams: "100", purity: "21", **invalid)

      assert_response :unprocessable_entity, invalid.inspect
      assert_nil category
    end
  end

  test "someone the account is shared with can't tag or untag it, even with full control" do
    assert @account.account_shares.find_by(user: users(:family_member)).full_control?

    assert_no_access(users(:family_member))
  end

  test "a family admin can't tag or untag another member's account" do
    @account.account_shares.destroy_all
    @account.update!(owner: users(:family_member))
    @owner = users(:family_member)

    assert_no_access(users(:family_admin))
  end

  test "a user from another family can't tag or untag it" do
    assert_no_access(users(:empty))
  end

  test "requires signing in" do
    reset!
    tag_account(category: "cash")

    assert_redirected_to new_session_url
    assert_nil category
  end

  private
    def tag_account(**attributes)
      patch zakat_account_classification_url(@account), params: { zakat_classification: attributes }
    end

    def category
      @account.reload.zakat_classification&.category
    end

    def assert_no_access(user)
      @account.create_zakat_classification!(category: "cash", classified_by: @owner)
      Zakat::Settings.new(user).save_opt_in(enabled: true, madhhab: nil)
      sign_in user

      get edit_zakat_account_classification_url(@account)
      assert_response :not_found

      tag_account(category: "personal_use")
      assert_response :not_found

      delete zakat_account_classification_url(@account)
      assert_response :not_found

      assert_equal "cash", category
    end
end
