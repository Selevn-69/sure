# Zakat in Sure

## Judge's summary

### What we built

- A **Zakat page** that works out the zakat each user owes on the accounts they own in Sure, under the Hanafi, Maliki, Shafi'i or Hanbali madhhab, on the user's zakat date. It is off until the user opts in.
- A **rulings matrix** ([`config/zakat_rulings.yml`](../../config/zakat_rulings.yml)): 18 asset and debt categories × 4 madhhabs, each cell a treatment (count, exempt, deduct, flag) with its source.
- **Automatic categories** from Sure's own account types, with one question in the property and other-asset forms for what Sure can't know. Every line says **Auto** or **You chose**, and the owner can change it.
- **Nisab, hawl and rate** from Sure's daily balance history: 85 g gold or 595 g silver, each madhhab's one-year rule checked day by day, 2.5% lunar or 2.577% solar, with debts deducted where the madhhab allows.
- **An explanation for every line**: amount, treatment, the rule in plain words, the madhhab and the source. Lines that need a scholar are **flagged**, and missing data means **Not calculated** with the reason, never a guess.

### How each brief requirement is met

| Requirement | Status | How | Proof |
|---|---|---|---|
| Users see their expected zakat, calculated from their records in Sure | Built | `Zakat::Calculator` values every owned account from Sure's balances on the zakat date | [`../../test/controllers/zakats_controller_test.rb`](../../test/controllers/zakats_controller_test.rb) "shows what is due and one line per account"; [`../../test/models/zakat/calculator_test.rb`](../../test/models/zakat/calculator_test.rb) "example 1: simple cash" |
| Users understand how each amount was calculated and which rule was used | Built | Each line shows amount, treatment, rule text, madhhab and source; the summary shows nisab, wealth after debts and when the hawl started | [`../../test/models/zakat/calculator_test.rb`](../../test/models/zakat/calculator_test.rb) "a line shows the amount, rule, madhhab, source and metal price" and "every rule and reason has an explanation" |
| Results update when records are added, edited, deleted or imported, including earlier months | Built; tests cover added backdated records only | Nothing is stored: the result is recalculated on every visit from Sure's daily balances, which Sure rebuilds from the earliest changed date after any add, edit, delete or import. Until Sure's background sync finishes, the page shows the previous figures, without a "recalculating" notice | [`../../test/models/zakat/calculator_test.rb`](../../test/models/zakat/calculator_test.rb) "example 2: a backdated withdrawal below the nisab". No zakat-specific test for edits, deletes or imports; they use the same balance rebuild |
| Nice to have: monthly breakdown | **Not built** | The result is for the zakat date only | none |
| Docs cover implemented rules, sources, assumptions and known limits | Built | This file: [rules](#rules-per-madhhab), [sources](#sources), [assumptions](#assumptions), [known limits](#known-limits); background in [zakat-research.md](zakat-research.md) | this file |
| All existing features keep working and all tests pass | Built | Full suite run; see [test results](#test-results) | [test results](#test-results) |
| Sure's rules about who can see and change data are kept | Built | Only accounts the user **owns** count; only the owner can categorise them (not family admins, not full-control shares); every zakat page is closed to users who haven't opted in | [`../../test/models/zakat/calculator_test.rb`](../../test/models/zakat/calculator_test.rb) "only counts accounts the user owns"; [`../../test/controllers/zakats_controller_test.rb`](../../test/controllers/zakats_controller_test.rb) "doesn't show accounts shared by someone else"; [`classifications_controller_test.rb`](../../test/controllers/zakat/classifications_controller_test.rb) "a family admin can't tag or untag another member's account"; [`account_questions_test.rb`](../../test/controllers/zakat/account_questions_test.rb) "someone the account is shared with can't answer for the owner" |

### Edge cases

Treatments: **count** = added, **exempt** = left out, **deduct** = subtracted, **flag** = left out with an explanation and "ask a scholar". Unless a file is named, tests are in [`calculator_test.rb`](../../test/models/zakat/calculator_test.rb).

| Case | Hanafi | Maliki | Shafi'i | Hanbali | Test |
|---|---|---|---|---|---|
| Cash and bank balances | count | count | count | count | "example 1: simple cash" |
| Balance dips below nisab mid-year (backdated) | still due: only start and end matter | year restarts | year restarts | year restarts | "example 2: a backdated withdrawal below the nisab"; [`hawl_test.rb`](../../test/models/zakat/hawl_test.rb) |
| Gold and silver stored (bars, coins), by weight and karat | count | count | count | count | "example 4: worn and stored gold" |
| Silver entered as fineness (925) | 925 becomes 22.2 karat | same | same | same | [`classifications_controller_test.rb`](../../test/controllers/zakat/classifications_controller_test.rb) "silver fineness is saved as karat and shown as fineness" |
| Jewelry worn | **count** | exempt | exempt | exempt | "example 4: worn and stored gold" |
| Foreign currencies | count at the zakat-date rate | same | same | same | "example 8: two currencies at the zakat date's rate" |
| Residence | exempt | exempt | exempt | exempt | "example 5: real estate by intent" |
| Rental property (building) | exempt; rent counts in the bank balance | exempt | exempt | exempt | "example 5: real estate by intent" |
| Property or land for resale | count | count | count | count | [`rulings_test.rb`](../../test/models/zakat/rulings_test.rb) "every category has a valid, sourced ruling in every madhhab" (matrix check only; no worked example) |
| Land for resale, held for a better price | count | **flag**: one year's zakat when sold | count | count | "example 5: real estate by intent" |
| Land kept with no plan to sell | exempt | exempt | exempt | exempt | "example 5: real estate by intent" |
| Ownership: account shared with you | not counted | not counted | not counted | not counted | "only counts accounts the user owns" |
| Money owed to you, likely repaid | count | **flag**: one year's zakat when repaid | count | count | "example 6: money owed to you" |
| Money owed to you, doubtful | flag | flag | flag | flag | "example 6: money owed to you" (a different explanation per madhhab) |
| Short-term debts (cards, personal) | deduct | deduct | **not deducted** | deduct | "example 3: debts" |
| Mortgage and other loans | deduct next 12 months of principal, no interest | same | **not deducted** | same | "example 3: debts" |
| Shares and funds traded | count | count | count | count | "every account type without an answer takes its automatic category, or waits for one" |
| Shares held long term | flag | flag | flag | flag | [`rulings_test.rb`](../../test/models/zakat/rulings_test.rb) "every category has a valid, sourced ruling in every madhhab" (matrix check only) |
| Pension or retirement account | flag, with three scholarly views | flag | flag | flag | "a retirement account is flagged automatically, with the three views, and left out of the total" |
| Crypto | count, with the dissenting fatwa shown | count | count | count | "crypto names the scholarly disagreement and its source" |
| Missing balance, exchange rate, metal price or loan schedule | Not calculated, with the reason | same | same | same | "accounts that can't be valued are not calculated, with the reason" |

### Limits we state honestly

- **Monthly breakdown: not built.** The result is for the zakat date only.
- **Ask a mufti: placeholder.** The button opens a question box that says it isn't implemented; nothing is saved or sent.
- **Gold and silver prices are entered by hand.** There is no live price feed.
- **One zakat date per user**, with no separate hawl for each deposit, and no Hijri calendar (354 or 365 days).
- **Automatic categories are guesses** from the account type until the owner changes them, for example long-term shares counted as traded.
- **Flagged categories** (pensions, long-term shares, doubtful receivables, some Maliki cases) are left out of the total for the user to decide with a scholar.
- **Not covered**: interest separated from principal, debt due dates, joint ownership, children's accounts, livestock, crops, minerals, zakat al-fitr, tracking payment or later loss of wealth, and translations.
- **Results follow Sure's background sync.** Right after an edit or import the page can show the old figures until the sync finishes.

The full list is in [known limits](#known-limits).

### Test results

- **Full Rails suite**: 20,407 runs, 0 failures, 0 errors, 9 skips, on commit `fc3a9f570`. The one later code change (`af1ce2a96`, moving the Ask a mufti button) was checked with its own test file: 11 runs, 0 failures.
- **Brakeman**: 0 security warnings, on commit `fc3a9f570`.
- **RuboCop and ERB lint**: no offenses on the changed files.
- **Not run**: system tests and Biome (no JavaScript was changed).

This is the one document that explains the zakat feature: what it does, how to use it, how it calculates, the rules it follows in each madhhab and where they come from, and what it can't do. It describes the app as it is today and is updated in the same commit as every code change.

Background material sits next to it: [zakat-research.md](zakat-research.md) (the fuller fiqh research, disagreements and worked examples), [sure-data-map.md](sure-data-map.md) (how Sure stores the data zakat relies on), [decision-log.md](decision-log.md) (choices made along the way, with reasons) and [presentation-notes.md](presentation-notes.md) (a 5-minute talk built from these facts).

**This is an estimate, not a fatwa.** The page calculates and explains zakat on your zakat date; it never pays it. The result is only as good as the data you record in Sure. Confirm with a qualified scholar.

## What it does

- Is **off until you turn it on**. Each user chooses for themselves; while it's off the Zakat page and its sidebar link are hidden.
- Works out the zakat you owe on the accounts **you own** in Sure, following the madhhab you choose: Hanafi, Maliki, Shafi'i or Hanbali.
- Gives each account a zakat category **automatically** from its Sure account type. For the two types Sure can't judge (property and other assets), it asks one question in the account's own form.
- Values each account on your zakat date, converts it to your family's main currency, deducts debts where your madhhab allows, and compares the total with the nisab.
- Checks the hawl (the one-year rule) from Sure's daily balance history, using your madhhab's rule.
- Shows every account on its own line, with the amount, what was done with it, the rule in plain words, the madhhab and the source.
- Flags cases where scholars differ or the data is missing, instead of guessing.
- Recalculates on every visit, so an edit, a backdated transaction or an import shows up straight away.

## How to use it

1. **Turn zakat on.** In **Settings → Preferences → Zakat**, switch on **Calculate zakat** and pick your madhhab (you can pick it later). New users get the same choice on the **Configure your preferences** step of onboarding. Turning it off again hides the page and keeps your settings.
2. **Open Zakat** in the sidebar. The first time, the page asks you to set up.
3. **Fill in the settings** (also reachable later through **Settings** on the Zakat page):
   - **Madhhab**: Hanafi, Maliki, Shafi'i or Hanbali.
   - **Nisab based on**: gold or silver. Leave it on the default to follow your madhhab (silver for Hanafi, gold for the others).
   - **Zakat date**: the last day of your zakat year.
   - **Zakat year**: lunar (354 days, 2.5%) or solar (365 days, 2.577%).
   - **Gold and silver price per gram** of pure metal, in your main currency, on your zakat date. The price for your nisab metal is required. The app remembers the day you entered each price. In this hackathon version prices are always typed in by hand; the form says so (see [known limits](#known-limits)).
4. **Answer the questions Sure can't.** Most accounts need nothing: their category comes from the account type (see [Which category](#which-category)). While zakat is on, the new and edit forms for two types ask one extra question:
   - **Property**: is it your home (or a second home, or land you're keeping), rented out to tenants, bought to sell, bought to sell but held for a better price, or used for your own business (shop, office, warehouse)?
   - **Other asset**: is it gold or silver kept as savings, gold or silver jewelry you wear, goods to sell (now, or held for a better price), money someone owes you (likely or unlikely to be repaid), business equipment, or something else for personal use? For gold and silver you can also give the weight in grams and the purity: karat (such as 21), or fineness for silver (such as 925). Leave both empty to use the account's balance instead.

   These usual answers come first, under **Usual for this kind of account**, worded for the type. Every other category that fits follows under **Other categories**, so nothing is hidden. "Not sure yet" leaves the account out of the total, marked **Not calculated**, with an **Answer** button on the Zakat page.
5. **Check the categories on the Zakat page.** Each line shows its amount (debts shown as negative), its category and whether it is **Auto** (from the account type) or **You chose**. Click **Change** to pick any category that fits, from the same grouped list as the account form, for example worn jewelry, a pension, long-term shares or a car held for resale. Weighed gold and silver also show the price per gram used and the day you entered it. Your choice is taken as your intent. In the same dialog, **Use automatic** goes back to the automatic category, and **Clear answer** removes the answer for a property or other asset.
6. **Read the result.** The summary shows the zakat due and the date, the nisab and how it was worked out, your wealth after debts, and when the hawl started. If nothing is due it says why: below the nisab, or the year isn't complete yet.
7. **Check the warnings and flagged lines.** Old prices, short balance history and future zakat dates are called out at the top. Lines that are **flagged** or **Not calculated** are left out of the total and explain why; take flagged ones to a scholar.

   Lines still waiting for an answer have an **Ask a mufti** button next to **Answer**. It opens a question box with a draft question filled in from the account, but it is **not implemented yet**. The dialog says so, its send button is disabled, and nothing typed there is saved or sent. Copy the question and ask a scholar yourself.
8. **Pay outside Sure.** The app doesn't record payment.

## How it calculates

### Which accounts count

Only accounts you **own**, never accounts shared with you: zakat is owed by each owner, not by the household. Accounts closed during the zakat year are included, because they held wealth until they closed.

### Which category

Your choice comes first. Without one, the account takes the automatic category for its Sure type:

| Sure account type | Automatic category | Treatment |
|---|---|---|
| Cash / bank account (Depository, every subtype) | Cash and bank balance | count |
| Investment, retirement subtypes: 401(k), Roth 401(k), 403(b), 457(b), TSP, IRA, Roth/SEP/SIMPLE IRA, SIPP, UK workplace pension, RRSP, DPSP, PRPP, LIRA, RRIF, LIF, LRIF, PRIF, RLIF, Super, SMSF, Pillar 3a, Riester, NPS, APY, EPF, Pension, Retirement | Pension or retirement fund you can't withdraw yet | flag: left out, with the three scholarly views [S7] |
| Investment, every other subtype | Shares and funds you trade, at market value | count |
| Crypto | Crypto, at market value | count; the line notes that some fatwas don't treat crypto as wealth [S7, S11] |
| Vehicle | Personal use | exempt |
| Credit card | Short-term debt | deduct (not in Shafi'i) |
| Loan | Long-term loan: next 12 months of principal | deduct (not in Shafi'i) |
| Other liability | Short-term debt | deduct (not in Shafi'i) |
| Property | None: the form asks how it's used (see [step 4](#how-to-use-it)) | until answered: Not calculated |
| Other asset | None: the form asks what it is (see [step 4](#how-to-use-it)) | until answered: Not calculated |

Only the owner answers or overrides, because zakat is owed by the owner; someone an account is shared with doesn't see the question.

### What you can enter

The app refuses, with a message, rather than saving:

- a madhhab, nisab metal or calendar that isn't one of the listed ones, or a missing zakat date;
- a missing price for the nisab metal, or any price that isn't a number above 0 (so "1,000" is rejected rather than read as 1);
- a debt category on an asset account, or an asset category on a debt;
- grams that aren't above 0, grams without a purity, or a purity outside 1–24 karat (fineness above 24, such as 925, is converted first);
- grams or purity on anything other than a gold or silver category; changing such an account to another category drops them;
- an answer or override from anyone but the account's owner, including family admins and people the account is shared with, even with full control.

### Value on the zakat date

- Each account is valued at its **last balance on or before the zakat date**, converted to the main currency at the **zakat-date exchange rate**.
- A negative balance counts as zero: an overdrawn account is not negative wealth, and an overpaid card is not a negative debt.
- **Gold and silver by weight**: value = grams × karat ÷ 24 × price per gram of pure metal. Fineness is converted to karat as fineness ÷ 1000 × 24, so 925 becomes 22.2.
- **Long-term loans**: only the principal in instalments due in the 12 months after the zakat date is deducted, taken from Sure's amortization schedule. Interest is never deducted.
- If the zakat date is still to come, today's values are used and the page says the result is an estimate.

### Treatments

Each category has one treatment per madhhab (table below):

- **count**: added to zakatable wealth.
- **exempt**: left out.
- **deduct**: subtracted from zakatable wealth.
- **flag**: left out of the total, with an explanation and a prompt to ask a scholar.

### Nisab

Nisab = **85 g of gold or 595 g of silver** [AAOIFI 3/2/2] × the price per gram you entered for that metal.

### Hawl (the one-year rule)

The app adds up the counted accounts for every day of the zakat year (354 or 365 days back from the zakat date). Debts are only deducted on the zakat date, so they play no part here. Metal prices and exchange rates from the zakat date are used for every day, so a price change alone never moves an earlier day across the nisab.

- **Hanafi**: at or above nisab on the first and last day; only dropping to zero in between restarts the year [S1].
- **Maliki, Shafi'i, Hanbali**: at or above nisab every day; any day below restarts the year [S2–S4].

### Result

Zakat = (counted − deducted) × the rate (2.5% lunar, 2.577% solar [AAOIFI 3/2/4]), if the hawl is complete and the total is at or above nisab. Otherwise zero.

### Not calculated

Rather than guess, an account that would count or be deducted is shown as **Not calculated**, with the reason, when:

- it is a property or other asset whose question hasn't been answered;
- it has no balance on or before the zakat date;
- there is no exchange rate for its currency on the zakat date;
- it is weighed gold or silver and there is no price for that metal;
- it is a long-term loan without a rate, term and start date.

### Warnings

- A metal price entered more than 7 days before the zakat date.
- Counted accounts whose balance history doesn't reach the start of the year.
- A zakat date in the future (the result is an estimate).

## Rules per madhhab

| Category | Hanafi | Maliki | Shafi'i | Hanbali | Source |
|---|---|---|---|---|---|
| Cash and bank balance | count | count | count | count | S1–S4 |
| Gold / silver stored | count | count | count | count | S1–S4 |
| Gold / silver jewelry worn | count | exempt | exempt | exempt | S1–S4 |
| Personal use (home, car) | exempt | exempt | exempt | exempt | S1–S4 |
| Property rented out (building only) | exempt | exempt | exempt | exempt | AAOIFI 4/2/1 |
| Business equipment and premises | exempt | exempt | exempt | exempt | AAOIFI 4/1 |
| Bought to resell | count | count | count | count | S1–S4 |
| Bought to resell, waiting for a better price | count | flag | count | count | S1–S4 |
| Owed to you, likely repaid | count | flag | count | count | S1–S4 |
| Owed to you, doubtful | flag | flag | flag | flag | S1–S4 |
| Shares traded | count | count | count | count | AAOIFI 5/3/4/13 |
| Shares held long term | flag | flag | flag | flag | AAOIFI 4/2/4 |
| Crypto | count | count | count | count | S7, S11 |
| Pension not yet withdrawable | flag | flag | flag | flag | S7 |
| Short-term debt | deduct | deduct | exempt | deduct | S1–S4 |
| Long-term loan (next 12 months of principal) | deduct | deduct | exempt | deduct | S7, S3 |

Where the madhhabs differ, and why:

- **Worn jewelry**: Hanafis count permissible jewelry worn for personal use; the other three exempt it [S1–S4].
- **Debts**: Hanafis, Malikis and Hanbalis deduct debts from zakatable wealth; the main Shafi'i view does not [S1–S4]. For long loans such as a mortgage, many contemporary scholars deduct only the next 12 months of instalments [S7].
- **Maliki trade goods held for a better price** (*muhtakir*) and **Maliki loans owed to you** pay one year's zakat when sold or collected, so they are flagged rather than counted each year [S2].
- **Hawl**: Hanafis need nisab at the start and end of the year; the others need it throughout [S1–S4].
- **Nisab metal**: the classical texts predate paper money. Many Hanafi muftis use silver (better for the poor); AAOIFI and many others use gold [AAOIFI 3/2/2, S6]. The app lets you choose.
- **Retirement funds you can't withdraw yet**: scholars hold three views: no zakat until the money can be withdrawn; zakat on what could be withdrawn now, after penalties and tax; or zakat on the full balance every year [S7]. The app doesn't pick one: it flags the account, explains the views and leaves it out of the total.
- **Crypto**: counted at market value, following most contemporary answers [S7]; some fatwas say crypto isn't wealth at all (see [zakat-research.md](zakat-research.md#8f-investments-crypto-pensions)).

The rulings live in `config/zakat_rulings.yml`, so each madhhab is configuration rather than code. The full discussion, including views the app doesn't follow, is in [zakat-research.md](zakat-research.md#8-rulings-matrix).

### Sources

Full references and links are in [zakat-research.md](zakat-research.md#10-sources).

- **S1 Hanafi**: al-Kasani, *Bada'i' al-Sana'i'*; al-Marghinani, *al-Hidaya*; Ibn 'Abidin, *Radd al-Muhtar*.
- **S2 Maliki**: Khalil, *al-Mukhtasar*; al-Dardir, *al-Sharh al-Kabir*; Ibn Rushd, *Bidayat al-Mujtahid*.
- **S3 Shafi'i**: al-Nawawi, *al-Majmu'* and *Minhaj al-Talibin*.
- **S4 Hanbali**: Ibn Qudama, *al-Mughni*; al-Buhuti, *Kashshaf al-Qina'*; al-Mardawi, *al-Insaf*.
- **S6**: Yusuf al-Qaradawi, *Fiqh al-Zakah*.
- **S7**: National Zakat Foundation (UK) knowledge base.
- **S11**: Darul Ifta, Jamia Darul Uloom Karachi, fatwa of 10 June 2026 that crypto isn't wealth (*mal*), the dissenting view shown on crypto lines.
- **AAOIFI**: Shari'ah Standard No. 35 (*Zakah*), sections 3/2/2, 3/2/4, 4/1, 4/2/1, 4/2/4 and 5/3/4/13.

## Assumptions

Items marked 🔍 should be confirmed with a scholar.

- The hawl is 354 days (lunar) or 365 days (solar), counted back from the zakat date. There is no Hijri calendar conversion.
- The default nisab metal is silver for Hanafi and gold for the others. 🔍
- The Maliki hawl for cash is "every day at nisab". 🔍
- Long-term debts: only the next 12 months of principal is deducted. This is a contemporary rule. 🔍
- Short-term debts are deducted in full. The Maliki condition of having no surplus property to cover them is not checked. 🔍
- Crypto counts as wealth, following the majority contemporary view. Some fatwas disagree. 🔍
- Rent is counted through the bank account it lands in, not through the property.
- The category you choose is taken as your intent (personal use, rental, resale).
- Without a choice, the account type stands in for intent: a retirement investment is a pension you can't withdraw yet, any other investment is shares you trade, every vehicle is for personal use, every loan is a long-term debt.
- Every retirement subtype is treated as not yet withdrawable, including Canadian income funds (RRIF, LIF and similar) that are already paying out. 🔍
- Each account has one owner, who owns all of it.

## Known limits

- **Only the amount due on the zakat date.** The app doesn't track whether zakat was paid, or what happens to the wealth afterwards. If wealth is lost after the zakat year completes, zakat is still owed in all four madhhabs, except that Hanafis waive it if the loss wasn't the owner's fault (al-Kasani, *Bada'i' al-Sana'i'*; Ibn Qudama, *al-Mughni*). 🔍 Shafi'i and Maliki texts also discuss whether the owner had a chance to pay before the loss (*tamakkun*).
- **Automatic categories are guesses from the account type.** Long-term shares, or a retirement account saved under a non-retirement subtype, are counted as traded shares; a retirement fund you can already withdraw is still flagged; a dealer's car is treated as personal use; and a short loan is treated as long-term. Change the line on the Zakat page to correct any of these. Of the investment subtypes, only the retirement ones are used.
- **Properties created through a valuation provider** skip the overview form, so they aren't asked how they're used. Answer on the Zakat page or in the property's edit form.
- **Prices are entered by hand** in this hackathon version. There is no live gold or silver price. A live feed is possible later, but it needs a reliable price API, handling of its rate limits, and a dated source for every price, so the result can still show which price on which day it used. Prices are cleared when the family's main currency changes, because they would be wrong by the exchange rate.
- **One zakat date per user.** No separate hawl is tracked for each new deposit, which the classical Maliki, Shafi'i and Hanbali rule would require.
- **Short balance history.** Before an account's first balance in Sure its value is taken as zero, which can make the hawl look shorter than it was. The page warns when this happens.
- **Weighed gold and silver have no history.** They are taken as held for the whole year.
- **Interest in balances** isn't separated from principal, except in loan schedules.
- **Credit cards and other short-term debts** are deducted in full; their due dates are unknown.
- **Ask a mufti is a placeholder.** The button and question box exist so the flow can be seen, but no question is saved or sent, and no scholar or service is connected.
- **Flagged categories** (doubtful receivables, long-term shares, pensions, Maliki receivables and waiting trade goods) are not added to the total; you decide with a scholar.
- **Long-term shares**: the zakatable share of a company's assets isn't known to Sure.
- **Not covered**: livestock, crops, minerals, rikaz, zakat al-fitr, joint ownership, children's accounts, and paying zakat.
- **English only.** The zakat strings have not been translated yet.

## For developers

| Part | Where |
|---|---|
| Opt-in | `"enabled"` under `"zakat"` in `users.preferences`, read by `User#zakat_enabled?` and saved by `Zakat::Settings#save_opt_in` from Settings → Preferences (`Settings::PreferencesController`) and onboarding (`UsersController`). Fields in `app/views/zakat/_opt_in_fields.html.erb` |
| Gate | `ZakatGateable` sends users who haven't opted in to Preferences; `zakat_nav_item` hides the sidebar link |
| Zakat page | `/zakat` (`ZakatsController#show`), linked from the sidebar |
| Settings | `/zakat/settings/edit`, stored under `"zakat"` in `users.preferences` (`Zakat::Settings`) |
| Automatic categories | `Zakat::Classification::AUTO_CATEGORIES` (by account type), `RETIREMENT_SUBTYPES` (investment subtypes that default to `pension`) and `QUESTIONS` (the types the account form asks about). Every type in `Accountable::TYPES` is in exactly one |
| Answers and overrides | One row per account in `zakat_classifications` (`Zakat::Classification`), only when the owner chose. Written from the account forms as nested attributes (`ZakatAnswerable`, `app/views/zakat/_account_question.html.erb`) and from the Zakat page's Change dialog (`/zakat/accounts/:id/classification/edit`). Both dropdowns come from `ZakatHelper#zakat_category_options` |
| Ask a mufti (placeholder) | `/zakat/accounts/:id/mufti_question` (`Zakat::MuftiQuestionsController`), linked from lines waiting for an answer. Renders a dialog only; there is no create action |
| Rulings matrix | `config/zakat_rulings.yml`, read by `Zakat::Rulings` |
| Database | One table, `zakat_classifications` (migration `20261205120000_create_zakat_classifications.rb`): `account_id` (unique, deleted with the account), `category`, `grams`, `karat`. Everything else lives in `users.preferences` |
| Wording | `config/locales/models/zakat/en.yml` (categories, rules per madhhab, Not calculated reasons), `config/locales/views/zakat/en.yml` (settings, opt-in, account question, dropdown wording, Ask a mufti) and `config/locales/views/zakats/en.yml` (the Zakat page) |
| Calculation | `Zakat::Calculator`, `Zakat::Valuation`, `Zakat::Hawl`, `Zakat::Line` |
| Tests | `test/models/zakat/`, `test/controllers/zakat/`, `test/controllers/zakats_controller_test.rb`, `test/controllers/zakat/account_questions_test.rb`, plus the zakat cases in `test/controllers/settings/preferences_controller_test.rb`, `users_controller_test.rb` and `onboardings_controller_test.rb` |

Nothing about the result is stored: it is worked out again from the current data on every visit.
