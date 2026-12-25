"""Create a small, fully synthetic insurance-sales dataset as CSV files.

The seed is fixed, so everyone gets exactly the same numbers.
"""
import csv
import random
from datetime import date, timedelta
from pathlib import Path

SEED = 42
START, END = date(2025, 1, 1), date(2025, 6, 30)
N_LEADS = 12_000
DATA_DIR = Path(__file__).parent / "data"

REGIONS = {"North": 4, "South": 3, "East": 2, "West": 3}  # region -> number of teams
ADVISORS_PER_TEAM = 6
PRODUCTS = [
    (1, "Individual Health", "Health", 14_000),
    (2, "Family Floater", "Health", 24_000),
    (3, "Senior Citizen", "Health", 38_000),
    (4, "Top-up Cover", "Add-on", 6_500),
]
SOURCES = ["Website", "Referral", "Campaign", "Walk-in"]


def key(d: date) -> int:
    return d.year * 10_000 + d.month * 100 + d.day


def write(name: str, header: list, rows: list) -> None:
    DATA_DIR.mkdir(exist_ok=True)
    with open(DATA_DIR / f"{name}.csv", "w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        writer.writerow(header)
        writer.writerows(rows)
    print(f"{name}: {len(rows):,} rows")


def main() -> None:
    rng = random.Random(SEED)
    n_days = (END - START).days + 1
    days = [START + timedelta(days=i) for i in range(n_days)]

    dates = [
        (key(d), d.isoformat(), i + 1, d.replace(day=1).isoformat(), d.strftime("%A"), int(d.weekday() >= 5))
        for i, d in enumerate(days)
    ]

    advisors, skill = [], {}
    for region, n_teams in REGIONS.items():
        for team in range(1, n_teams + 1):
            for _ in range(ADVISORS_PER_TEAM):
                advisor_id = len(advisors) + 1
                advisors.append((advisor_id, f"Advisor {advisor_id:02d}", f"{region} Team {team}", region))
                skill[advisor_id] = rng.uniform(0.6, 1.5)

    # Weekends bring fewer leads, and volume grows slowly over the period.
    weights = [(0.6 if d.weekday() >= 5 else 1.0) * (1 + 0.3 * i / n_days) for i, d in enumerate(days)]
    created = sorted(rng.choices(days, weights=weights, k=N_LEADS))

    leads, appointments, bookings = [], [], []
    for lead_id, lead_day in enumerate(created, start=1):
        advisor_id = rng.randrange(1, len(advisors) + 1)
        product = rng.choices(PRODUCTS, weights=[4, 4, 1, 2])[0]
        source = rng.choices(SOURCES, weights=[5, 2, 3, 1])[0]
        leads.append((lead_id, key(lead_day), advisor_id, product[0], source))

        if rng.random() > (0.75 if source == "Referral" else 0.55):
            continue

        # Up to three attempts: a rescheduled visit creates a new appointment row.
        visit_day = lead_day
        for attempt in range(1, 4):
            visit_day += timedelta(days=rng.randint(0, 5))
            if visit_day > END:
                break
            status = rng.choices(["Completed", "Rescheduled", "Cancelled"], weights=[62, 24, 14])[0]
            if attempt == 3 and status == "Rescheduled":
                status = "Cancelled"
            appointments.append((len(appointments) + 1, lead_id, key(visit_day), status))
            if status == "Completed" and rng.random() < 0.32 * skill[advisor_id]:
                booking_day = visit_day + timedelta(days=int(rng.expovariate(1 / 6)))
                if booking_day <= END:
                    premium = int(product[3] * rng.uniform(0.7, 1.5) // 100 * 100)
                    bookings.append((len(bookings) + 1, lead_id, key(booking_day), premium))
            if status != "Rescheduled":
                break

    months = sorted({d.replace(day=1).isoformat() for d in days})
    targets = [
        (a[0], month, 70_000 + 5_000 * i + rng.randrange(-4, 5) * 5_000)
        for a in advisors
        for i, month in enumerate(months)
    ]

    write("dim_date", ["date_key", "full_date", "day_number", "month_start", "weekday_name", "is_weekend"], dates)
    write("dim_advisor", ["advisor_id", "advisor_name", "team_name", "region"], advisors)
    write("dim_product", ["product_id", "product_name", "category"], [p[:3] for p in PRODUCTS])
    write("fact_lead", ["lead_id", "created_date_key", "advisor_id", "product_id", "source"], leads)
    write("fact_appointment", ["appointment_id", "lead_id", "date_key", "status"], appointments)
    write("fact_booking", ["booking_id", "lead_id", "date_key", "premium"], bookings)
    write("fact_target", ["advisor_id", "month_start", "target_premium"], targets)


if __name__ == "__main__":
    main()
