# Zakat feature: what is built

This describes what the app does today. The reasoning behind each ruling is in [zakat-research.md](zakat-research.md), the Sure data it relies on in [sure-data-map.md](sure-data-map.md), and the choices we made along the way in [decision-log.md](decision-log.md).

**This is an estimate, not a fatwa.** The page calculates and explains zakat; it never pays it. The result is only as good as the data the user records. Users should confirm with a qualified scholar.

## Where it lives

| Part | Where |
|---|---|
| Zakat page | **Zakat** in the sidebar, `/zakat` (`ZakatsController#show`) |
| Settings | `/zakat/settings/edit`, stored under `"zakat"` in `users.preferences` (`Zakat::Settings`) |
| Account categories | `/zakat/accounts/:id/classification/edit`, one row per account in `zakat_classifications` (`Zakat::Classification`) |
| Rulings matrix | `config/zakat_rulings.yml`, read by `Zakat::Rulings` |
| Calculation | `Zakat::Calculator`, `Zakat::Valuation`, `Zakat::Hawl`, `Zakat::Line` |
| Tests | `test/models/zakat/`, `test/controllers/zakat/`, `test/controllers/zakats_controller_test.rb` |

Nothing is stored about the result: it is worked out again from the current data on every visit, so editing a past balance changes it.

## Implemented rules

### Settings

Each user picks:

- **Madhhab**: Hanafi, Maliki, Shafi'i or Hanbali. Required before anything is calculated.
- **Nisab metal**: gold or silver. If left blank it follows the madhhab's default: silver for Hanafi, gold for the others.
- **Zakat date**: the last day of the user's zakat year.
- **Calendar**: lunar (354 days, 2.5%) or solar (365 days, 2.577%) [AAOIFI 3/2/4].
- **Gold and silver price** per gram of pure metal, in the family's main currency. The price for the nisab metal is required. The app records the day each price was entered.

### Which accounts count

Only accounts the user **owns** are included, never accounts shared with them. Accounts closed during the zakat year are included, because they held wealth until they closed. Each account gets one zakat category, chosen by its owner. Asset accounts can only take asset categories and liability accounts only debt categories.

### Categories and treatments

Each category has one treatment per madhhab in `config/zakat_rulings.yml`:

- **count**: added to zakatable wealth at its value on the zakat date.
- **exempt**: left out.
- **deduct**: subtracted from zakatable wealth.
- **flag**: left out of the total, with an explanation and a prompt to ask a scholar.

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
| Crypto | count | count | count | count | S7 |
| Pension not yet withdrawable | flag | flag | flag | flag | S7 |
| Short-term debt | deduct | deduct | exempt | deduct | S1–S4 |
| Long-term loan (next 12 months of principal) | deduct | deduct | exempt | deduct | S7, S3 |

### Values

- Each account is valued at its **last balance on or before the zakat date**, converted to the main currency at the **zakat-date exchange rate**.
- A negative balance counts as zero: an overdrawn account is not negative wealth, and an overpaid card is not a negative debt.
- **Gold and silver by weight**: for gold and silver categories the user may enter grams and purity. Value = grams × karat ÷ 24 × price per gram of pure metal. Silver purity can be typed as fineness (e.g. 925), converted to karat as fineness ÷ 1000 × 24.
- **Long-term loans**: only the principal in instalments due in the 12 months after the zakat date is deducted, taken from Sure's amortization schedule. Interest is never deducted.
- If the zakat date is still to come, values are today's and the page says it is an estimate.

### Nisab

Nisab = 85 g of gold or 595 g of silver [AAOIFI 3/2/2] × the price per gram the user entered for that metal.

### Hawl (the year)

The app sums the counted accounts for every day of the zakat year (354 or 365 days back from the zakat date). Debts are only deducted on the zakat date, so they play no part here.

- **Hanafi** (`start_and_end`): at or above nisab on the first and last day; only dropping to zero in between restarts the year [S1].
- **Maliki, Shafi'i, Hanbali** (`throughout`): at or above nisab every day; any day below restarts the year [S2–S4].

Metal prices and exchange rates from the zakat date are used for every day of the year, so a change in prices alone never moves an earlier day across the nisab.

### Result

Zakat = (counted − deducted) × the calendar's rate, if the hawl is complete and the total is at or above nisab. Otherwise zero. Each account line shows its amount, treatment, the rule in plain words, the madhhab and the source.

### Not calculated

Rather than guess, an account that counts or is deducted is shown as **Not calculated**, with the reason, when:

- it has no zakat category;
- it has no balance on or before the zakat date;
- there is no exchange rate for its currency on the zakat date;
- it is weighed gold or silver and there is no price for that metal;
- it is a long-term loan without a rate, term and start date.

### Warnings

- A metal price entered more than 7 days before the zakat date.
- Counted accounts whose balance history doesn't reach the start of the year (see limits).
- A zakat date in the future (the result is an estimate).

## Sources

Codes match section 10 of [zakat-research.md](zakat-research.md), which has the full references.

- **S1 Hanafi**: al-Kasani, *Bada'i' al-Sana'i'*; al-Marghinani, *al-Hidaya*; Ibn 'Abidin, *Radd al-Muhtar*.
- **S2 Maliki**: Khalil, *al-Mukhtasar*; al-Dardir, *al-Sharh al-Kabir*; Ibn Rushd, *Bidayat al-Mujtahid*.
- **S3 Shafi'i**: al-Nawawi, *al-Majmu'* and *Minhaj al-Talibin*.
- **S4 Hanbali**: Ibn Qudama, *al-Mughni*; al-Buhuti, *Kashshaf al-Qina'*; al-Mardawi, *al-Insaf*.
- **S7**: National Zakat Foundation (UK) knowledge base.
- **AAOIFI**: Shari'ah Standard No. 35 (*Zakah*), sections 3/2/2, 3/2/4, 4/1, 4/2/1, 4/2/4 and 5/3/4/13.

## Assumptions

- The hawl is 354 days (lunar) or 365 days (solar), counted back from the zakat date. There is no Hijri calendar conversion.
- The default nisab metal is silver for Hanafi and gold for the others. 🔍 Verify with a scholar.
- The Maliki hawl for cash is "every day at nisab". 🔍 Verify with a scholar.
- Long-term debts: only the next 12 months of principal is deducted. This is a contemporary rule. 🔍 Verify with a scholar.
- Short-term debts are deducted in full. The Maliki condition of having no surplus property to cover them is not checked. 🔍
- Crypto counts as wealth, following the majority contemporary view. Some fatwas disagree. 🔍
- Rent is counted through the bank account it lands in, not through the property.
- The user's chosen category is taken as their intent (personal use, rental, resale).
- Each account has one owner, who owns all of it.

## Known limits

- **Prices are entered by hand.** There is no live gold or silver price yet. Prices are cleared when the family's main currency changes, because they would be wrong by the exchange rate.
- **One zakat date per user.** No separate hawl is tracked for each new deposit.
- **Short balance history.** Before an account's first balance in Sure its value is taken as zero, which can make the hawl look shorter than it was. The page warns when this happens.
- **Weighed gold and silver have no history.** They are taken as held for the whole year.
- **Interest in balances** isn't separated from principal, except in loan schedules.
- **Credit cards and other short-term debts** are deducted in full; their due dates are unknown.
- **Flagged categories** (doubtful receivables, long-term shares, pensions, Maliki receivables and waiting trade goods) are not added to the total; the user must decide with a scholar.
- **Long-term shares**: the zakatable share of a company's assets isn't known to Sure.
- **Not covered**: livestock, crops, minerals, rikaz, zakat al-fitr, joint ownership, children's accounts, and paying zakat.
- **English only.** The zakat strings have not been translated yet.
