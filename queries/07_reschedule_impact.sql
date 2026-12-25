-- Do rescheduled visits still end well?
-- ROW_NUMBER picks the latest appointment per lead, COUNT OVER gives the number of attempts.
WITH ordered AS (
    SELECT
        lead_id,
        status,
        ROW_NUMBER() OVER (PARTITION BY lead_id ORDER BY date_key DESC, appointment_id DESC) AS recency,
        COUNT(*)     OVER (PARTITION BY lead_id) AS attempts
    FROM fact_appointment
)
SELECT
    o.attempts,
    COUNT(*) AS leads,
    SUM(CASE WHEN o.status = 'Completed' THEN 1 ELSE 0 END) AS completed,
    ROUND(100.0 * SUM(CASE WHEN o.status = 'Completed' THEN 1 ELSE 0 END) / COUNT(*), 1) AS completed_pct,
    ROUND(100.0 * COUNT(b.booking_id) / COUNT(*), 1) AS booked_pct
FROM ordered o
LEFT JOIN fact_booking b ON b.lead_id = o.lead_id  -- at most one booking per lead
WHERE o.recency = 1
GROUP BY o.attempts
ORDER BY o.attempts;
