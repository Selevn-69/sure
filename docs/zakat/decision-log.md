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
