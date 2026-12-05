require "test_helper"

class ZakatsControllerTest < ActionDispatch::IntegrationTest
  include BalanceTestHelper

  setup do
    ensure_tailwind_build
    travel_to Time.zone.local(2026, 12, 5, 12)
    @user = users(:family_admin)
    @account = accounts(:depository)
    turn_on_zakat(@user)
    sign_in @user
  end

  test "requires signing in" do
    reset!
    get zakat_url
    assert_redirected_to new_session_url
  end

  test "sidebar links to the zakat page only when zakat is on" do
    get root_url
    assert_select "a[href=?]", zakat_path

    Zakat::Settings.new(@user.reload).save_opt_in(enabled: false, madhhab: nil)
    get root_url
    assert_select "a[href=?]", zakat_path, count: 0
  end

  test "sends users who haven't turned zakat on to Preferences" do
    sign_in users(:family_member)

    get zakat_url

    assert_redirected_to settings_preferences_url
    assert_equal I18n.t("zakat.not_enabled"), flash[:alert]
  end

  test "asks for settings first" do
    get zakat_url

    assert_response :success
    assert_select "a[href=?]", edit_zakat_settings_path
    assert_select "table", false
  end

  test "shows what is due and one line per account" do
    save_settings(@user)
    create_balance(account: @account, date: Date.new(2025, 1, 1), balance: 10_000)
    @account.create_zakat_classification!(category: "cash", classified_by: @user)

    get zakat_url

    assert_response :success
    assert_select "section", text: /\$250\.00/
    assert_select "section", text: /\$8,500\.00/
    assert_select "section", text: /every day of the year/
    assert_select "section", text: /December 12, 2025/
    assert_select "tr", text: /Checking Account.*You chose.*\$10,000\.00.*Counted.*Shafi'i.*al-Nawawi/m
    assert_select "tr", text: /Credit Card.*Auto.*Debts aren't deducted in the Shafi'i school/m
  end

  test "each account shows whether its category is automatic or chosen, with a way to change it" do
    save_settings(@user)
    accounts(:property).create_zakat_classification!(category: "rental_property", classified_by: @user)

    get zakat_url

    assert_select "tr", text: /Robinhood Brokerage Account.*Shares and funds you trade.*Auto.*Change/m
    assert_select "tr", text: /123 Maybe Court.*Property you rent out.*You chose.*Change/m
    assert_select "tr", text: /Collectable Account.*tell us what this asset is.*Answer/m
    assert_select "a[href=?]", edit_zakat_account_classification_path(accounts(:other_asset))
  end

  test "lines waiting for an answer offer to ask a mufti, which is a placeholder that sends nothing" do
    save_settings(@user)
    pension = accounts(:investment)
    pension.create_zakat_classification!(category: "pension", classified_by: @user)

    get zakat_url
    assert_select "a[href=?]", zakat_account_mufti_question_path(accounts(:property)), text: "Ask a mufti"
    assert_select "a[href=?]", zakat_account_mufti_question_path(pension), count: 0

    get zakat_account_mufti_question_url(pension)
    assert_response :success
    assert_match "Not implemented yet", response.body
    assert_match "Nothing you type here is saved or sent", response.body
    assert_select "textarea[name='mufti_question[question]']", text: /I follow the Shafi&#39;i madhhab|I follow the Shafi'i madhhab/
    assert_select "textarea", text: /Pension or retirement fund/
    assert_select "button[disabled]", text: /not available yet/
  end

  test "the mufti placeholder is only for your own accounts, with zakat on" do
    shared = accounts(:depository)
    shared.update!(owner: users(:family_member))
    shared.account_shares.create!(user: @user, permission: "full_control")

    get zakat_account_mufti_question_url(shared)
    assert_response :not_found

    Zakat::Settings.new(@user).save_opt_in(enabled: false, madhhab: nil)
    get zakat_account_mufti_question_url(accounts(:investment))
    assert_redirected_to settings_preferences_url
  end

  test "warns about old prices and short history" do
    travel_to(Time.zone.local(2026, 11, 1, 12)) { save_settings(@user) }
    create_balance(account: @account, date: Date.new(2026, 10, 1), balance: 10_000)
    @account.create_zakat_classification!(category: "cash", classified_by: @user)

    get zakat_url

    assert_match "The gold price was entered on November 01, 2026", response.body
    assert_match "history for Checking Account starts during this zakat year", response.body
  end

  test "shows the price and its date next to weighed gold" do
    save_settings(@user)
    accounts(:other_asset).create_zakat_classification!(category: "gold_stored", grams: 10, karat: 21, classified_by: @user)

    get zakat_url

    assert_select "tr", text: /Collectable Account.*\$875\.00.*\$100\.00 per gram, entered December 05, 2026/m
  end

  test "doesn't show accounts shared by someone else" do
    member = users(:family_member)
    turn_on_zakat(member)
    save_settings(member)
    sign_in member

    get zakat_url

    assert_response :success
    assert_no_match @account.name, css_select("main table, table").text
  end

  private
    def turn_on_zakat(user)
      assert Zakat::Settings.new(user).save_opt_in(enabled: true, madhhab: nil)
    end

    def save_settings(user)
      settings = Zakat::Settings.new(user)
      settings.assign_attributes(madhhab: "shafii", zakat_date: "2026-12-01", gold_price: "100")
      assert settings.save
    end
end
