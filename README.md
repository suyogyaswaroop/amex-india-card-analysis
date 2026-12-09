# Amex India card analysis: premium vs volume

**Question:** Is American Express India's competitive advantage driven by card scale or by spending intensity per outstanding card, and how does this compare with other card issuers?




**Live dashboard (Tableau Public):** https://public.tableau.com/app/profile/suyogya.swaroop/viz/AMEXAnalysis_17967278357310/Dashboard1

![Dashboard](dashboard/dashboard.png)

## Key findings (all from RBI data; period Apr 2023 to Mar 2026)

1. **Amex has the highest spend per card of the eight issuers compared, in every financial year.** Average monthly spend per card rose from about ₹30,000 (FY24) to about ₹36,800 (FY25) and about ₹41,400 (FY26). In FY26 that is roughly 1.9x HDFC and 2.0x Citi.
2. **Amex is mid-sized in cumulative transaction volume.** Its card spend over the three years is about ₹1.8 trillion, against about ₹17.3 trillion for HDFC (roughly a tenth).
3. **Cards and spend per card moved in opposite directions recently.** Cards outstanding peaked at about 1.47M in Feb 2025 and fell about 10.6% to about 1.31M by Mar 2026. In FY26, average spend per card rose about 12.5% over FY25, total spend rose about 8.4%, and average cards fell about 3.6%.
4. **Online share of spend has drifted down.** It fell from about 76% (FY24) to about 72% (FY26) for Amex. Citi is higher, at about 80% in FY26. (Sheets analysis, charts in `google_sheets/charts`.)

**Bottom line:** Amex's edge is spend per card, not scale.




## Data

- Source: RBI, *Bank-wise ATM/POS/Card Statistics* (monthly releases on the RBI website), 36 files, Apr 2023 to Mar 2026. The raw files are not included; download them from RBI.
- Used: credit card columns only (cards outstanding, PoS, online and other transaction volume and value). Values in the RBI files are in Rs '000.
- Peers compared: HDFC, ICICI, SBI, Axis, Citi, HSBC and Standard Chartered. I chose this set (a mix of large Indian issuers and premium/foreign issuers).
- The May 2021 to Aug 2022 RBI restriction on Amex's new domestic customer onboarding falls before this window.

## How it was built

| Step | Tool | What was done |
|---|---|---|
| 1. Merge | Python (pandas) | `python/merge_rbi_cards.py` reads all 36 monthly files into one table (`data/rbi_credit_cards.csv`) and runs checks (36 months, no duplicates, Amex present every month, bank totals match RBI's Total row) |
| 2. Metrics and charts | Google Sheets | Four calculated columns (total spend, spend per card, average ticket, online share), plus three summary tables and charts. Saved as `google_sheets/amex_metrics_and_pivots.xlsx`; the Pivots sheet holds summary tables built with SUMIFS from the Metrics sheet, not live pivot tables |
| 3. Analysis | SQL (SQLite) | Four queries in `sql/amex_final_queries.sql`, outputs in `sql/query_outputs/` |
| 4. Dashboard | Tableau Public | Built from `data/dashboard_data.csv` (the Metrics sheet filtered to Amex and 7 peers, with a financial-year column) |

**SQL queries**

| Query | Answers |
|---|---|
| Q1 | Amex monthly cards, spend and spend per card, with change vs the same month last year |
| Q2 | Amex average cards, total spend and monthly spend per card by financial year |
| Q3 | Year-on-year growth in spend, split into cards and spend per card |
| Q4 | FY26 spend per card, Amex vs the seven peers |

**AI assistance:** I built this with Claude as a development assistant. I defined the question and scope, ran each step myself, and checked the numbers against the data.




## Definitions

- **Total spend** = PoS + online + other card spend, in rupees (monthly flow).
- **Spend per card** = total spend / credit cards outstanding (monthly). Cards outstanding is a month-end snapshot, so annual figures use averages: average monthly spend / average cards.
- **Average ticket** = total spend / number of transactions. **Online share** = online spend / total spend.
- **Financial year** runs April to March (FY26 = Apr 2025 to Mar 2026).

## Limitations

- RBI data covers cards and spend for Amex's India card business only. It does not show profit, rewards cost, credit losses or customer income, hence these dimensions are outside the scope of this analysis.
- Card counts are net of closures. The data cannot separate new issuance from cancellations, so the fall in cards since Feb 2025 is reported but not explained.
- March is seasonally strong. The Mar 2026 KPI on the dashboard (₹50,190 per card) is a seasonal high; annual comparisons use financial-year averages.
- Growth in spend per card is 12.5% on the SQL basis (average spend / average cards). Averaging the monthly ratios, as the dashboard chart does, gives about 12.9%.
- Dashboard chart 3 uses truncated axes (noted on the chart). Google Sheets, not Excel, was used for the spreadsheet step.
- The SQL file uses shortened column names (for example `credit_cards_out`) because the import tool cut them to 16 characters.




## Repository structure

```
data/             rbi_credit_cards.csv (merged RBI data), dashboard_data.csv (dashboard input)
python/           merge_rbi_cards.py
google_sheets/    amex_metrics_and_pivots.xlsx, charts/
sql/              amex_final_queries.sql, query_outputs/
dashboard/        dashboard.png
```

## To reproduce

1. Download the 36 monthly RBI files and keep them in one folder.
2. `pip install pandas openpyxl`, then `python merge_rbi_cards.py "<folder>" rbi_credit_cards.csv`.
3. Load the CSV into SQLite as a table named `cards` and run `sql/amex_final_queries.sql`.

---
Suyogya Swaroop · [LinkedIn](https://linkedin.com/in/suyogya-swaroop) · [GitHub](https://github.com/suyogyaswaroop)
