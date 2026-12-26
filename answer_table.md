# Answer table — the 12 business questions

All figures computed on cleaned data (duplicates, test orders, city spellings fixed, timestamps in IST). "Since launch" = orders placed on or after 28 Sep 2026, 00:00 IST. Night = 00:00–03:59 IST. Full code is in `zippto_night_owl_analysis.ipynb`.

| # | Question | Answer | Query (pandas) |
|---|---|---|---|
| 1 | Delivered orders after cleaning (all 16 weeks) | **316,981** | `delivered = orders[orders.status=='DELIVERED']; len(delivered)` |
| 2 | Net GMV by city since launch (ranked) | **Bengaluru ₹3.21cr → Mumbai ₹2.92cr → Gurugram ₹1.70cr → Hyderabad ₹1.68cr** | `gmv_by_city = d_sl.groupby('city').gmv.sum(); refund_by_city = r_sl.groupby('city').gmv.sum(); gmv_by_city.add(refund_by_city, fill_value=0).sort_values(ascending=False)` |
| 3 | Share of orders since launch that are night orders | **16.89%** | `d_sl.is_night.mean() * 100` |
| 4 | AOV, night vs day, since launch | **Night ₹475.08 / Day ₹575.30** | `d_sl.groupby('is_night').gmv.mean()` |
| 5 | On-time %, night vs day, since launch | **Night 80.31% / Day 66.58%** | `d_sl['on_time'] = d_sl.delivered_minutes <= d_sl.promised_minutes; d_sl.groupby('is_night').on_time.mean()*100` |
| 6 | Contribution margin per order, night vs day, since launch | **Night −₹21.52 / Day +₹97.17** | `(night_orders.order_level_margin.sum() - total_store_night_cost) / len(night_orders)` and the day equivalent without the store-cost term (see notebook for the full margin build) |
| 7 | City with most negative contribution margin per night order | **Hyderabad (−₹52.14)**, then Gurugram (−₹50.65), Mumbai (−₹9.41), Bengaluru (−₹1.77) | `(margin_before_storecost_by_city - store_night_cost_by_city) / night_count_by_city` |
| 8 | Night repeat rate (of customers with ≥1 night order, % with ≥2) | **85.72%** (of 8,968 night-order customers) | `night_orders_per_customer = night_orders.groupby('customer_id').size(); (night_orders_per_customer >= 2).mean()*100` |
| 9 | Refund rate (refunded GMV / GMV), night vs day, since launch | **Night 3.71% / Day 1.66%** | `abs(r_sl[r_sl.is_night].gmv.sum()) / night_orders.gmv.sum() * 100` (and the day equivalent) |
| 10 | Duplicate order rows removed | **3,685** | `before - len(orders.drop_duplicates(subset='order_id', keep='first'))` |
| 11 | Raw rows with UTC timestamps | **102,224** | `orders_raw.created_at.str.endswith('Z').sum()` |
| 12 | Night orders per assigned user, free_delivery vs control, and % lift | **free_delivery 0.7467 / control 0.6501 → +14.85% lift** (95% CI on the difference [0.067, 0.126], p≈1.7e-10) | `full_users.groupby('experiment_group').night_orders.mean()` — see M4 in the notebook for the caveats on this headline number (randomisation is balanced, but the lift is not durable — see below) |

**Important caveat on Q12**, spelled out fully in M4: the 14.85% average lift is driven almost entirely by the first 1–2 weeks of the experiment. By week 8, free_delivery and control users are placing statistically indistinguishable numbers of night orders per week (0.084 vs 0.084). Conversion (whether a user ever orders at night) and AOV are also statistically indistinguishable between arms. The only thing free delivery robustly does is make each night order *less* profitable, because it removes the ~₹25 night delivery fee. See the CFO memo for the decision this implies.
