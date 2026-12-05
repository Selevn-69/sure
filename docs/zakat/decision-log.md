# Decision log: Zakat feature (Team Outlier)

Newest at the bottom. Each entry: date, decision, why, alternatives considered.

## 2026-12-04
- **Rulings matrix drives the code.** Each madhhab is a configuration, not hard-coded logic. Why: transparent, testable, easy to extend.
- **No AI for calculating amounts.** Cases we don't cover show "Not calculated: needs a scholar" with the reason, plus a question the user can take to a scholar. Why: the brief rewards correct results and clear limits. A guessed amount risks being wrong.
- **Users opt in and pick their madhhab.** Results follow that madhhab, and the app says where the madhhabs differ.
- **Gold and silver prices:** try a live price first, fall back to a price the user enters, and always show the price's date and source.
- **Local development uses WSL2 with Ubuntu on Windows.** Why: Sure's official Windows guide recommends it.
- **Research is split into two files:** zakat-research.md for the rulings, sure-data-map.md for the app.
- **Proposed, not yet confirmed:** one "zakat category" field on each account, madhhab and nisab choices stored in user settings, hawl counted as 354 days.
- **Sure only records money and never pays it.** The zakat feature calculates and explains zakat, and it does not pay it. Known limit: the result is only as accurate as what the user records.

## 2026-12-05
- **Silver purity is entered as fineness (step 6).** The form lets users type fineness for silver, such as 925, and converts it to karat before saving: fineness ÷ 1000 × 24, so 925 becomes 22.2. Why: silver is sold by fineness, not karat.
- **Zakat is always in the sidebar (step 7).** The link shows for every user; the page itself asks for settings before calculating anything, which is how users opt in. Why: a preview gate would hide it from the people who need it.
- **Gold and silver prices are entered by hand for now.** The live-price fallback planned on 2026-12-04 is not built; see [implementation.md](implementation.md#known-limits).
- **One document for the feature.** [implementation.md](implementation.md) is the single reference for users and judges: what it does, how to use it, how it calculates, rules per madhhab with sources, and known limits. The research, data-map and this log are background and point to it instead of repeating it. Why: four overlapping files had started to disagree.
- **Docs change with the code.** Every code change updates implementation.md (and this log if a choice was made) in the same commit. Why: the docs are what users and judges read, so they must match the app.
- **Zakat is opt-in (change 1).** The page and sidebar link are hidden until the user turns on **Calculate zakat** in Settings → Preferences or during onboarding, where they can also pick a madhhab. Replaces "Zakat is always in the sidebar (step 7)". Why: most Sure users don't pay zakat, so it shouldn't appear for them; an explicit opt-in still keeps it easy to find, unlike a preview gate.
- **Manual prices are said out loud (change 1).** The settings form tells users prices are entered by hand in this hackathon version. A live feed waits for a reliable price API, rate-limit handling and a dated source for each price. Why: a live price without a date and source can't be shown or checked the way the result needs.
- **Zakat categories are automatic (change 2).** Each account takes a category from its Sure account type: depository → cash, investment → traded shares, crypto → crypto, vehicle → personal use, credit card and other liability → short-term debt, loan → long-term debt. Property and other assets can't be judged from the type, so their new and edit forms ask one question while zakat is on. The separate "Choose" step is gone; the Zakat page marks each line **Auto** or **You chose** and lets the owner change it. Why: asking about every account was the slowest part of setup, and Sure already knows most of the answers. Only choices are stored, so the automatic category follows a change of account type, and no migration is needed. Known cost: investments in pensions or held long term are counted until the user changes them (see [known limits](implementation.md#known-limits)).
- **Retirement investments are flagged by default (change 3).** Investment accounts with a retirement subtype (401(k), IRA, SIPP, RRSP, Super, Pillar 3a, NPS, EPF, Pension, Retirement and the others listed in [implementation.md](implementation.md#which-category)) take the "pension, ask a scholar" category instead of traded shares. The line explains the three scholarly views and leaves the account out of the total. Why: counting an inaccessible pension in full was the worst wrong guess the automatic categories made. The list is explicit rather than taken from Sure's tax treatment, which would catch HSAs and 529 plans and miss Roth accounts.
- **Ask a mufti is a visible placeholder (change 4).** Flagged lines get an **Ask a mufti** button that opens a question box with a drafted question, a "Not implemented yet" notice and a disabled send button. Nothing is saved or sent. This stands in for the "question the user can take to a scholar" planned on 2026-12-04, which had not been built. Why: shows where the flow goes without pretending a scholar is connected.
- **Fuller zakat dropdowns (change 4).** The property and other-asset questions now offer every category that fits, with the usual answers for the type first, worded for it (property: home, rented out to tenants, bought to sell, held for a better price, used for my own business; other asset: stored or worn gold and silver, goods to sell, likely or doubtful money owed, business equipment, something else). The Zakat page's Change dialog uses the same list. Why: testers couldn't find a clear option for a rented flat in the short list.
- **Ask a mufti sits next to Answer (change 5).** The button moved from flagged lines to lines still waiting for an answer (an unanswered property or other asset), styled like the Answer button beside it. Why: that's where the user is unsure what to fill in.

### Decisions from the build steps, recorded after the fact

These were made in steps 1 to 7 and documented in the code and in [implementation.md](implementation.md), but not logged here at the time.

- **Settled from the 2026-12-04 proposals.** Madhhab, nisab metal, zakat date, calendar and prices live in `users.preferences`, with no migration. The hawl is 354 days (lunar) or 365 (solar), with no Hijri conversion. The account's category went into its own table, `zakat_classifications`, rather than a column on `accounts`. Why: it also holds grams and karat, enforces that only the owner sets it, and leaves Sure's core table untouched.
- **Zakat is per owner.** Only accounts the user owns count, and only the owner can categorise them; family admins and full-control shares can't. Why: zakat is owed by each individual on what they own, not by the household.
- **Nothing is stored about the result.** It is recalculated on every visit from Sure's daily balances. Why: an edit, a backdated transaction or an import must change the result, and a stored result would go stale.
- **Zakat-date prices and exchange rates for the whole year.** Why: otherwise a price movement alone could make an earlier day dip below the nisab and restart the hawl, which isn't a change in what the user owns.
- **Negative balances count as zero.** Why: an overdrawn account is not negative wealth, and an overpaid card is not a negative debt.
- **Accounts closed during the zakat year are included.** Why: they held wealth until they closed, and moving money between accounts mustn't break the hawl.
- **Prices are cleared when the family's main currency changes.** Why: they were entered in the old currency and would be wrong by the exchange rate.
- **Missing data means "Not calculated", never a guess.** A missing balance, exchange rate, metal price or loan schedule leaves that account out with the reason. Why: the 2026-12-04 rule of no guessed amounts.
