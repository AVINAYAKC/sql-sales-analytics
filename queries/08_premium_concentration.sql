-- How much of the premium comes from the best advisors? (NTILE and a running share)
WITH advisor_premium AS (
    SELECT ad.advisor_id, COALESCE(SUM(b.premium), 0) AS premium
    FROM dim_advisor ad
    LEFT JOIN fact_lead l    ON l.advisor_id = ad.advisor_id
    LEFT JOIN fact_booking b ON b.lead_id = l.lead_id
    GROUP BY ad.advisor_id
),
quartiles AS (
    SELECT premium, NTILE(4) OVER (ORDER BY premium DESC, advisor_id) AS quartile
    FROM advisor_premium
),
totals AS (
    SELECT quartile, COUNT(*) AS advisors, SUM(premium) AS premium
    FROM quartiles
    GROUP BY quartile
)
SELECT
    quartile,
    advisors,
    premium,
    ROUND(100.0 * premium / SUM(premium) OVER (), 1) AS share_pct,
    ROUND(100.0 * SUM(premium) OVER (ORDER BY quartile ROWS UNBOUNDED PRECEDING) / SUM(premium) OVER (), 1) AS cumulative_share_pct
FROM totals
ORDER BY quartile;
