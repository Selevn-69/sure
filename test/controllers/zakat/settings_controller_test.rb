require "test_helper"

class Zakat::SettingsControllerTest < ActionDispatch::IntegrationTest
  setup do
    ensure_tailwind_build
    @user = users(:family_admin)
    sign_in @user
  end

  test "shows the form" do
    get edit_zakat_settings_url

    assert_response :success
    assert_select "select[name='zakat_settings[madhhab]']"
  end

  test "saves only the signed-in user's settings" do
    patch zakat_settings_url, params: { zakat_settings: valid_params }

    assert_redirected_to zakat_url
    assert_equal "hanafi", Zakat::Settings.new(@user.reload).madhhab
    assert_nil Zakat::Settings.new(users(:family_member)).madhhab
  end

  test "shows errors instead of saving" do
    patch zakat_settings_url, params: { zakat_settings: valid_params.merge(silver_price: "1,000") }

    assert_response :unprocessable_entity
    assert_match "Silver price is not a number", response.body
    assert_nil @user.reload.preferences["zakat"]
  end

  test "requires signing in" do
    reset!
    patch zakat_settings_url, params: { zakat_settings: valid_params }

    assert_redirected_to new_session_url
  end

  private
    def valid_params
      { madhhab: "hanafi", nisab_metal: "", zakat_date: "2026-12-01", calendar: "lunar", gold_price: "", silver_price: "1.5" }
    end
end
