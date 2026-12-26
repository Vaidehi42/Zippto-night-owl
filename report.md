---
title: "Zippto Night Owl — Analysis Report"
subtitle: "Should Zippto keep / scale midnight-4AM delivery?"
author: "Data Analyst (Build), India AI Open Round 2"
date: "December 2026"
---

# 1. Overview

Zippto, a 10-minute grocery app, launched midnight-to-4AM (IST) delivery in 4 cities (Bengaluru, Mumbai, Gurugram, Hyderabad) 8 weeks ago (28 September 2026), and waived the delivery fee for a randomly-assigned half of users (the `free_delivery` arm of an experiment; the other half is `control`). This report answers: is night delivery worth running, and does the free-delivery incentive build a habit worth paying for?

**Bottom line:** keep night delivery, don't scale the free-delivery discount as it stands. Full reasoning in the CFO memo (Section 6).

---

# 2. Data quality (M1)

The raw dataset (`orders.csv`, 340,249 rows over 16 weeks) had five planted issues:

| Issue | Rows affected | Fix |
|---|---|---|
| Mixed UTC / IST timestamps | 102,224 raw rows stamped UTC (all `source_system == 'legacy_pos'`) | Converted `Z`-suffixed timestamps to IST (+5:30); treated the remaining 238,025 `app` rows as already-IST |
| City spelling variants | 13 raw spellings → 4 canonical cities | Lower-case + strip + lookup-map |
| Test orders | 917 rows (`is_test == True`, across DELIVERED/CANCELLED) | Dropped |
| Duplicate order rows | 3,685 rows removed (3,702 order_ids logged twice — once via each `source_system`, confirmed to be the same physical order by matching timestamps after timezone conversion) | `drop_duplicates(subset='order_id', keep='first')`, after timestamp fix |
| Refunds as negative rows | 10,005 REFUNDED rows (negative GMV, own `order_id`, not shared with the original order) | Kept as a separate slice, netted against GMV by city / night-day rather than order-to-order joined |

After cleaning: **316,981 DELIVERED**, **10,005 REFUNDED**, **8,661 CANCELLED** orders remain (CANCELLED orders are excluded from all revenue/margin analysis below — no revenue was realised on them).

---

# 3. Unit economics (M2)

Contribution margin per order = net revenue after discounts (22% of GMV-less-discount, plus the delivery fee) minus rider cost (varies by hour: ₹58 in the core night hours, ₹34 daytime, ₹42 in the shoulder hours) minus a flat ₹7 packaging cost. Night orders also carry a share of the ₹2,300-per-store-per-night fixed cost that night-enabled stores incur every night since launch — **including nights where that store had zero orders** — pooled and subtracted once from the night contribution total before dividing by the number of night orders.

**Night orders are margin-negative overall: −₹21.52/order, versus +₹97.17/order in the day.** The gap is driven mostly by the shared store-night cost (₹20.6 lakh total across 896 store-nights since launch) landing on a comparatively small number of night orders — not by bad unit-level behaviour: night AOV (₹475) is only ~17% below day AOV (₹575), and night orders are delivered *more* reliably (80.3% on-time vs 66.6% in the day).

By city, night margin ranges from near break-even in Bengaluru (−₹1.77/order) to clearly underwater in Hyderabad (−₹52.14) and Gurugram (−₹50.65) — see Section 4, Q7.

---

# 4. The 12 business questions (M3)

Full answers with their queries are in `answer_table.md` (reproduced in summary here; see that file or the notebook for the exact query behind each number):

1. Delivered orders after cleaning, all 16 weeks: **316,981**
2. Net GMV by city since launch (ranked): **Bengaluru ₹3.21cr → Mumbai ₹2.92cr → Gurugram ₹1.70cr → Hyderabad ₹1.68cr**
3. Night share of orders since launch: **16.89%**
4. AOV night vs day: **₹475.08 vs ₹575.30**
5. On-time % night vs day: **80.31% vs 66.58%**
6. Contribution margin per order, night vs day: **−₹21.52 vs +₹97.17**
7. Most negative night-margin city: **Hyderabad (−₹52.14/order)**
8. Night repeat rate (≥2 orders among ≥1-order customers): **85.72%** (of 8,968 customers)
9. Refund rate, night vs day: **3.71% vs 1.66%**
10. Duplicate order rows removed: **3,685**
11. Raw rows with UTC timestamps: **102,224**
12. Night orders/user, free_delivery vs control: **0.7467 vs 0.6501 (+14.85% lift)** — see Section 5 for why this headline number is misleading on its own.

---

# 5. Experiment readout (M4)

**Randomisation held up.** City mix is balanced across arms (chi² = 2.41, p = 0.49) and mean signup date is nearly identical between arms — no evidence of an assignment problem.

**But the effect doesn't hold up the way the headline number suggests:**

- **Conversion** (share of assigned users who ever place a night order) is statistically indistinguishable between arms: 21.53% (free_delivery) vs 21.18% (control), p = 0.38. Free delivery is not pulling new users into trying night ordering.
- **AOV** on night orders is indistinguishable: ₹475.54 vs ₹474.54, p = 0.71. The discount isn't changing basket size either.
- **Order-level margin** (before shared store cost) drops from ₹61.99 (control) to ₹37.26 (free_delivery) — mechanically, because free_delivery orders forgo the ~₹25 night delivery fee that control pays.
- **The frequency lift is front-loaded and decaying.** Night orders per assigned user, by week since launch: week 1 is ~37% higher in free_delivery than control (0.108 vs 0.079); by week 8 the two arms are statistically the same (0.084 vs 0.084). The 14.85% average lift reported in Q12 is real but is driven almost entirely by the first couple of weeks — a classic novelty effect, not a durable habit forming over the 8-week window observed.

**Conclusion:** the free-delivery offer looks like it's buying short-term trial, not a lasting habit, while making an already loss-making segment lose more per order.

---

# Bonus analysis

- **Do night adopters also order more during the day?** No — night-order adopters place slightly *fewer* day orders on average (3.44 vs 3.97, p = 6e-47) than non-adopters. There's no evidence night ordering is pulling in extra daytime habit; if anything there's mild time-of-day substitution.
- **4-week night demand forecast.** Weekly night-order volume since launch has been flat-to-declining (3,946 → 3,538 orders/week, a linear trend of about −52 orders/week). Projecting that trend forward: ~3,436 / 3,384 / 3,332 / 3,281 orders in weeks 9–12 — consistent with the novelty-decay finding above; there's no sign of organic growth in night demand yet.

---

# 6. CFO memo (M6)

See `cfo_memo.md` for the full 1-page memo. Summary: **keep night delivery, don't scale the free-delivery discount as it stands** — night orders lose ₹21.52/order today (mostly fixed store-night cost spread over comparatively few orders, worst in Hyderabad and Gurugram), and the free-delivery experiment's 14.85% average lift is a fading novelty effect (near-zero by week 8) that doesn't move conversion or AOV, while cutting order-level margin by about a third.

---

# 7. AI judgment (M7)

See `ai_judgment.md` for the full note. In short: AI (Claude) was used throughout for data cleaning logic, the margin build, and the statistical experiment readout, and caught the week-by-week novelty-decay pattern that the aggregate Q12 number alone would have missed. It initially mis-keyed the Q7 city-cost allocation by customer city instead of store city, caught by tracing the join back to `stores.city`.
