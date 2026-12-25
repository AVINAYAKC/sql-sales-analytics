-- How did each region's premium change from the previous month? (LAG)
WITH region_month AS (
    SELECT ad.region, d.month_start, SUM(b.premium) AS premium
    FROM fact_booking b
    JOIN fact_lead l    ON l.lead_id = b.lead_id
    JOIN dim_advisor ad ON ad.advisor_id = l.advisor_id
    JOIN dim_date d     ON d.date_key = b.date_key
    GROUP BY ad.region, d.month_start
),
with_previous AS (
    SELECT
        region,
        month_start,
        premium,
        LAG(premium) OVER (PARTITION BY region ORDER BY month_start) AS previous_premium
    FROM region_month
)
SELECT
    region,
    month_start,
    premium,
    previous_premium,
    ROUND(100.0 * (premium - previous_premium) / previous_premium, 1) AS growth_pct
FROM with_previous
ORDER BY region, month_start;
