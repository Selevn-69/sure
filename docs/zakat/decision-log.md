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
