# SQL for Sales Analytics

Eight SQL queries that answer the questions a sales head asks about an insurance sales funnel: where leads drop off, who is performing, and whether the business will hit its target.

All data is **synthetic** and is created by [`generate_data.py`](generate_data.py). It covers 12,000 leads, 72 advisors and 12 teams from January to June 2025.

## Questions and queries

| # | Question | SQL used |
|---|---|---|
| [01](queries/01_monthly_funnel.sql) | How many leads reach an appointment, a visit and a booking? | CTE, conditional aggregation |
| [02](queries/02_top_advisors_by_region.sql) | Who are the top three advisors in each region? | `RANK` |
| [03](queries/03_month_on_month_growth.sql) | How did each region's premium change from last month? | `LAG` |
| [04](queries/04_running_total_vs_target.sql) | Are we ahead of or behind the cumulative target? | Running `SUM() OVER` |
| [05](queries/05_booking_cohorts.sql) | What share of leads book within 7, 15 and 30 days? | Cohorts |
| [06](queries/06_team_target_achievement.sql) | Which teams hit target, and how many of their advisors? | Joins on pre-aggregated data |
| [07](queries/07_reschedule_impact.sql) | Do rescheduled visits still end well? | `ROW_NUMBER`, `COUNT() OVER` |
| [08](queries/08_premium_concentration.sql) | How much premium comes from the best advisors? | `NTILE`, running share |

## Example: cumulative target tracking

| Month | Premium | Target | Achievement to date |
|---|---:|---:|---:|
| Jan 2025 | 3,773,400 | 4,980,000 | 75.8% |
| Feb 2025 | 5,176,400 | 5,345,000 | 86.7% |
| Mar 2025 | 5,796,800 | 5,855,000 | 91.1% |
| Apr 2025 | 6,552,800 | 6,155,000 | 95.4% |
| May 2025 | 7,497,400 | 6,520,000 | 99.8% |
| Jun 2025 | 6,856,400 | 6,860,000 | 99.8% |

A slow January is almost recovered by May. Other results are in [`results/`](results):

- The top quarter of advisors brings in 36.7% of the premium.
- In the best team (West Team 2, 124.6% of target), five of six advisors are on target, so the result does not depend on one person.
- Leads that need a third appointment complete a visit 63.2% of the time, against about 80% for one or two.

## Data model

A star schema, defined in [`schema.sql`](schema.sql):

```mermaid
erDiagram
    dim_advisor ||--o{ fact_lead : owns
    dim_product ||--o{ fact_lead : "is for"
    dim_date ||--o{ fact_lead : "created on"
    fact_lead ||--o{ fact_appointment : has
    fact_lead ||--o| fact_booking : "ends in"
    dim_advisor ||--o{ fact_target : "is given"
```

## Details that keep the numbers right

- **Reschedules:** a lead can have up to three appointments. Query 01 reduces the data to one row per lead before counting.
- **Recent months:** June leads have not had 30 days to book yet. Query 05 leaves those cells empty instead of showing a false drop.
- **Targets:** actuals and targets are summed separately and then joined, so target rows are never multiplied.

## Run it

Python 3.10 or later. The queries themselves need nothing else, and pandas is used only by the tests.

```bash
python generate_data.py              # creates data/*.csv
python run_queries.py                # runs all queries, saves results/*.csv
python run_queries.py 05             # runs one query
pip install pandas
python -m unittest discover -s tests # checks the SQL against pandas
```

The queries run on SQLite, which comes with Python. They use standard SQL and join dates through `dim_date`, with no SQLite-only functions, to keep them portable to SQL Server.
