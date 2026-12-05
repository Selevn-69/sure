require "test_helper"

# The numbered examples are the worked examples in docs/zakat/zakat-research.md.
class Zakat::CalculatorTest < ActiveSupport::TestCase
  include BalanceTestHelper, EntriesTestHelper

  ZAKAT_DATE = Date.new(2026, 12, 1)
  YEAR_START = ZAKAT_DATE - 354
  MADHHABS = Zakat::Rulings::MADHHABS

  setup do
    travel_to Date.new(2026, 12, 5)
    @user = users(:family_admin)
    # Fixture accounts would now count automatically; each test adds its own.
    @user.owned_accounts.update_all(owner_id: users(:family_member).id)
  end

  test "example 1: simple cash" do
    add_account "cash", 10_000

    assert_zakat 250, MADHHABS
  end

  test "example 2: a backdated withdrawal below the nisab" do
    account = add_account "cash", nil
    Account::OpeningBalanceManager.new(account).set_opening_balance(balance: 10_000, date: YEAR_START - 1)
    create_transaction(account: account, date: YEAR_START + 300, amount: -7_000)
    rebuild_balances(account)

    assert_zakat 425, MADHHABS

    create_transaction(account: account, date: YEAR_START + 150, amount: 7_000)
    rebuild_balances(account)

    assert_zakat 250, %w[hanafi]
    assert_zakat 0, %w[shafii hanbali maliki]
    assert_zakat 250, MADHHABS, nisab_metal: "silver"

    assert_equal YEAR_START, calculator("hanafi").hawl.starts_on
    assert_equal YEAR_START + 300, calculator("shafii").hawl.starts_on
    assert_match "start and end", calculator("hanafi").hawl.description
    assert_match "every day", calculator("shafii").hawl.description
  end

  test "example 3: debts" do
    add_account "cash", 20_000
    add_account "personal_use", 300_000, accountable: Property.new
    add_account "debt_short_term", 2_000, accountable: CreditCard.new
    add_account "debt_long_term", 150_000, accountable: Loan.new(
      subtype: "mortgage", rate_type: "fixed", interest_rate: 0, term_months: 150,
      initial_balance: 150_000, start_date: Date.new(2026, 11, 15)
    )

    assert_zakat 0, %w[hanafi hanbali maliki]
    assert_zakat 150, %w[hanafi], nisab_metal: "silver"
    assert_zakat 500, %w[shafii]
    assert_equal Money.new(6_000, "USD"), calculator("hanafi").total
  end

  test "example 4: worn and stored gold" do
    add_account "gold_jewelry_worn", 0, grams: 100, karat: 21
    bars = add_account "gold_stored", 0, grams: 100, karat: 24

    assert_zakat 468.75, %w[hanafi]
    assert_zakat 250, %w[maliki shafii hanbali]

    bars.zakat_classification.update!(grams: 50, classified_by: @user)
    assert_zakat 343.75, %w[hanafi]
    assert_zakat 0, %w[maliki shafii hanbali]
  end

  test "example 5: real estate by intent" do
    add_account "personal_use", 300_000, accountable: Property.new
    add_account "rental_property", 200_000, accountable: Property.new
    land = add_account "trade_goods_waiting", 50_000, accountable: Property.new
    add_account "cash", 5_000

    assert_zakat 1_375, %w[hanafi shafii hanbali]
    assert_zakat 0, %w[maliki]
    assert_match "when you sell", line("maliki", land).rule

    land.zakat_classification.update!(category: "personal_use", classified_by: @user)
    assert_zakat 0, MADHHABS
  end

  test "example 6: money owed to you" do
    add_account "cash", 7_000
    add_account "receivable_good", 3_000, accountable: OtherAsset.new
    doubtful = add_account "receivable_doubtful", 2_000, accountable: OtherAsset.new

    assert_zakat 250, %w[hanafi shafii hanbali]
    assert_zakat 0, %w[maliki]
    assert_equal 4, MADHHABS.map { |madhhab| line(madhhab, doubtful).rule }.uniq.size
  end

  test "example 8: two currencies at the zakat date's rate" do
    add_account "cash", 5_000
    add_account "cash", 20_000, currency: "ILS"
    ExchangeRate.create!(from_currency: "ILS", to_currency: "USD", date: ZAKAT_DATE, rate: 1 / BigDecimal("3.7"))
    ExchangeRate.create!(from_currency: "ILS", to_currency: "USD", date: Date.current, rate: 1)

    assert_zakat 260.14, MADHHABS
    assert_zakat 268.15, MADHHABS, calendar: "solar"
  end

  test "a line shows the amount, rule, madhhab, source and metal price" do
    gold = add_account "gold_stored", 0, grams: 100, karat: 21
    line = line("shafii", gold)

    assert_equal Money.new(8_750, "USD"), line.amount
    assert_equal "Counted at its value on the zakat date.", line.rule
    assert_equal "shafii", line.madhhab
    assert_match "al-Nawawi", line.source
    assert_equal Date.current, line.price.entered_on
  end

  test "every account type without an answer takes its automatic category, or waits for one" do
    accounts = {
      "Depository" => add_account(nil, 10_000),
      "Investment" => add_account(nil, 2_000, accountable: Investment.new),
      "Crypto" => add_account(nil, 1_000, accountable: Crypto.new),
      "Property" => add_account(nil, 300_000, accountable: Property.new),
      "Vehicle" => add_account(nil, 20_000, accountable: Vehicle.new),
      "OtherAsset" => add_account(nil, 4_000, accountable: OtherAsset.new),
      "CreditCard" => add_account(nil, 500, accountable: CreditCard.new),
      "Loan" => add_account(nil, 5_000, accountable: Loan.new),
      "OtherLiability" => add_account(nil, 500, accountable: OtherLiability.new)
    }
    expected = {
      "Depository" => [ "cash", "count", nil ],
      "Investment" => [ "stocks_trading", "count", nil ],
      "Crypto" => [ "crypto", "count", nil ],
      "Property" => [ nil, "not_calculated", "unanswered_property" ],
      "Vehicle" => [ "personal_use", "exempt", nil ],
      "OtherAsset" => [ nil, "not_calculated", "unanswered_other_asset" ],
      "CreditCard" => [ "debt_short_term", "deduct", nil ],
      "Loan" => [ "debt_long_term", "not_calculated", "missing_loan_schedule" ],
      "OtherLiability" => [ "debt_short_term", "deduct", nil ]
    }
    lines = calculator("hanafi").lines

    assert_equal Accountable::TYPES.sort, accounts.keys.sort
    accounts.each do |type, account|
      line = lines.find { |line| line.account == account }
      assert_equal expected.fetch(type), [ line.category, line.treatment, line.reason ], type
      assert_not line.chosen, type
      assert_no_match(/translation missing/i, line.rule, type)
    end

    # Cash, shares and crypto, less the card and the other debt. Shafi'is don't deduct debts.
    assert_zakat 300, %w[hanafi maliki hanbali]
    assert_zakat 325, %w[shafii]
  end

  test "an answer or override is the owner's choice and replaces the automatic category" do
    house = add_account "rental_property", 300_000, accountable: Property.new
    savings = add_account "pension", 10_000, accountable: Investment.new

    assert_equal [ "rental_property", true ], line("hanafi", house).then { |line| [ line.category, line.chosen ] }
    assert_equal [ "pension", "flag", true ], line("hanafi", savings).then { |line| [ line.category, line.treatment, line.chosen ] }
    assert_zakat 0, MADHHABS

    savings.zakat_classification.tap { |classification| classification.classified_by = @user }.destroy!
    assert_equal [ "stocks_trading", false ], line("hanafi", savings.reload).then { |line| [ line.category, line.chosen ] }
    assert_zakat 250, MADHHABS
  end

  test "a retirement account is flagged automatically, with the three views, and left out of the total" do
    add_account "cash", 10_000
    pension = add_account nil, 30_000, accountable: Investment.new(subtype: "401k")
    line = line("hanafi", pension)

    assert_equal [ "pension", "flag", false ], [ line.category, line.treatment, line.chosen ]
    assert_match "until you can withdraw", line.rule
    assert_match "after penalties and tax", line.rule
    assert_match "full balance every year", line.rule
    assert_match "National Zakat Foundation", line.source
    assert_zakat 250, MADHHABS
  end

  test "crypto names the scholarly disagreement and its source" do
    line = line("hanafi", add_account(nil, 1_000, accountable: Crypto.new))

    assert_match "Some fatwas say crypto isn't wealth", line.rule
    assert_match "National Zakat Foundation", line.source
    assert_match "Darul Uloom Karachi", line.source
  end

  test "accounts that can't be valued are not calculated, with the reason" do
    ExchangeRate.stubs(:find_or_fetch_rate).returns(nil)

    {
      "missing_exchange_rate" => add_account("cash", 100, currency: "ILS"),
      "missing_metal_price" => add_account("silver_stored", 0, grams: 10, karat: 24),
      "missing_balance" => add_account("cash", nil),
      "missing_loan_schedule" => add_account("debt_long_term", 100, accountable: Loan.new)
    }.each do |reason, account|
      assert_equal reason, line("hanafi", account, silver_price: "").reason
    end
  end

  test "every rule and reason has an explanation" do
    Zakat::Rulings::CATEGORIES.product(MADHHABS).each do |category, madhhab|
      treatment = Zakat::Rulings.find(category:, madhhab:).treatment
      rule = Zakat::Line.new(account: nil, madhhab:, category:, treatment:).rule

      assert_no_match(/translation missing/i, rule, "#{category}/#{madhhab}")
    end
  end

  test "uses the balance on the zakat date, not today's" do
    account = add_account "cash", 10_000
    create_balance(account: account, date: Date.current, balance: 50_000)

    assert_zakat 250, MADHHABS
  end

  test "only counts accounts the user owns" do
    account = add_account "cash", 10_000
    account.update!(owner: users(:family_member))
    account.account_shares.create!(user: @user, permission: "full_control")

    assert_zakat 0, MADHHABS
    assert_nil line("hanafi", account)
  end

  test "an account closed after the zakat date still counts" do
    account = add_account "cash", 10_000

    account.update!(status: "disabled", disabled_at: ZAKAT_DATE + 2)
    assert_zakat 250, MADHHABS

    account.update!(disabled_at: ZAKAT_DATE - 2)
    assert_zakat 0, MADHHABS
  end

  test "money moved out of an account closed during the year doesn't break the hawl" do
    old = add_account "cash", 10_000
    new = add_account "cash", nil
    create_balance(account: new, date: ZAKAT_DATE - 100, balance: 10_000)
    old.update!(status: "disabled", disabled_at: ZAKAT_DATE - 100)

    assert_zakat 250, MADHHABS
    assert_nil line("hanafi", old)
  end

  test "reports accounts whose history starts during the year" do
    add_account "cash", 10_000
    linked = add_account "cash", nil
    create_balance(account: linked, date: ZAKAT_DATE - 90, balance: 500)

    assert_equal [ linked ], calculator("hanafi").accounts_without_full_history
  end

  test "a zakat date still to come is estimated from today's balances" do
    add_account "cash", 10_000

    assert_zakat 250, MADHHABS, zakat_date: Date.current + 30
  end

  test "needs complete settings" do
    assert_raises(ArgumentError) { Zakat::Calculator.new(@user) }
  end

  private
    # A nil category leaves the account without an answer or override.
    def add_account(category, balance, accountable: Depository.new, currency: "USD", **metal)
      account = Account.create!(
        family: @user.family, owner: @user, name: category || accountable.class.name, balance: balance || 0, currency: currency, accountable: accountable
      )
      create_balance(account: account, date: ZAKAT_DATE - 365, balance: balance) if balance
      account.create_zakat_classification!(category: category, classified_by: @user, **metal) if category
      account
    end

    # What a sync does after an entry changes.
    def rebuild_balances(account)
      Balance::Materializer.new(account, strategy: :forward).materialize_balances
    end

    # Gold nisab, $100 a gram for gold and $1 for silver, as in the research.
    def calculator(madhhab, **attributes)
      settings = Zakat::Settings.new(@user)
      settings.assign_attributes(
        madhhab: madhhab, nisab_metal: "gold", zakat_date: ZAKAT_DATE, gold_price: "100", silver_price: "1", **attributes
      )
      assert settings.save, settings.errors.full_messages.inspect

      Zakat::Calculator.new(User.find(@user.id))
    end

    def line(madhhab, account, **attributes)
      calculator(madhhab, **attributes).lines.find { |line| line.account == account }
    end

    def assert_zakat(expected, madhhabs, **attributes)
      madhhabs.each do |madhhab|
        assert_equal Money.new(BigDecimal(expected.to_s), "USD"), calculator(madhhab, **attributes).zakat.for_display, madhhab
      end
    end
end
