-- Which teams are hitting target, and is it the whole team or a few people?
WITH advisor_actual AS (
    SELECT l.advisor_id, SUM(b.premium) AS premium
    FROM fact_booking b
    JOIN fact_lead l ON l.lead_id = b.lead_id
    GROUP BY l.advisor_id
),
advisor_target AS (
    SELECT advisor_id, SUM(target_premium) AS target_premium
    FROM fact_target
    GROUP BY advisor_id
)
SELECT
    ad.region,
    ad.team_name,
    COUNT(*) AS advisors,
    SUM(CASE WHEN COALESCE(a.premium, 0) >= t.target_premium THEN 1 ELSE 0 END) AS advisors_on_target,
    SUM(COALESCE(a.premium, 0)) AS premium,
    SUM(t.target_premium)       AS target_premium,
    ROUND(100.0 * SUM(COALESCE(a.premium, 0)) / SUM(t.target_premium), 1) AS achievement_pct
FROM dim_advisor ad
JOIN advisor_target t      ON t.advisor_id = ad.advisor_id
LEFT JOIN advisor_actual a ON a.advisor_id = ad.advisor_id
GROUP BY ad.region, ad.team_name
ORDER BY achievement_pct DESC, ad.team_name;
