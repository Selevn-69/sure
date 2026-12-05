# Sure, explained for the zakat feature

Background for developers: how Sure stores the data the zakat feature relies on, written before it was built. **What the feature does, and its limits, are in [implementation.md](implementation.md)**; where the two differ, that one is right.

Read from the Sure code on GitHub (main branch, commit `9be8c04`, Dec 4 2026). Lines marked **[read]** come straight from the code. Lines marked **[inferred]** are my reading of how the pieces fit, which nobody has tested yet.

## 0. Words you'll see

- **Model**: a Ruby file in `app/models/` that describes one kind of thing (an account, a transaction) and its rules.
- **Table / column**: the database stores each model as a table (like a spreadsheet). Each column is one field.
- **Family**: Sure's word for a household. All data belongs to one family.
- **Account**: one "box" of money or value: a bank account, a house, a loan.
- **Entry**: one dated line inside an account (a transaction, a valuation or a trade).
- **Balance**: what an account is worth (or owes) on one specific day.
- **Sync**: a background job that recalculates an account's balance history. A "background job" is work the app does out of sight, after you click save.
- **Migration**: a small file that adds a table or column to the database.

## 1. Account types (what you can record)

Every account has: name, currency, current balance, owner, status, and a **type** (what Sure calls an "accountable"). Some types also have a **subtype** (a finer label). **[read]** `app/models/concerns/accountable.rb`, `db/schema.rb`

### Assets (things you own)

| Type | Subtypes | Extra data it stores | Zakat relevance |
|---|---|---|---|
| **Depository** (bank/cash) | cash, checking, savings, HSA, CD (fixed-term deposit), money market | Nothing beyond the balance | Cash, so zakatable in all four madhhabs. Fixed deposits: the principal counts; any interest (riba) has to be treated separately. Sure doesn't split interest from principal. |
| **Investment** | ~60, by country: brokerage, 401k, IRA, ISA, pension, mutual fund, **gold**, gold ETF, gold mutual fund, Sovereign Gold Bond, angel, trust, other... | **Holdings**: which security, how many units, price per day | Shares and funds: scholars differ on full market value vs only the zakatable assets underneath (AAOIFI Standard 35 discusses both). Pensions you can't touch: scholars differ on whether they're zakatable before you can access them. There's a **"gold" subtype**, but it records only a money value, not grams or karat. |
| **Crypto** | wallet, exchange | Holdings (coins, quantity, price) | Most contemporary fatwas treat crypto held as money or for trade as zakatable at market value. Some scholars disagree; mark it as a difference of opinion. |
| **Property** | single-family home, multi-family, condo, townhouse, apartment, **investment property**, **second home**, **plot / land**, commercial, **agricultural land** | Address, area, year built, value over time (valuations), purchase cost | **No field for intent** (own residence vs rental vs held for resale). That's the key fact for zakat: a residence has no zakat, rental property pays on the rent income (not the building) per most views, and property held for resale is zakatable at market value. "Investment property" doesn't tell rental apart from resale. |
| **Vehicle** | none | Make, model, year, mileage, purchase price and date | Personal use: no zakat. Held for resale (a dealer's stock): trade goods. No intent field. |
| **OtherAsset** | none in use (there's a column, but no list) | Nothing beyond the balance | The place to record receivables (money people owe you), physical gold or jewelry, or business stock. But nothing marks which one it is. |

### Liabilities (what you owe)

| Type | Subtypes | Extra data | Zakat relevance |
|---|---|---|---|
| **Loan** | mortgage, student, auto, home equity, line of credit, business, other | Interest rate, term in months, start date, payment schedule | Debt deduction differs by madhhab: Hanafis and Hanbalis deduct debts, Malikis deduct them from cash/gold/silver, and the Shafi'i main view does not (check this with a mentor). On long loans like a mortgage, many contemporary bodies deduct only the instalments due in the coming year. Sure can project the instalments (it has a monthly payment for fixed-rate loans). |
| **CreditCard** | credit card | Limit, minimum payment, statement day, due day | A short-term debt that's due now, so it counts where a madhhab deducts debts. |
| **OtherLiability** | none | Nothing beyond the balance | Personal debts to family and friends. No due date. |

## 2. How balances over time are stored (matters for hawl)

**[read]** `docs/llm-guides/architecture.md`, `db/schema.rb`, `app/models/entry.rb`, `app/models/account/syncer.rb`

- **Entries** are what the user types or imports. There are three kinds:
  - **Transaction**: money in or out. In the database a **negative amount is money coming in**, and a positive amount is money going out. This is a common source of bugs.
  - **Valuation**: "this account is worth X on this date" (used for houses, cars, manual accounts).
  - **Trade**: buy or sell N units of a security at a price.
- **Securities and prices**: a security is a share, fund or coin (ticker, asset class such as `commodity`, sub-class such as `precious_metal` or `cryptocurrency`). `security_prices` stores its price for each day.
- **Holdings**: for each day, how many units of each security an investment or crypto account holds, and what they're worth.
- **Balances**: **one row per account per day**, holding the start balance, inflows, outflows and end balance, plus separate cash and non-cash parts. This is the daily history hawl needs: you can ask "was the total above nisab on every day of the year" or "at the start and the end" straight from this table.
- **Sync (recalculation)**: whenever an entry is created, edited or deleted, `Entry#sync_account_later` queues a sync that **starts from the earliest date that changed**. A backdated edit from 8 months ago rebuilds that account's balances from that day forward. Imports call `family.sync_later` when they finish. When a sync is done, the family's `latest_sync_activity_at` timestamp updates.
- **[inferred] What this means for us**: if zakat is calculated **when the page loads**, from the `balances` table, it updates automatically after any edit or import, so we don't need extra code for that requirement. The only catch is the few seconds while a sync is still running; we can show a "recalculating…" notice, the way other Sure pages do. If we ever cache results, `latest_sync_activity_at` can tell us when to throw the cache away.

## 3. Currencies and gold prices

**[read]** `exchange_rates` table, `config/currencies.yml`, `app/models/provider/registry.rb`

- Each account, entry, balance and holding keeps **its own currency**. The family has a main currency (`families.currency`) used for totals.
- `exchange_rates` stores **dated** rates (from, to, date, rate). Code converts with `money.exchange_to("USD", date: some_date)`. Sure refuses to add two amounts in different currencies without converting first, which protects us from mistakes.
- Rate sources: Twelve Data, Yahoo Finance, MOEX, Frankfurter (configured by the admin).
- **Gold and silver**: `currencies.yml` lists **XAU (gold, troy ounce)** and **XAG (silver, troy ounce)** as currency codes. **[unverified]** Whether the configured rate provider actually returns XAU/XAG rates needs a 5-minute test on your local Sure: try converting XAU to USD in the Rails console. If it works, the nisab (85 g gold ≈ 2.733 troy oz; 595 g silver ≈ 19.13 troy oz) can be priced on any date. If not, fall back to a manually entered gold price.
- No karat, grams or purity anywhere. No Hijri (lunar) calendar anywhere (searched the code for "hijri", "islamic", "zakat": no results).

## 4. Families, users and who sees what

**[read]** `app/models/user.rb`, `app/models/account.rb`, `account_shares` table, `AGENTS.md`

- A **family** has many **users**. Roles: guest, member, admin, super admin.
- Each account has an **owner** (a user). Others see it only if it's **shared** with them, with permission `read_only`, `read_write` (can annotate) or `full_control` (can change). **Admins don't automatically see everyone's accounts.**
- Ready-made filters: `accounts.accessible_by(user)` (can see), `writable_by(user)` (can change). A share also has `include_in_finances` (whether the account counts in that user's totals).
- Code must use `Current.user` / `Current.family`.
- **For zakat**: zakat is owed by each individual owner, not by the household. **[inferred]** The cleanest match is: calculate per user, over the accounts they **own** (an account shared with you isn't your wealth), and show only accounts they can see. Jointly owned assets aren't modelled (one owner per account). That's a known limit for the docs.

## 5. Where a zakat page fits, and patterns to follow

**[read]** `app/views/layouts/application.html.erb`, `app/helpers/application_helper.rb`, `app/helpers/settings_helper.rb`, `docs/llm-guides/*`

- The **main menu** is a list in `application.html.erb`: Home, Transactions, Bills, Reports, Plan, Portfolio. New features such as Plan and Portfolio sit behind a **preview feature toggle** (a per-user on/off switch in Settings → Preferences) via a helper such as `portfolio_nav_item`. A `zakat_nav_item` can follow the same pattern (`docs/llm-guides/gating-a-preview-feature.md`). Recommendation: **don't hide it behind the toggle for the demo**, or the judges won't find it.
- **Settings** pages are listed in `app/helpers/settings_helper.rb`. A "Zakat" settings entry (madhhab, nisab basis gold/silver, hawl start date) fits there.
- Rules from the repo's `AGENTS.md` and its guides:
  - Logic goes in **models / plain Ruby classes**, controllers stay thin. Example: `Family#balance_sheet` → we'd write something like `Zakat::Calculator`.
  - Tests use **Minitest + fixtures** (sample data files in `test/fixtures/`), mirrored under `test/`.
  - UI uses the existing design-system components (`app/components/DS/`), `t()` for all text (translation files in `config/locales/`), `icon` helper, no raw colors.
  - Run `bin/rails test` before pushing. Don't hand-edit old migrations.

## 6. Gap list: what zakat needs that Sure doesn't store

| # | Missing | Why zakat needs it | Smallest way to add it |
|---|---|---|---|
| 1 | **Zakat intent per account** (personal use / rental / for resale / exempt) | Property, land, vehicles and "other" assets change ruling by intent | One new column on `accounts`, e.g. `zakat_category` (a short text list), with a dropdown on the account edit form. Default: guess from type and subtype (e.g. "second home" → personal, "plot" → ask). One migration. |
| 2 | **Gold/silver weight and karat** | Nisab and jewelry rulings are by weight and purity | Smallest option: users enter gold as an **OtherAsset** (or Investment "gold") with a money value, and we tag it `zakat_category = gold`. Better, if time allows: two extra columns, `grams` and `karat`. |
| 3 | **Jewelry worn vs stored** | Hanafi: personal jewelry is zakatable. Maliki, Shafi'i, Hanbali (main views): permissible jewelry worn for personal use isn't. | A category value such as `jewelry_personal` vs `gold_stored`. |
| 4 | **Receivables quality** (likely to be repaid vs doubtful) | Good debts owed to you are zakatable yearly; doubtful ones, per many views, only when collected | A category on OtherAsset: `receivable_good` / `receivable_doubtful`. |
| 5 | **Madhhab + nisab basis + hawl start date** | Each family member may follow a different school | 3 settings stored in the existing `users.preferences` JSON column. No migration needed. **[read]** the column exists. |
| 6 | **Gold/silver price** | Nisab threshold in money | Use XAU/XAG exchange rates if the provider returns them (test first); otherwise a manual price field in the zakat settings. |
| 7 | **Lunar (Hijri) dates** | The hawl is a lunar year (354 days) | Ruby can't do Hijri out of the box. Simplest: treat hawl as 354 days and state it in the docs. Exact Hijri conversion would need a new library (avoid). |
| 8 | **Rental income** | Rent collected is zakatable cash | Already covered when rent lands in a bank account. Nothing to add; state it as an assumption. |
| 9 | **Debt due dates** (this year's instalments vs whole loan) | Many contemporary views deduct only debts due within the year | Loans already have a schedule (fixed-rate). For credit cards and others, deduct the full balance and state it as a limit. |
| 10 | **Joint ownership / shares of an asset** | Only your share is your zakat | Out of scope: state it as a known limit. |

What was built, and which gaps remain as known limits, is in [implementation.md](implementation.md).
