# Zakat in Sure: presentation notes

A plain 5-minute talk in 7 slides. Every number comes from the code, the tests or [implementation.md](implementation.md); the test that proves it is named where there is one. Test examples use round test prices: gold $100 per gram, silver $1 per gram.

## Slide 1: The problem and what we built

- Muslims owe zakat on wealth they hold for a year above the nisab, and the rules differ between the four Sunni madhhabs.
- Sure already records accounts, balances and every transaction, but had nothing for zakat.
- We built a Zakat page that works out each user's zakat from their own Sure records, for Hanafi, Maliki, Shafi'i or Hanbali.
- Every line shows its amount, the rule, the madhhab and the source. It's opt-in, and it's an estimate, not a fatwa.

**Say:** "We built a Zakat page in Sure that calculates each user's zakat from the records they already keep, in their own madhhab, and explains every line with its source."

## Slide 2: The rulings matrix

- Lives in [`config/zakat_rulings.yml`](../../config/zakat_rulings.yml): 18 categories × 4 madhhabs, each cell a treatment and a source.
- "Ask a scholar" is the **flag** treatment: left out of the total, with an explanation.

| Category | Hanafi | Maliki | Shafi'i | Hanbali |
|---|---|---|---|---|
| Cash and bank balance | count | count | count | count |
| Gold / silver stored | count | count | count | count |
| Gold / silver jewelry worn | count | exempt | exempt | exempt |
| Home, car (personal use) | exempt | exempt | exempt | exempt |
| Property rented out (building) | exempt | exempt | exempt | exempt |
| Bought to resell | count | count | count | count |
| Owed to you, likely repaid | count | ask a scholar | count | count |
| Shares you trade | count | count | count | count |
| Pension you can't withdraw yet | ask a scholar | ask a scholar | ask a scholar | ask a scholar |
| Crypto | count | count | count | count |
| Short-term debt | deduct | deduct | exempt | deduct |
| Long-term loan (next 12 months of principal) | deduct | deduct | exempt | deduct |

**Say:** "Every ruling is one cell in this table, with its source, so a scholar can check our rules without reading any code."

## Slide 3: The flow, with a real example

- **Category**: the owner's choice, or the automatic one for the Sure account type (a bank account becomes cash).
- **Matrix lookup**: category × madhhab gives the treatment and the source.
- **Value** on the zakat date: the last balance, converted at that day's exchange rate; or for gold and silver, grams × karat ÷ 24 × price per gram (100 g at 21 karat × $100 = $8,750).
- **Hawl**: the counted accounts are added up for every day of the year from Sure's daily balances; **nisab** = 85 g gold or 595 g silver × price; zakat = 2.5% (lunar) or 2.577% (solar).
- **Example** (test "shows what is due and one line per account"): $10,000 in a bank account, Shafi'i, zakat date 1 December 2026, gold at $100 per gram. Nisab 85 × $100 = $8,500. The hawl starts 12 December 2025 and the balance never dropped below the nisab. $10,000 × 2.5% = **$250.00**.

**Say:** "One bank account of $10,000 becomes cash, the matrix says count, it stayed above the $8,500 nisab every day of the year, so the user owes $250."

## Slide 4: Why our approach is different

- **Madhhab is configuration, not code**: the four schools differ only in the matrix, the default nisab metal and the hawl rule, all in one file.
- **A source on every line**: each amount shows the rule in plain words, the madhhab and the reference (al-Kasani, al-Nawawi, AAOIFI Standard 35, and others).
- **The real balance history**: the hawl is checked day by day against Sure's stored daily balances, not a single year-end figure.
- **Backdated edits recalculate**: nothing is stored, so adding a transaction months back changes the result on the next visit.
- **No guessing**: missing data shows "Not calculated" with the reason, and disputed cases say "ask a scholar".

**Say:** "We didn't hard-code a madhhab; we wrote the rulings down as data, checked them against the real daily history, and made every number explain itself."

## Slide 5: Three oddly specific edge cases

- **Backdated withdrawal** ("example 2: a backdated withdrawal below the nisab"): the account holds $10,000, and $7,000 more arrives on day 300 of the year, so $425 is due in all four madhhabs. Then a $7,000 withdrawal is added back on day 150, leaving $3,000 until day 300. Hanafi still owes **$250**, because only the start and end of the year matter. Shafi'i, Hanbali and Maliki owe **$0**: their year restarts on day 300.
- **Worn jewelry** ("example 4: worn and stored gold"): 100 g of 21-karat jewelry worn ($8,750) and 100 g of 24-karat bars ($10,000). Hanafi owes **$468.75** on both, the others **$250.00** on the bars only. Cut the bars to 50 g and Hanafi owes **$343.75** while the others owe **$0**.
- **A 401(k)** ("a retirement account is flagged automatically, with the three views, and left out of the total"): $10,000 cash plus a $30,000 401(k). The 401(k) is automatically "ask a scholar", with the three scholarly views shown, so all four madhhabs owe **$250**, on the cash alone.

**Say:** "The same withdrawal, typed in months later, wipes out the zakat for three madhhabs but not for the Hanafis, and the app shows exactly why."

## Slide 6: Quality

- **105 zakat tests**: 102 in the zakat test files, plus one each for the Preferences toggle, onboarding and saving the opt-in.
- **Full Sure suite: 20,407 tests, 0 failures**, 0 errors, on commit `fc3a9f570`. The one later code change (moving the Ask a mufti button) was checked with its own test file: 11 tests, 0 failures.
- **Brakeman: 0 security warnings**, on the same commit.
- **Only the owner can categorise an account**, not family admins and not people it's shared with, even with full control. Shared accounts never count toward your zakat.
- **One new migration**, a single table: `zakat_classifications`. All settings live in Sure's existing user preferences.

**Say:** "Over a hundred zakat tests, Sure's full suite of more than twenty thousand tests still passing, no security warnings, and one new table."

## Slide 7: Honest limits and what's next

- **Gold and silver prices are typed in by hand.** A live feed needs a reliable price API, a way to cope with its rate limits, and a dated source for every price.
- **Monthly breakdown: not built.** The result is for the zakat date only. **Ask a mufti** is a placeholder that sends nothing.
- **One zakat date per user**, no separate hawl per deposit, no Hijri calendar; automatic categories are guesses until the owner changes them.
- **To confirm with a scholar**: silver as the Hanafi default nisab, the Maliki hawl for cash, deducting only 12 months of a long-term loan, the Maliki surplus-property condition on debts, crypto as wealth, and flagging retirement funds that are already paying out.
- **Next**, as candidates rather than plans: a live price feed, the monthly breakdown, and a real Ask a mufti.

**Say:** "We'd rather show 'not built' and 'ask a scholar' than a confident wrong number, and every limit is written down in our docs."
