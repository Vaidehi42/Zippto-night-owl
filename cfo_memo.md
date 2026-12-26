# CFO Memo: Night Delivery (00:00–04:00 IST)

**To:** CFO, Head of Growth **From:** Data Analytics **Re:** Should we keep / scale night delivery and the night free-delivery offer?

## Decision

**Keep night delivery running, but do not scale the free-delivery incentive as it stands.** Night delivery is currently margin-negative (−₹21.52/order vs +₹97.17/order in the day), and the free-delivery experiment's apparent 14.85% lift in night orders is a short-lived novelty effect, not a habit — it has already decayed to ~zero by week 8. Scaling the discount now would lock in a cash-burning segment without the retention payoff Growth is expecting.

## Three pieces of evidence

1. **Night orders lose money today, mainly because of shared store overhead.** After rider, packaging and discount costs, the average night order nets −₹21.52, driven largely by the ₹2,300/store/night fixed cost that night-enabled stores incur even on quiet nights. Hyderabad and Gurugram are the worst (−₹52 and −₹51/order); Bengaluru is close to break-even (−₹1.77). This is a volume and footprint problem, not a fundamentally broken unit — night AOV (₹475) isn't far off day AOV (₹575), and night orders are actually delivered *more* reliably (80.3% on-time vs 66.6% in the day).

2. **The free-delivery lift doesn't hold up.** Randomisation checked out (city mix and signup dates are balanced across arms, p=0.49). But the experiment shows: (a) conversion — the % of users who ever place a night order — is statistically indistinguishable between arms (21.5% vs 21.2%, p=0.38); (b) AOV is indistinguishable (₹475.5 vs ₹474.5, p=0.71); (c) the per-user order-frequency lift is front-loaded (~37% higher than control in week 1) and converges to ~0% by week 8. The 14.85% average lift reported for Q12 is real but is an artefact of early-weeks novelty, already fading inside the 8-week experiment window.

3. **The discount makes a bad unit worse.** Removing the ~₹25 night delivery fee for the free-delivery arm drops order-level margin (before shared store cost) from ₹61.99 to ₹37.26 — roughly a third lower — for no durable gain in frequency or AOV. Subsidising an already loss-making segment with no retention payoff is the exact pattern that burns cash without building a habit.

## Risks

- **Reading too much into 8 weeks.** The novelty-decay pattern is clear but short; a longer experiment window would confirm whether the lift fully disappears or stabilises at a smaller positive number.
- **Footprint vs demand mismatch.** The store-night fixed cost is a design choice (which stores run nights, not how busy they are). Consolidating night delivery into fewer, higher-volume stores per city — especially in Hyderabad/Gurugram — could flip night margin positive without touching the customer offer at all; we haven't tested this directly.
- **Habit may need a different lever.** Free delivery isn't moving conversion or AOV. A narrower test (e.g. targeted at lapsed night users, or a loyalty/streak mechanic instead of a blanket fee waiver) might build retention more cheaply — worth testing before concluding night habit-building isn't possible.
