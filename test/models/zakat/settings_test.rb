require "test_helper"

class Zakat::SettingsTest < ActiveSupport::TestCase
  setup do
    @user = users(:family_admin)
  end

  test "saves to the user's preferences and keeps other preferences" do
    @user.update!(preferences: { "show_balance_updates" => true })

    assert build(gold_price: "100.25", silver_price: "1.5").save

    settings = Zakat::Settings.new(User.find(@user.id))
    assert_equal "hanafi", settings.madhhab
    assert_equal Date.new(2026, 12, 1), settings.zakat_date
    assert_equal BigDecimal("100.25"), settings.price("gold").per_gram
    assert_equal BigDecimal("1.5"), settings.price("silver").per_gram
    assert @user.reload.show_balance_updates?
  end

  test "invalid settings are not saved" do
    assert_not build(madhhab: "nope").save
    assert_nil @user.reload.preferences["zakat"]
  end

  test "a user who has not set anything has no madhhab or nisab metal" do
    settings = Zakat::Settings.new(@user)

    assert_nil settings.madhhab
    assert_nil settings.nisab_metal
    assert_not settings.valid?
  end

  test "nisab metal defaults to silver for Hanafis and gold for the others" do
    defaults = Zakat::Rulings::MADHHABS.index_with { |madhhab| build(madhhab: madhhab).nisab_metal }

    assert_equal({ "hanafi" => "silver", "maliki" => "gold", "shafii" => "gold", "hanbali" => "gold" }, defaults)
  end

  test "a default nisab metal follows the madhhab but a chosen one stays" do
    build(gold_price: 100).save
    assert_equal "gold", reloaded(madhhab: "shafii").nisab_metal

    build(nisab_metal: "silver").save
    assert_equal "silver", reloaded(madhhab: "shafii").nisab_metal
  end

  test "madhhab, nisab metal and zakat date must be valid" do
    assert_invalid :madhhab, madhhab: nil
    assert_invalid :nisab_metal, nisab_metal: "copper"
    assert_invalid :zakat_date, zakat_date: nil
    assert_invalid :zakat_date, zakat_date: "2026-02-31"
  end

  test "the year is lunar unless the user picks solar" do
    assert_equal 354, build.year.days
    assert_equal 365, build(calendar: "solar").year.days
    assert_invalid :calendar, calendar: "nope"
  end

  test "prices must be numbers above 0" do
    [ 0, -1, "abc", "1,000" ].each do |price|
      assert_invalid :gold_price, gold_price: price
      assert_invalid :silver_price, silver_price: price
    end
  end

  test "only the nisab metal's price is required" do
    assert build(nisab_metal: "gold", gold_price: 100, silver_price: "").valid?
    assert_invalid :gold_price, nisab_metal: "gold", gold_price: ""
    assert_invalid :silver_price, nisab_metal: "silver", silver_price: nil
  end

  test "prices are dropped when the main currency changes" do
    build(gold_price: 100).save
    @user.family.update!(currency: "ILS")

    settings = reloaded
    assert_nil settings.price("gold")
    assert_nil settings.price("silver")
    assert_equal "hanafi", settings.madhhab
  end

  test "records when each price was entered, and only updates the one that changed" do
    travel_to(Date.new(2026, 11, 1)) { build(gold_price: "100").save }
    travel_to(Date.new(2026, 11, 30)) { reloaded(gold_price: "110", silver_price: "1").save }

    assert_equal Date.new(2026, 11, 30), reloaded.price("gold").entered_on
    assert_equal Date.new(2026, 11, 1), reloaded.price("silver").entered_on
  end

  test "a price entered more than 7 days before the zakat date is outdated" do
    { Date.new(2026, 11, 23) => true, Date.new(2026, 11, 24) => false, Date.new(2026, 12, 5) => false }.each do |entered_on, outdated|
      @user.update!(preferences: {})
      travel_to(entered_on) { build(silver_price: "1").save }

      assert_equal outdated, reloaded.price("silver").outdated, entered_on
    end
  end

  test "zakat is off until the user turns it on" do
    assert_not @user.zakat_enabled?
    assert_not Zakat::Settings.new(@user).enabled
  end

  test "turning zakat on saves the madhhab and keeps the other settings" do
    build(gold_price: "100").save

    assert Zakat::Settings.new(@user.reload).save_opt_in(enabled: "true", madhhab: "maliki")

    settings = reloaded
    assert @user.reload.zakat_enabled?
    assert_equal "maliki", settings.madhhab
    assert_equal BigDecimal("100"), settings.price("gold").per_gram

    assert Zakat::Settings.new(@user).save_opt_in(enabled: "false", madhhab: "maliki")
    assert_not @user.reload.zakat_enabled?
  end

  test "zakat can be turned on before choosing a madhhab" do
    assert Zakat::Settings.new(@user).save_opt_in(enabled: true, madhhab: "")

    assert @user.reload.zakat_enabled?
    assert_nil reloaded.madhhab
  end

  test "turning zakat on rejects an unknown madhhab" do
    settings = Zakat::Settings.new(@user)

    assert_not settings.save_opt_in(enabled: true, madhhab: "nope")
    assert settings.errors.include?(:madhhab)
    assert_not @user.reload.zakat_enabled?
  end

  test "saving the full settings keeps zakat on" do
    Zakat::Settings.new(@user).save_opt_in(enabled: true, madhhab: nil)

    assert Zakat::Settings.new(@user.reload).tap { |s| s.assign_attributes(madhhab: "hanafi", zakat_date: "2026-12-01", silver_price: "1") }.save
    assert @user.reload.zakat_enabled?
  end

  private
    def build(**attributes)
      Zakat::Settings.new(@user).tap do |settings|
        settings.assign_attributes(madhhab: "hanafi", zakat_date: "2026-12-01", silver_price: "1", **attributes)
      end
    end

    def reloaded(**attributes)
      Zakat::Settings.new(User.find(@user.id)).tap { |settings| settings.assign_attributes(attributes) }
    end

    def assert_invalid(attribute, **attributes)
      settings = build(**attributes)

      assert_not settings.valid?, attributes.inspect
      assert settings.errors.include?(attribute), "#{attributes.inspect}: #{settings.errors.full_messages.inspect}"
    end
end
