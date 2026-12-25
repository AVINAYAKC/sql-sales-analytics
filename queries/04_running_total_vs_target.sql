-- Is the business ahead of or behind its cumulative target?
-- Both sides are summed to month level before the join, which avoids multiplying the target rows.
WITH actual AS (
    SELECT d.month_start, SUM(b.premium) AS premium
    FROM fact_booking b
    JOIN dim_date d ON d.date_key = b.date_key
    GROUP BY d.month_start
),
target AS (
    SELECT month_start, SUM(target_premium) AS target_premium
    FROM fact_target
    GROUP BY month_start
),
running AS (
    SELECT
        t.month_start,
        COALESCE(a.premium, 0) AS premium,
        t.target_premium,
        SUM(COALESCE(a.premium, 0)) OVER (ORDER BY t.month_start ROWS UNBOUNDED PRECEDING) AS premium_to_date,
        SUM(t.target_premium)       OVER (ORDER BY t.month_start ROWS UNBOUNDED PRECEDING) AS target_to_date
    FROM target t
    LEFT JOIN actual a ON a.month_start = t.month_start
)
SELECT
    month_start,
    premium,
    target_premium,
    premium_to_date,
    target_to_date,
    ROUND(100.0 * premium_to_date / target_to_date, 1) AS achievement_to_date_pct
FROM running
ORDER BY month_start;
