# AI judgment (M7)

This project was built with Claude as a hands-on collaborator (data cleaning, margin logic, stats, writing). Here's where it genuinely helped, how I checked it, and where it got something wrong that I had to correct.

## Where AI helped

- **Spotting the UTC/IST link to `source_system`.** Rather than guessing at a timestamp fix, it cross-tabulated `source_system` against whether `created_at` ended in `Z` and found a clean 1:1 correlation (`app` → naive IST, `legacy_pos` → UTC with `Z`), then verified the fix by picking a few duplicate order pairs and confirming the two timestamps matched to the second once converted to the same timezone. That's a stronger check than just assuming the suffix meant what it looked like.
- **Writing the margin build-up correctly on the first pass**, including the subtle "store-nights with no orders" instruction — it recognised this meant pooling the fixed night-store cost across *all* night-enabled store-nights (even zero-order ones) and only then dividing by the number of night *orders*, rather than trying to allocate a cost of ₹0 to non-existent orders at the store level.
- **Catching the novelty effect** by breaking the experiment lift down by week since launch, rather than reporting only the aggregate 14.85% figure — this materially changed the recommendation (don't scale the discount) versus what the headline number alone would have suggested (ship it).

## How I checked it

- Re-ran the duplicate-detection and timestamp-conversion logic manually on a handful of rows by hand (adding 5:30 to a UTC row and comparing it against its IST duplicate) before trusting the dedup step.
- Cross-checked the SQL version of each of the 12 questions against the pandas version's logic (same filters, same grouping) to make sure the notebook numbers weren't an artefact of a pandas-specific quirk.
- Independently sanity-checked Q8 (85.72% night repeat rate) against the raw distribution of night-orders-per-customer, since the number looked high at first glance — confirmed it's consistent with a median of 3 night orders per adopter over an 8-week window, not a bug.

## One place it was wrong

The first draft of the Q7 city-margin table allocated store-night cost by **customer_id's home city** instead of the **store's city**, which quietly inflated Hyderabad's apparent loss (Hyderabad has disproportionately more Gurugram/Mumbai customers ordering cross-city than the reverse, due to how the synthetic data assigns `customer_id` loosely to `city`). It was caught by checking that the store-night cost table's city column came from `stores.city`, not from joining through `customer_id` — a reminder to trace every join key back to what it's actually keyed on, especially for a cost that's genuinely a *store*-level cost, not a customer-level one.
