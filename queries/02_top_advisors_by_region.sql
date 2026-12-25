-- Who are the top three advisors in each region by booked premium? (RANK)
WITH advisor_premium AS (
    SELECT
        ad.region,
        ad.advisor_name,
        COUNT(*)       AS bookings,
        SUM(b.premium) AS premium
    FROM fact_booking b
    JOIN fact_lead l    ON l.lead_id = b.lead_id
    JOIN dim_advisor ad ON ad.advisor_id = l.advisor_id
    GROUP BY ad.region, ad.advisor_name
),
ranked AS (
    SELECT
        region,
        advisor_name,
        bookings,
        premium,
        RANK() OVER (PARTITION BY region ORDER BY premium DESC) AS region_rank
    FROM advisor_premium
)
SELECT region, region_rank, advisor_name, bookings, premium
FROM ranked
WHERE region_rank <= 3
ORDER BY region, region_rank;
