-- Of the leads created in each month, what share booked within 7, 15 and 30 days?
-- A window stays NULL until every lead in the cohort has had that many days,
-- otherwise the most recent months would look worse than they are.
WITH lead_days AS (
    SELECT
        l.lead_id,
        c.month_start,
        c.day_number AS created_day,
        MIN(bd.day_number) - c.day_number AS days_to_book
    FROM fact_lead l
    JOIN dim_date c          ON c.date_key = l.created_date_key
    LEFT JOIN fact_booking b ON b.lead_id = l.lead_id
    LEFT JOIN dim_date bd    ON bd.date_key = b.date_key
    GROUP BY l.lead_id, c.month_start, c.day_number
),
last_day AS (
    SELECT MAX(day_number) AS day_number FROM dim_date
),
cohort AS (
    SELECT
        month_start,
        COUNT(*)         AS leads,
        MAX(created_day) AS last_created_day,
        SUM(CASE WHEN days_to_book <= 7  THEN 1 ELSE 0 END) AS booked_7,
        SUM(CASE WHEN days_to_book <= 15 THEN 1 ELSE 0 END) AS booked_15,
        SUM(CASE WHEN days_to_book <= 30 THEN 1 ELSE 0 END) AS booked_30
    FROM lead_days
    GROUP BY month_start
)
SELECT
    c.month_start,
    c.leads,
    CASE WHEN c.last_created_day + 7  <= e.day_number THEN ROUND(100.0 * c.booked_7  / c.leads, 1) END AS booked_7d_pct,
    CASE WHEN c.last_created_day + 15 <= e.day_number THEN ROUND(100.0 * c.booked_15 / c.leads, 1) END AS booked_15d_pct,
    CASE WHEN c.last_created_day + 30 <= e.day_number THEN ROUND(100.0 * c.booked_30 / c.leads, 1) END AS booked_30d_pct
FROM cohort c
CROSS JOIN last_day e
ORDER BY c.month_start;
