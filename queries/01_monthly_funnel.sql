-- How many of each month's leads reach an appointment, a completed visit and a booking?
-- The CTE first reduces the data to one row per lead, so reschedules are not counted twice.
WITH lead_stage AS (
    SELECT
        l.lead_id,
        d.month_start,
        MAX(CASE WHEN a.appointment_id IS NOT NULL THEN 1 ELSE 0 END) AS has_appointment,
        MAX(CASE WHEN a.status = 'Completed' THEN 1 ELSE 0 END)       AS has_visit,
        MAX(CASE WHEN b.booking_id IS NOT NULL THEN 1 ELSE 0 END)     AS has_booking
    FROM fact_lead l
    JOIN dim_date d              ON d.date_key = l.created_date_key
    LEFT JOIN fact_appointment a ON a.lead_id = l.lead_id
    LEFT JOIN fact_booking b     ON b.lead_id = l.lead_id
    GROUP BY l.lead_id, d.month_start
)
SELECT
    month_start,
    COUNT(*)             AS leads,
    SUM(has_appointment) AS with_appointment,
    SUM(has_visit)       AS visited,
    SUM(has_booking)     AS booked,
    ROUND(100.0 * SUM(has_appointment) / COUNT(*), 1)              AS lead_to_appointment_pct,
    ROUND(100.0 * SUM(has_booking) / NULLIF(SUM(has_visit), 0), 1) AS visit_to_booking_pct,
    ROUND(100.0 * SUM(has_booking) / COUNT(*), 1)                  AS lead_to_booking_pct
FROM lead_stage
GROUP BY month_start
ORDER BY month_start;
