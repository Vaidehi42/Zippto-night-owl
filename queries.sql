-- Zippto Night Owl: SQL equivalents of the 12 questions.
-- Assumes the cleaning in zippto_night_owl_analysis.ipynb has already produced a table
-- `orders_clean` with columns:
--   order_id, customer_id, store_id, rider_id, city (canonical), created_at_ist (timestamptz, IST),
--   status, gmv, discount, delivery_fee, promo_code, promised_minutes, delivered_minutes
-- plus dimension tables stores(store_id, city, night_enabled), customers(customer_id, city, signup_date),
-- experiment_assignment(customer_id, experiment_group, assigned_at),
-- cost_rider_by_hour(hour, rider_cost_per_order).
-- Constants: gross_margin_on_goods = 0.22, packaging_cost_per_order = 7.0,
--            night_store_cost_per_store_per_night_inr = 2300.0
-- Night = hour(created_at_ist) BETWEEN 0 AND 3. Since launch = created_at_ist >= '2026-09-28'.

-- Q1: delivered orders after cleaning, all 16 weeks
SELECT COUNT(*) AS delivered_orders
FROM orders_clean
WHERE status = 'DELIVERED';

-- Q2: net GMV by city since launch, ranked
SELECT city,
       SUM(gmv) AS net_gmv
FROM orders_clean
WHERE status IN ('DELIVERED','REFUNDED')
  AND created_at_ist >= '2026-09-28'
GROUP BY city
ORDER BY net_gmv DESC;

-- Q3: share of orders since launch that are night orders
SELECT 100.0 * AVG(CASE WHEN EXTRACT(HOUR FROM created_at_ist) BETWEEN 0 AND 3 THEN 1 ELSE 0 END)
       AS night_share_pct
FROM orders_clean
WHERE status = 'DELIVERED' AND created_at_ist >= '2026-09-28';

-- Q4: AOV, night vs day, since launch
SELECT CASE WHEN EXTRACT(HOUR FROM created_at_ist) BETWEEN 0 AND 3 THEN 'night' ELSE 'day' END AS band,
       AVG(gmv) AS aov
FROM orders_clean
WHERE status = 'DELIVERED' AND created_at_ist >= '2026-09-28'
GROUP BY 1;

-- Q5: on-time %, night vs day, since launch
SELECT CASE WHEN EXTRACT(HOUR FROM created_at_ist) BETWEEN 0 AND 3 THEN 'night' ELSE 'day' END AS band,
       100.0 * AVG(CASE WHEN delivered_minutes <= promised_minutes THEN 1 ELSE 0 END) AS on_time_pct
FROM orders_clean
WHERE status = 'DELIVERED' AND created_at_ist >= '2026-09-28'
GROUP BY 1;

-- Q6: contribution margin per order, night vs day, since launch
-- (store-nights with zero orders are added back in the numerator for the night side only)
WITH order_margin AS (
    SELECT o.order_id, o.city,
           EXTRACT(HOUR FROM o.created_at_ist) BETWEEN 0 AND 3 AS is_night,
           0.22*(o.gmv - o.discount) + o.delivery_fee
             - c.rider_cost_per_order - 7.0 AS margin
    FROM orders_clean o
    JOIN cost_rider_by_hour c ON c.hour = EXTRACT(HOUR FROM o.created_at_ist)
    WHERE o.status = 'DELIVERED' AND o.created_at_ist >= '2026-09-28'
),
store_nights AS (
    -- one row per night-enabled store x calendar night since launch
    SELECT s.store_id, s.city, d::date AS night_date
    FROM stores s
    CROSS JOIN generate_series('2026-09-28'::date, CURRENT_DATE, interval '1 day') AS d
    WHERE s.night_enabled
),
night_store_cost AS (
    SELECT COUNT(*) * 2300.0 AS total_cost FROM store_nights
)
SELECT
  (SELECT SUM(margin) FROM order_margin WHERE is_night) ,
  (SELECT SUM(margin) FROM order_margin WHERE is_night) - (SELECT total_cost FROM night_store_cost)
      AS night_margin_pool,
  (SELECT COUNT(*) FROM order_margin WHERE is_night) AS n_night_orders,
  ((SELECT SUM(margin) FROM order_margin WHERE is_night) - (SELECT total_cost FROM night_store_cost))
      / (SELECT COUNT(*) FROM order_margin WHERE is_night) AS night_margin_per_order,
  (SELECT SUM(margin) / COUNT(*) FROM order_margin WHERE NOT is_night) AS day_margin_per_order;

-- Q7: city with the most negative contribution margin per night order
WITH order_margin AS (
    SELECT o.city,
           0.22*(o.gmv - o.discount) + o.delivery_fee - c.rider_cost_per_order - 7.0 AS margin
    FROM orders_clean o
    JOIN cost_rider_by_hour c ON c.hour = EXTRACT(HOUR FROM o.created_at_ist)
    WHERE o.status = 'DELIVERED' AND o.created_at_ist >= '2026-09-28'
      AND EXTRACT(HOUR FROM o.created_at_ist) BETWEEN 0 AND 3
),
store_nights AS (
    SELECT s.city, COUNT(*) * 2300.0 AS store_cost
    FROM stores s
    CROSS JOIN generate_series('2026-09-28'::date, CURRENT_DATE, interval '1 day') AS d
    WHERE s.night_enabled
    GROUP BY s.city
)
SELECT om.city,
       (SUM(om.margin) - MAX(sn.store_cost)) / COUNT(*) AS night_margin_per_order
FROM order_margin om
JOIN store_nights sn ON sn.city = om.city
GROUP BY om.city
ORDER BY night_margin_per_order ASC;

-- Q8: night repeat rate
WITH night_customer_counts AS (
    SELECT customer_id, COUNT(*) AS n
    FROM orders_clean
    WHERE status = 'DELIVERED' AND created_at_ist >= '2026-09-28'
      AND EXTRACT(HOUR FROM created_at_ist) BETWEEN 0 AND 3
    GROUP BY customer_id
)
SELECT 100.0 * AVG(CASE WHEN n >= 2 THEN 1 ELSE 0 END) AS night_repeat_rate_pct
FROM night_customer_counts;

-- Q9: refund rate, night vs day, since launch
WITH gmv_band AS (
    SELECT CASE WHEN EXTRACT(HOUR FROM created_at_ist) BETWEEN 0 AND 3 THEN 'night' ELSE 'day' END AS band,
           SUM(CASE WHEN status='DELIVERED' THEN gmv ELSE 0 END) AS gross_gmv,
           SUM(CASE WHEN status='REFUNDED' THEN -gmv ELSE 0 END) AS refunded_gmv
    FROM orders_clean
    WHERE status IN ('DELIVERED','REFUNDED') AND created_at_ist >= '2026-09-28'
    GROUP BY 1
)
SELECT band, 100.0 * refunded_gmv / gross_gmv AS refund_rate_pct FROM gmv_band;

-- Q10: duplicate order rows removed -- computed in the cleaning step (see notebook); as a check,
-- count rows sharing an order_id in the raw table before dedup:
SELECT COUNT(*) - COUNT(DISTINCT order_id) AS duplicate_rows
FROM orders_raw
WHERE is_test = FALSE;

-- Q11: raw rows with UTC timestamps
SELECT COUNT(*) AS utc_rows
FROM orders_raw
WHERE created_at LIKE '%Z';

-- Q12: experiment readout
WITH night_orders_per_user AS (
    SELECT ea.customer_id, ea.experiment_group,
           COUNT(o.order_id) AS night_orders
    FROM experiment_assignment ea
    LEFT JOIN orders_clean o
           ON o.customer_id = ea.customer_id
          AND o.status = 'DELIVERED'
          AND o.created_at_ist >= '2026-09-28'
          AND EXTRACT(HOUR FROM o.created_at_ist) BETWEEN 0 AND 3
    GROUP BY ea.customer_id, ea.experiment_group
)
SELECT experiment_group, AVG(night_orders) AS mean_night_orders_per_user, COUNT(*) AS n
FROM night_orders_per_user
GROUP BY experiment_group;
