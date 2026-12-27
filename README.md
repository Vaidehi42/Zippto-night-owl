# Zippto Night Owl — Night Delivery Analysis

India AI Open, Round 2, Data Analyst (Build). Should Zippto keep / scale midnight–4AM delivery, given the CFO thinks nights burn cash and Growth says they build a habit?

## Contents

- **`report.pdf`** / `report.md` — the full report: data quality (M1), unit economics (M2), the 12 questions (M3), experiment readout (M4), CFO memo (M6), AI judgment (M7), and bonus analysis.
- **`zippto_night_owl_analysis.ipynb`** — the full analysis notebook (data cleaning → metrics → the 12 questions → experiment stats → Power BI exports), executed with outputs saved.
- **`answer_table.md`** — all 12 questions, their answers, and the query behind each one, in one table.
- **`queries.sql`** — SQL equivalents of all 12 questions (PostgreSQL-flavoured), for a cleaned `orders_clean` table.
- **`cfo_memo.md`** — the 1-page CFO memo (also folded into `report.pdf`, Section 6).
- **`ai_judgment.md`** — where AI helped, how it was checked, and one place it was wrong (also folded into `report.pdf`, Section 7).
- **`data/dashboard/`** — flat CSV exports for the Power BI dashboard (M5): order-level fact table since launch (with margin fields), refunds, store-night cost table, weekly experiment summary, and the per-city night-margin summary.

## Headline finding

Night delivery is margin-negative today (−₹21.52/order vs +₹97.17/order in the day), driven mostly by fixed store-night overhead spread over a comparatively small number of orders (worst in Hyderabad and Gurugram). The night free-delivery experiment shows a statistically clean randomisation and a real 14.85% average lift in night orders per user — but that lift is almost entirely a week-1/week-2 novelty effect that has decayed to ~zero by week 8, with no measurable effect on conversion or AOV, while cutting per-order margin by about a third. Recommendation: keep night delivery running, don't scale the discount as it stands. Full reasoning in `cfo_memo.md`.

## Reproducing

The notebook expects `orders.csv`, `customers.csv`, `stores.csv`, `riders.csv`, `experiment_assignment.csv`, `cost_rider_by_hour.csv` and `cost_sheet.json` in the same folder (included in this repo). Run top to bottom; it writes the Power BI CSVs to `data/dashboard/` as its last step.

## Dashboard (M5)
Built in Streamlit from the CSVs in `data/dashboard/`. Live dashboard: https://zippto-night-owl-hwym9ftrputzf5srs5zcpn.streamlit.app/
