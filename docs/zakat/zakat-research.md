# Zakat research for the Sure feature

Team Outlier, FTS hackathon. Written Dec 4 2026. This is the Islamic-rulings half of our research. The app half is in [sure-data-map.md](sure-data-map.md). What was built is in [implementation.md](implementation.md).

**How to read this file**

- Section 1 is the short version: what we build tonight.
- Sections 2 to 7 explain each rule (nisab, karat, hawl, rate, debts, currency).
- Section 8 is the **rulings matrix**: every asset type × the four madhhabs.
- Section 9 has **worked examples** we can turn into automated tests.
- Section 10 lists the sources. Codes like **[AAOIFI 3/2/2]** or **[S4]** point there.
- ⚠️ **Disagreement** means scholars differ. We show the options, we don't pick a "right" one.
- 🔍 **Verify with scholar** means we're not fully sure of a detail. Ask a mentor before the demo if it matters.

**Status column (what the app does with each row tonight)**

- ✅ **Calculated**: the app includes it in the zakat number automatically.
- 🚩 **Flagged**: the app shows it, explains the ruling, but asks the user to decide or doesn't add it to the total.
- ⛔ **Not supported**: out of scope, listed in the docs as a known limit.

## 0. Words you'll see

| Word | Meaning |
|---|---|
| **Zakat** | Obligatory charity on wealth that has grown or can grow, normally 2.5% per lunar year. |
| **Madhhab** | A school of Islamic law. The four Sunni schools are Hanafi, Maliki, Shafi'i and Hanbali. |
| **Nisab** | The minimum wealth before zakat is owed. Measured in gold (85 g) or silver (595 g). |
| **Hawl** | One full lunar year of owning wealth at or above nisab. |
| **Lunar (Hijri) year** | The Islamic calendar year, about 354 days. |
| **Zakatable** | Counts toward zakat. |
| **Trade goods** (*'urud al-tijara*) | Things bought with the intention to resell for profit. Zakatable at market value. |
| **Receivable** | Money someone owes *you*. |
| **Karat** | Gold purity out of 24. 21k = 21/24 = 87.5% pure gold. |
| **AAOIFI** | Accounting and Auditing Organization for Islamic Financial Institutions. Its Shari'ah Standard No. 35 is a modern, widely used zakat standard. |
| **Fatwa** | A ruling by a qualified scholar or fatwa body. |

## 1. Summary: what we build tonight

1. **Settings per user**: madhhab (Hanafi / Maliki / Shafi'i / Hanbali), nisab basis (gold or silver), zakat date, calendar (lunar or solar). Stored in `users.preferences`.
2. **Zakatable total** = cash + gold/silver + trade goods + good receivables + trading stocks + crypto + zakatable part of long-term stocks − deductible debts (depends on madhhab).
3. **Nisab check** using the madhhab's hawl rule:
   - Hanafi: above nisab at **start and end** of the year, and never down to zero in between.
   - Shafi'i, Hanbali (and Maliki for cash, 🔍): above nisab **every day** of the year.
4. **Zakat** = zakatable total × 2.5% (lunar) or × 2.577% (solar).
5. **Every line explains itself**: the amount, the rule used, the madhhab, and a source code from section 10.
6. **Flag, don't guess**: worn jewelry differences, doubtful receivables, retirement funds, Maliki "wait-and-sell" trade goods, anything with unknown intent.

Recommended scope cuts (say them in the docs as known limits):

- One zakat date per user. We don't track a separate hawl for each new deposit (section 4).
- Hawl = 354 days, no exact Hijri calendar.
- Interest can't be separated from principal in Sure.
- No livestock, crops, minerals, or zakat al-fitr.
- Joint ownership isn't modelled (one owner per account in Sure).

## 2. Nisab (the minimum)

**Classical basis**: 20 mithqal of gold and 200 dirhams of silver (hadith in Abu Dawud and al-Bukhari; agreed by all four madhhabs) **[S1–S4, S9]**.

| | Gold | Silver | Source |
|---|---|---|---|
| Most common modern weight | **85 g pure gold** | **595 g pure silver** | [AAOIFI 3/2/2], [S6 Qaradawi] |
| ⚠️ Other common weight | 87.48 g (7.5 tola) | 612.36 g (52.5 tola) | South Asian Hanafi fatwa practice [S8] 🔍 |

Recommendation: use **85 g / 595 g** (AAOIFI), and say in the docs that South Asian Hanafi bodies often use 87.48 g / 612.36 g.

### Gold or silver for cash and trade goods? ⚠️ Disagreement

Paper money didn't exist in classical times, so the madhhabs' texts don't answer this directly. The two modern positions:

| Position | Who holds it | Effect |
|---|---|---|
| **Gold nisab** | AAOIFI 3/2/2 (also for trade goods), al-Qaradawi (Fiqh al-Zakah), many Arab fatwa bodies | Higher threshold (about 85 g × gold price). Fewer people owe zakat. |
| **Silver nisab** | Many Hanafi muftis, especially South Asia and UK (classical Hanafi principle of "what benefits the poor most", *anfa' lil-fuqara*) | Much lower threshold (gold is ~80× silver's price today). More people owe zakat. |

Classical support: for trade goods, Hanafis and Hanbalis value them by whichever metal makes them reach nisab (better for the poor) **[S1, S4]**. Shafi'is value trade goods in the currency they were bought with **[S3]** 🔍.

**App rule**: the user picks gold or silver. Default suggestion: **silver for Hanafi, gold for the others**, shown on screen as a default with the reason, and changeable. 🔍 Ask a mentor whether this default is fair, or whether we default all to gold (AAOIFI).

### Combining gold, silver and cash to reach nisab

| Madhhab | Combine gold + silver? |
|---|---|
| Hanafi | Yes, by value **[S1]** |
| Maliki | Yes, by proportion **[S2]** |
| Shafi'i | **No**, each counted separately **[S3]** |
| Hanbali | Two narrations. The relied-on view: yes **[S4]** 🔍 |

Modern practice (AAOIFI, Qaradawi, NZF) adds cash, gold and trade goods together, valuing everything in money. **App rule**: add everything in the family currency. For Shafi'i, add a note that the classical view doesn't combine gold with silver. Status: ✅ calculated, with a note.

## 3. Karat (purity) conversion

Nisab is in **pure** gold/silver. Pure weight = weight × (karat ÷ 24).

| Karat | Purity | Pure gold in 100 g | Weight needed to reach 85 g pure |
|---|---|---|---|
| 24k | 99.9% (we use 100%) | 100 g | 85.0 g |
| 22k | 91.67% | 91.7 g | 92.7 g |
| 21k | 87.5% | 87.5 g | 97.1 g |
| 18k | 75% | 75 g | 113.3 g |
| 14k | 58.33% | 58.3 g | 145.7 g |
| Sterling silver (925) | 92.5% | 92.5 g silver | 643.2 g to reach 595 g |

⚠️ **Disagreement on alloys**: Hanafis count an alloy where gold is the larger part as entirely gold **[S1]**. Shafi'is and Hanbalis count only the pure gold inside **[S3, S4]**. AAOIFI says "pure gold" **[AAOIFI 3/2/2]**.
**App rule**: use pure content for everyone (simpler, matches AAOIFI), and note the Hanafi view in the docs. Status: ✅ if we add grams + karat fields, otherwise the user enters a money value and we skip karat (🚩 limit).

## 4. Hawl (the one-year rule)

### Lunar year

A hawl is one **lunar year**, about 354.37 days. **App rule**: 354 days. Ruby has no Hijri calendar built in, so we don't convert to Hijri dates. State it as a limit.

### Must wealth stay above nisab the whole year? ⚠️ Disagreement

| Madhhab | Rule | Source |
|---|---|---|
| **Hanafi** | Nisab needed at the **start and end** of the year. Dips below nisab in between don't matter, unless the wealth goes to **zero** (then the year restarts). | [S1 Ibn 'Abidin], [S7 NZF] |
| **Shafi'i** | Nisab needed **throughout** the year. One day below nisab restarts the year. (For trade goods, the main Shafi'i view checks value only at year-end 🔍.) | [S3 al-Nawawi], [S7 NZF] |
| **Hanbali** | Nisab needed **throughout** the year. A tiny, brief shortfall may be overlooked per some texts 🔍. | [S4 Ibn Qudama], [S7 NZF] |
| **Maliki** | Cash: nisab needed throughout 🔍. Profits on the principal take the principal's hawl. | [S2], 🔍 Verify with scholar |

### New money during the year ⚠️ Disagreement

- **Hanafi**: new money of the same kind joins the existing hawl. Everything you own on the zakat date is counted **[S1]**.
- **Shafi'i, Hanbali, Maliki**: new money from outside (salary, gift, inheritance) starts **its own hawl**. Profits on existing trade capital follow the original hawl **[S2–S4]**.
- **Modern practice**: most zakat guides (NZF, AAOIFI for institutions) use **one zakat date** and count everything owned that day, because tracking each deposit separately is impractical.

**App rule**: one zakat date per user for all madhhabs. The difference is only in the nisab check:
- `start_end` mode (Hanafi): balance ≥ nisab on day 0 and day 354, and > 0 every day.
- `continuous` mode (Shafi'i, Hanbali, Maliki): balance ≥ nisab every day for 354 days.

We say clearly in the docs that we don't track a separate hawl per deposit (Shafi'i/Hanbali/Maliki classical rule). Status: ✅ calculated (with that limit stated).

**Why this fits Sure**: Sure already stores **one balance per account per day** (`balances` table). A backdated edit rebuilds those balances, so the hawl check updates on its own (see sure-data-map.md §2).

## 5. Rate: 2.5% lunar vs 2.577% solar

- **2.5%** for cash, gold, silver and trade goods over a lunar year. Agreed by all four madhhabs **[S1–S4]**.
- **2.577%** if the user uses a solar (Gregorian) year, because the solar year is ~11 days longer: 2.5% × 365 ÷ 354 ≈ 2.577%. AAOIFI permits it **[AAOIFI 3/2/4]** (2.5775% in a leap year). NZF accepts it but recommends the lunar year **[S7]**.

**App rule**: lunar (354 days, 2.5%) by default; solar (365 days, 2.577%) as an option. Status: ✅.

## 6. Debts you owe ⚠️ Big disagreement

| Madhhab / body | Do debts reduce zakat? | Source |
|---|---|---|
| **Hanafi** | **Yes.** Debts owed to people are deducted from zakatable wealth. | [S1] |
| **Maliki** | **Yes, from cash/gold/silver only**, and only if you don't have other surplus (non-essential) property that could pay the debt. Not from crops or livestock. | [S2] 🔍 |
| **Shafi'i** | **No** (main, "new" view of al-Shafi'i). You pay zakat on full assets. | [S3 al-Nawawi, Minhaj] |
| **Hanbali** | **Yes**, for "hidden" wealth (cash, gold, silver, trade goods). | [S4 Ibn Qudama, al-Mughni] |
| **AAOIFI** | Deduct liabilities and **instalments due in the coming period**. Debts taken to buy **non-zakatable** fixed assets (e.g. a house you live in) are **not** deducted. Interest owed is not deducted. | [AAOIFI 2/1/1, 6/2/1–6/2/4] |
| **Many contemporary scholars** (e.g. Mufti Taqi Usmani, NZF) | For long debts like a mortgage, deduct only the **next 12 months** of instalments, not the whole loan. | [S7], [S8] 🔍 |

**App rule**:
- Hanafi, Maliki, Hanbali: deduct credit cards and other short debts in full, and **12 months of instalments** for loans (Sure has loan term and payment data for fixed-rate loans).
- Shafi'i: deduct nothing, and show "debts aren't deducted in the Shafi'i school" on screen.
- Maliki's "only if no surplus property" condition: 🚩 shown as a note; we don't model surplus property.
- Optional "AAOIFI" mode: don't deduct debts that financed a residence.

Status: ✅ calculated (12-month rule is a stated assumption).

## 7. Currencies and prices

- **Value on the zakat date**: assets are valued at **market value on the zakat date**, not at purchase cost **[AAOIFI 3/2, 5/3/4]**, **[S6 Qaradawi]**.
- **Convert** every account into the user's main currency at the exchange rate **on the zakat date**. Sure has dated rates (`money.exchange_to(currency, date:)`).
- **Nisab in money** = 85 g × gold price per gram (or 595 g × silver price) **on that date**. For the continuous hawl check, use each day's price if available; otherwise use the zakat-date price for the whole year and say so (🚩 limit).
- Gold price source: Sure lists XAU/XAG as currencies; test whether the rate provider returns them, otherwise ask the user for a manual price per gram.
- 1 troy ounce = 31.1035 g. So 85 g = 2.733 oz, 595 g = 19.13 oz.

## 8. Rulings matrix

Columns: what the asset is in Sure, then each madhhab, then contemporary bodies, then our status. "All four" means all four madhhabs agree.

### 8a. Cash and money

| Asset | Sure account | Hanafi | Maliki | Shafi'i | Hanbali | Contemporary | Status |
|---|---|---|---|---|---|---|---|
| Cash, current/savings account | Depository (cash, checking, savings, money market) | Zakatable | Zakatable | Zakatable | Zakatable | Paper money takes the ruling of gold/silver (OIC Fiqh Academy on paper currency 🔍 resolution no.) **[S5]** | ✅ |
| Fixed deposit / CD | Depository (CD) | Principal zakatable | Same | Same | Same | Interest isn't yours: give it all to charity, zakat on principal only **[AAOIFI 5/3/3]** | ✅ principal = balance; 🚩 can't split interest |
| HSA | Depository (HSA) | Zakatable if you can access it | Same | Same | Same | Same logic as cash | ✅ |
| Foreign currency | Any account in another currency | Zakatable, converted at zakat-date rate | Same | Same | Same | [AAOIFI 3/2] | ✅ |

### 8b. Gold, silver and jewelry

| Asset | Sure account | Hanafi | Maliki | Shafi'i | Hanbali | Contemporary | Status |
|---|---|---|---|---|---|---|---|
| Gold/silver bars, coins, savings | OtherAsset or Investment "gold" (+ category `gold_stored`) | Zakatable | Zakatable | Zakatable | Zakatable | All agree | ✅ |
| ⚠️ Women's jewelry, permissible, **worn** | OtherAsset (`jewelry_personal`) | **Zakatable** **[S1]** | **Exempt** **[S2]** | **Exempt** (main view) **[S3]** | **Exempt** **[S4]** | Qaradawi: exempt within customary amounts **[S6]**. Ibn Baz and Ibn 'Uthaymin: zakatable (cautious view) 🔍 | ✅ by madhhab, with the disagreement shown |
| Jewelry **stored** / kept as savings / for sale | OtherAsset (`gold_stored`) | Zakatable | Zakatable | Zakatable | Zakatable | All agree | ✅ |
| Jewelry worn in **excess** of custom | OtherAsset | Zakatable | Zakatable 🔍 | Zakatable (israf) **[S3]** | Zakatable 🔍 | "Excess" isn't defined in numbers | 🚩 user decides |
| Men's gold jewelry (impermissible for men) | OtherAsset | Zakatable | Zakatable | Zakatable | Zakatable | All agree | ✅ treated as `gold_stored` |
| Gems (diamonds, pearls) for personal use | OtherAsset | Exempt | Exempt | Exempt | Exempt | Zakatable only if held for trade | ✅ exempt unless trade |
| Gold ETF / gold fund | Investment ("gold ETF") | 🔍 | 🔍 | 🔍 | 🔍 | Some treat physically backed gold ETFs as gold; others as shares. Verify with scholar. | 🚩 counted at market value, note shown |

### 8c. Real estate and land (intent decides everything)

| Asset | Sure account | Hanafi | Maliki | Shafi'i | Hanbali | Contemporary | Status |
|---|---|---|---|---|---|---|---|
| Home you live in (residence) | Property (any subtype), category `personal` | Exempt | Exempt | Exempt | Exempt | All agree: personal-use property | ✅ exempt |
| Rental property: the building | Property (`rental`) | Exempt | Exempt | Exempt | Exempt | Building exempt **[AAOIFI 4/2/1]**, OIC Fiqh Academy (rented property) **[S5]** 🔍 | ✅ exempt |
| Rental **income** | Arrives in a Depository account | Zakatable once received, joins your cash | Zakatable, new hawl from receipt 🔍 | Zakatable, new hawl from receipt | Zakatable; one narration from Ahmad: zakat on receipt 🔍 | Unspent rent zakatable at year-end **[AAOIFI 4/2/1]**. ⚠️ Qaradawi proposed 10% of net rent (like crops), a minority view **[S6]** | ✅ automatically, through the bank balance |
| Property **for resale** (flipping, developer stock) | Property, category `trade` | Trade goods: market value yearly | ⚠️ Active trader (*mudir*): yearly. Waiting for a price rise (*muhtakir*): **one year's zakat when sold** **[S2]** | Trade goods: market value yearly | Trade goods: market value yearly | Trade goods **[AAOIFI 5/2/1]** | ✅; 🚩 Maliki *muhtakir* shown as "pay one year on sale" |
| Land for resale | Property (plot / land), category `trade` | Same as above | Same as above | Same | Same | Same | ✅ |
| Land held with no plan to sell / for future building / "investment" | Property (plot / land), `personal` | Exempt: trade intent must exist when you bought it **[S1]** | Exempt | Exempt | Exempt (main view). ⚠️ Another narration: intent formed later counts **[S4]** 🔍 | A decision to sell later doesn't make it trade goods until sold, for most | ✅ exempt; note shown |
| Agricultural land | Property (agricultural) | Land exempt; produce has its own zakat ('ushr) | Same | Same | Same | Produce zakat (5–10%) is a different system | ⛔ produce zakat not supported |
| Commercial property used for your own business | Property (commercial) | Exempt (fixed asset) | Exempt | Exempt | Exempt | Exempt **[AAOIFI 4/1]** | ✅ exempt |
| "Investment property" / "second home" (Sure subtypes) | Property | Depends on intent | | | | Sure can't tell rental from resale | 🚩 user must pick a category |

### 8d. Trade, business, vehicles

| Asset | Sure account | Hanafi | Maliki | Shafi'i | Hanbali | Contemporary | Status |
|---|---|---|---|---|---|---|---|
| Business inventory / trade goods | OtherAsset, category `trade` | Market value yearly | Mudir: yearly; muhtakir: once on sale **[S2]** | Market value yearly | Market value yearly | Market value at year-end **[AAOIFI 5/3/4]**. Zahiri school (outside the four) didn't require it; ignore for us | ✅ (Maliki note) |
| Business fixed assets (equipment, shop fittings) | OtherAsset | Exempt | Exempt | Exempt | Exempt | Exempt **[AAOIFI 4/1]** | ✅ exempt |
| Personal car | Vehicle | Exempt | Exempt | Exempt | Exempt | All agree | ✅ exempt |
| Car for resale (dealer) | Vehicle, category `trade` | Trade goods | Trade goods (mudir/muhtakir) | Trade goods | Trade goods | | ✅ |

### 8e. Money owed to you (receivables)

| Asset | Sure account | Hanafi | Maliki | Shafi'i | Hanbali | Contemporary | Status |
|---|---|---|---|---|---|---|---|
| **Good** receivable (borrower can and will pay) | OtherAsset, `receivable_good` | Zakatable every year; payment can wait until collected, then pay for all past years **[S1]** | ⚠️ A loan you gave (*qard*): **one year's zakat when collected** **[S2]** | Zakatable every year, pay now if the debt is due **[S3]** | Zakatable every year, payable when collected **[S4]** | Zakatable yearly, may postpone until collection **[AAOIFI 5/3/1–5/3/2]** | ✅ counted yearly (Hanafi, Shafi'i, Hanbali); 🚩 Maliki: excluded now, note "pay one year on collection" |
| **Doubtful** receivable (borrower broke or denying) | OtherAsset, `receivable_doubtful` | No zakat for past years (*mal dimar*) **[S1]** | One year's zakat on collection **[S2]** | Zakat for all past years when collected (main view) **[S3]** 🔍 | Two narrations: past years on collection, or none 🔍 **[S4]** | One year after collection **[AAOIFI 5/3/1]** | 🚩 excluded from total, explained |
| Dowry (mahr) still owed to wife | OtherAsset | Weak debt: no zakat until received + a year **[S1]** | 🔍 | Zakatable if collectible 🔍 | 🔍 | Verify with scholar | ⛔ limit |

### 8f. Investments, crypto, pensions

| Asset | Sure account | Hanafi | Maliki | Shafi'i | Hanbali | Contemporary | Status |
|---|---|---|---|---|---|---|---|
| Stocks bought **to trade** (short-term) | Investment (brokerage), category `trading` | Trade goods by analogy: market value | Same (mudir/muhtakir 🔍) | Same | Same | Market value **[AAOIFI 5/3/4/13]** | ✅ |
| Stocks held **long-term** (for dividends) | Investment, category `long_term` | Classical texts predate companies | | | | ⚠️ (a) Zakat on the company's zakatable assets per share (cash, receivables, inventory) **[AAOIFI 4/2/4]**, OIC Fiqh Academy on shares **[S5]** 🔍. (b) If unknown, estimate; some guides use ~25–30% of market value as a proxy 🔍. (c) Some scholars: full market value (cautious view) **[S6]** 🔍 | ✅ with a user-entered ratio (default 100% = cautious, editable), method shown |
| Mutual funds / index funds / ETFs | Investment | Same as stocks | | | | Same as stocks | ✅ same as long-term stocks |
| Dividends received | Arrives in cash | Counted as cash | | | | | ✅ automatically |
| Crypto held as savings or for trade | Crypto (wallet, exchange) | Classical texts silent | | | | ⚠️ Most contemporary answers that accept crypto as wealth: zakatable at market value on the zakat date, like money/trade goods (NZF, SeekersGuidance) **[S7, S10]**. ⚠️ Darul Uloom Karachi fatwa (June 2026, Mufti Taqi Usmani among signatories): crypto is **not** *mal* (wealth) in Sharia **[S11]**, which would put it outside zakat 🔍. | ✅ market value, disagreement shown |
| Staked / locked crypto | Crypto | | | | | Unclear; access is restricted | 🚩 user decides |
| ⚠️ Pension / 401k / IRA (not accessible yet) | Investment (401k, IRA, pension) | Weak ownership arguments: many Hanafi muftis say no zakat on employer-controlled funds until received 🔍 | 🔍 | 🔍 | 🔍 | Three views: (a) none until accessible; (b) on the amount you could withdraw now, minus penalties and taxes; (c) full balance yearly. Verify with scholar **[S7]** 🔍 | 🚩 shown separately, not added; user can enter an accessible amount |

### 8g. Liabilities (deducted per section 6)

| Liability | Sure account | Hanafi | Maliki | Shafi'i | Hanbali | AAOIFI | Status |
|---|---|---|---|---|---|---|---|
| Credit card balance | CreditCard | Deduct | Deduct from cash/gold 🔍 | Not deducted | Deduct | Deduct (current liability) | ✅ |
| Personal debt to family/friends | OtherLiability | Deduct | Deduct from cash/gold | Not deducted | Deduct | Deduct if due | ✅ |
| Mortgage | Loan (mortgage) | Deduct next 12 months (contemporary) 🔍 | Same 🔍 | Not deducted | Same 🔍 | **Not deducted** (financed a non-zakatable asset) **[AAOIFI 6/2/2]** | ✅ 12-month rule |
| Business loan used to buy stock | Loan (business) | Deduct | Deduct | Not deducted | Deduct | Deduct **[AAOIFI 6/2/1]** | ✅ 12-month rule |
| Interest owed | Part of loan balance | | | | | Not deducted **[AAOIFI 6/2/4]** | 🚩 can't split, limit |

### 8h. Who pays

| Question | Hanafi | Maliki | Shafi'i | Hanbali | Status |
|---|---|---|---|---|---|
| Zakat is on each **owner**, not the household | All agree | | | | ✅ per user, accounts they own |
| Children's wealth | **No zakat** on minors | Zakatable, guardian pays | Zakatable, guardian pays | Zakatable, guardian pays | ⛔ limit (Sure has no "child" account owner) |
| Jointly owned asset | Each pays on their share | | | | ⛔ limit (one owner per account) |

## 9. Worked examples (test cases)

Assumptions for every example, unless stated:

- Main currency **USD**. Gold **$100 per gram pure**, silver **$1 per gram** (round numbers for easy testing, not real prices).
- Gold nisab = 85 × $100 = **$8,500**. Silver nisab = 595 × $1 = **$595**.
- Lunar year (354 days), rate 2.5%, gold nisab, unless stated.

### Example 1: Simple cash (baseline)

- Savings account: $10,000, unchanged all year. No debts.
- **All four madhhabs**: $10,000 ≥ $8,500 for the whole year → zakat = **$250.00**.
- Tests: basic flow, rule text says "2.5% of cash, nisab met for one lunar year".

### Example 2: Balance dips mid-year (hawl difference + backdated edit)

- Start of year: $10,000. Day 150: user withdraws $7,000 (balance $3,000). Day 300: deposits $7,000 (balance $10,000). Zakat date: day 354.
- Add the day-150 withdrawal as a **backdated** transaction after first loading the page, to test that results update.

| Madhhab | Result | Why |
|---|---|---|
| Hanafi | **$250.00** | Above nisab at start and end, never zero |
| Shafi'i, Hanbali, Maliki | **$0**, new hawl starts day 300 | Fell below $8,500 during the year |
| Any madhhab with **silver** nisab ($595) | **$250.00** | Never fell below $595 |

### Example 3: Debts (largest madhhab difference)

- Cash $20,000. Credit card $2,000. Mortgage on the family home: $150,000 balance, $1,000 a month (next 12 months = $12,000). Home worth $300,000.
- Home: exempt everywhere (residence).

| Rule set | Zakatable after debts | Nisab (gold $8,500) | Zakat |
|---|---|---|---|
| Hanafi / Hanbali (12-month rule) | 20,000 − 2,000 − 12,000 = 6,000 | Below | **$0** |
| Hanafi with **silver** nisab | 6,000 | Above $595 | **$150.00** |
| Maliki (12-month rule, no surplus property) | 6,000 | Below | **$0** |
| Shafi'i (no deduction) | 20,000 | Above | **$500.00** |
| AAOIFI mode (mortgage not deducted) | 20,000 − 2,000 = 18,000 | Above | **$450.00** |

### Example 4: Jewelry worn vs stored, with karat

- 100 g of **21k** jewelry the user wears → pure 87.5 g → $8,750.
- 100 g of **24k** bars in a safe → $10,000.

| Madhhab | Counted | Zakat |
|---|---|---|
| Hanafi | 8,750 + 10,000 = 18,750 | **$468.75** |
| Maliki, Shafi'i, Hanbali | 10,000 (worn jewelry exempt) | **$250.00** |

- Edge test: change bars to 50 g ($5,000). Majority: $5,000 < $8,500 → **$0**. Hanafi: 13,750 → **$343.75**.

### Example 5: Real estate by intent

- Home (residence) $300,000. Rental flat $200,000. Plot of land bought to resell $50,000. Bank $5,000 (includes rent received).

| Madhhab | Counted | Zakat |
|---|---|---|
| Hanafi, Shafi'i, Hanbali | Land 50,000 + bank 5,000 = 55,000 | **$1,375.00** |
| Maliki, user marks themselves a *muhtakir* (waiting to sell) | Bank 5,000 only (land pays one year at sale) | **$0** now; flag on land: "one year's zakat (2.5% of sale price) due when sold" |

- Tests: home and rental building never counted; changing the land's category to `personal` removes it.

### Example 6: Money owed to you

- Bank $7,000. Lent a friend $3,000 (good). Lent a relative who went bankrupt $2,000 (doubtful).

| Madhhab | Counted | Zakat |
|---|---|---|
| Hanafi, Shafi'i, Hanbali | 7,000 + 3,000 = 10,000 | **$250.00** |
| Maliki | 7,000 (loan pays one year on collection) | **$0**, with a flag |
| All | Doubtful $2,000 excluded | Flag explains each madhhab's rule on collection |

### Example 7: Investments, crypto, pension

- Trading stocks $6,000. Long-term stocks $20,000, user enters "zakatable assets = 30% of value". Crypto $4,000. 401k $30,000 (can't withdraw without penalty).
- All four madhhabs (contemporary rulings apply equally):
  - Counted: 6,000 + (20,000 × 30%) + 4,000 = 16,000 → **$400.00**.
  - If the user sets long-term ratio to 100% (cautious view): 6,000 + 20,000 + 4,000 = 30,000 → **$750.00**.
  - 401k: not in the total; flagged with the three views.

### Example 8: Two currencies and solar year

- USD bank $5,000. ILS bank ₪20,000. Rate on zakat date: 1 USD = 3.70 ILS (test fixture value).
- ILS in USD = 20,000 ÷ 3.70 = $5,405.41. Total = $10,405.41 ≥ $8,500.
- Lunar: × 2.5% = **$260.14**. Solar (user chose solar year): × 2.577% = **$268.15**.
- Tests: conversion uses the zakat-date rate, not today's rate; changing the rate fixture changes the result.

## 10. Sources

Classical (the main relied-on texts of each school):

- **[S1] Hanafi**: al-Kasani, *Bada'i' al-Sana'i'*, Kitab al-Zakat; al-Marghinani, *al-Hidaya*; Ibn 'Abidin, *Radd al-Muhtar* (Hashiyat Ibn 'Abidin).
- **[S2] Maliki**: Khalil, *al-Mukhtasar*; al-Dardir, *al-Sharh al-Kabir* with al-Dasuqi's *Hashiya*; Ibn Rushd, *Bidayat al-Mujtahid* (compares all schools).
- **[S3] Shafi'i**: al-Nawawi, *al-Majmu' Sharh al-Muhadhdhab* and *Minhaj al-Talibin*.
- **[S4] Hanbali**: Ibn Qudama, *al-Mughni*; al-Buhuti, *Kashshaf al-Qina'*; al-Mardawi, *al-Insaf*.
- **[S9] Comparative**: *al-Mawsu'a al-Fiqhiyya al-Kuwaitiyya* (Kuwait Encyclopedia of Fiqh), entry "Zakat"; al-Jaziri, *al-Fiqh 'ala al-Madhahib al-Arba'a*.

Contemporary:

- **[AAOIFI]** AAOIFI Shari'ah Standard No. 35, *Zakah*. Sections cited: 2/1/1 (zakat base and deductions), 3/2/2 (nisab 85 g gold, 595 g silver), 3/2/4 (2.577% solar), 4/1 (operating assets exempt), 4/2/1 (rented property), 4/2/4 (shares held to retain), 5/2/1 (real estate for sale), 5/3/1–5/3/3 (receivables), 5/3/4/13 (trading shares), 6/2/1–6/2/4 (which debts are deducted). Summary: [islamicmarkets.com](https://islamicmarkets.com/publications/zakah-scope-of-standard). Analysis: [Journal of Money Laundering Control 2021](https://www.emerald.com/insight/content/doi/10.1108/JMLC-10-2020-0117/full/html).
- **[S5] OIC International Islamic Fiqh Academy (IIFA)** resolutions on paper currency, zakat on debts, rented buildings, and company shares (1980s sessions). 🔍 Get exact resolution numbers from iifa-aifi.org before citing them in the app.
- **[S6]** Yusuf al-Qaradawi, *Fiqh al-Zakah* (1969; English translation by Monzer Kahf).
- **[S7]** National Zakat Foundation (UK) knowledge base: [nisab for the whole year](https://nzf.org.uk/knowledge/is-it-necessary-to-own-zakatable-assets-above-the-nisab-threshold-for-the-entire-year/), [solar year](https://nzf.org.uk/knowledge/can-a-solar-year-be-used-for-zakat-calculation/), [hawl differences](https://nzf.org.uk/knowledge/is-there-a-difference-of-opinion-with-regards-to-the-passing-of-a-year/), [bitcoin](https://nzf.org.uk/news/is-there-a-zakat-levy-on-ones-bitcoin-holdings/).
- **[S8]** Mufti Muhammad Taqi Usmani, writings on zakat (contemporary Hanafi; deducting only current instalments of long-term debts). 🔍 Find the exact title before quoting.
- **[S10]** SeekersGuidance, [Is zakat payable on cryptocurrencies?](https://seekersguidance.org/answers/zakat/is-zakat-payable-on-cryptocurrencies/).
- **[S11]** Darul Ifta, Jamia Darul Uloom Karachi, fatwa of 10 June 2026 that crypto isn't *mal*, reported in [Dawn, July 2026](https://www.dawn.com/news/2014534).
- Also useful: [Saudi ZATCA summary of zakat fiqh](https://zatca.gov.sa/en/MediaCenter/Publications/Documents/Summary%20Fiqh%20of%20Zakat%20Estimation%20Book-En.pdf) (for businesses).

## 11. Verify-with-scholar list (ask a mentor before the demo)

1. Default nisab basis: silver for Hanafi and gold for others, or gold for all?
2. Maliki hawl rule for cash: continuous, or end-of-year? And the Maliki surplus-property condition on debts.
3. Hanbali relied-on view on doubtful receivables.
4. Gold ETFs: treat as gold or as shares?
5. Pensions/401k: which view to show first.
6. Exact IIFA resolution numbers and Taqi Usmani source title.
7. Whether showing the Darul Uloom Karachi crypto fatwa next to the majority view is fair.

## 12. Known limits (planned)

The limits of what was actually built are in [implementation.md](implementation.md#known-limits).

- One zakat date per user; no separate hawl per deposit.
- Hawl = 354 days; no Hijri calendar conversion.
- Gold/silver price on non-zakat dates may use the zakat-date price.
- Interest isn't separated from principal.
- Intent (residence/rental/trade) is a user-chosen category; wrong category = wrong result.
- No livestock, crops, minerals, rikaz or zakat al-fitr.
- No joint ownership, no children's accounts.
- Long-term share ratio and pension amounts are user estimates.
- This is an estimate tool, not a fatwa. Users should confirm with a qualified scholar.
