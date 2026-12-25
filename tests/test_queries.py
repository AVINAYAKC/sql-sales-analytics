"""Check the SQL results against the same numbers worked out separately in pandas."""
import sys
import unittest
from pathlib import Path

import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
import run_queries  # noqa: E402


class QueryTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.con = run_queries.load_database()
        t = {name: pd.read_csv(ROOT / "data" / f"{name}.csv") for name in run_queries.TABLES}
        cls.t = t
        day = t["dim_date"].set_index("date_key")
        leads = t["fact_lead"].merge(t["dim_advisor"], on="advisor_id")
        leads["month_start"] = leads.created_date_key.map(day.month_start)
        leads["created_day"] = leads.created_date_key.map(day.day_number)
        cls.leads = leads
        bookings = t["fact_booking"].merge(leads.drop(columns="month_start"), on="lead_id")
        bookings["month_start"] = bookings.date_key.map(day.month_start)
        bookings["days"] = bookings.date_key.map(day.day_number) - bookings.created_day
        cls.bookings = bookings

    @classmethod
    def tearDownClass(cls):
        cls.con.close()

    def query(self, prefix):
        path = next((ROOT / "queries").glob(f"{prefix}*.sql"))
        header, rows = run_queries.run(self.con, path)
        return pd.DataFrame(rows, columns=header)

    def test_01_funnel(self):
        q = self.query("01").set_index("month_start")
        appts = self.t["fact_appointment"]
        by_month = self.leads.groupby("month_start").lead_id
        done = set(appts[appts.status == "Completed"].lead_id)
        for column, ids in {
            "with_appointment": set(appts.lead_id),
            "visited": done,
            "booked": set(self.bookings.lead_id),
        }.items():
            self.assertEqual(q[column].to_dict(), by_month.agg(lambda s: s.isin(ids).sum()).to_dict())
        self.assertEqual(q.leads.sum(), len(self.leads))

    def test_02_top_three_per_region(self):
        q = self.query("02")
        totals = self.bookings.groupby(["region", "advisor_name"]).premium.sum()
        for region, rows in q.groupby("region"):
            self.assertEqual(rows.premium.tolist(), totals[region].nlargest(3).tolist())

    def test_03_growth(self):
        q = self.query("03").set_index(["region", "month_start"])
        totals = self.bookings.groupby(["region", "month_start"]).premium.sum()
        self.assertEqual(q.premium.to_dict(), totals.to_dict())
        expected = totals.groupby("region").pct_change().mul(100)
        self.assertLess((q.growth_pct.astype(float) - expected).abs().max(), 0.051)
        self.assertEqual(q.growth_pct.isna().sum(), 4)  # first month of each region

    def test_04_running_total(self):
        last = self.query("04").iloc[-1]
        self.assertEqual(last.premium_to_date, self.t["fact_booking"].premium.sum())
        self.assertEqual(last.target_to_date, self.t["fact_target"].target_premium.sum())

    def test_05_cohorts(self):
        q = self.query("05").set_index("month_start")
        leads = self.leads.groupby("month_start").size()
        created = self.leads.set_index("lead_id").month_start
        for window in (7, 15, 30):
            ids = self.bookings[self.bookings.days <= window].lead_id
            expected = ids.map(created).value_counts() / leads * 100
            shown = q[f"booked_{window}d_pct"].astype(float).dropna()
            self.assertLess((shown - expected[shown.index]).abs().max(), 0.051)
        # The data ends on 30 June, so no window is complete for the June cohort.
        self.assertTrue(q.loc["2025-06-01", ["booked_7d_pct", "booked_15d_pct", "booked_30d_pct"]].isna().all())

    def test_06_team_totals(self):
        q = self.query("06")
        self.assertEqual(q.premium.sum(), self.t["fact_booking"].premium.sum())
        self.assertEqual(q.target_premium.sum(), self.t["fact_target"].target_premium.sum())
        self.assertEqual(q.advisors.sum(), len(self.t["dim_advisor"]))

    def test_07_one_row_per_lead(self):
        q = self.query("07").set_index("attempts")
        attempts = self.t["fact_appointment"].groupby("lead_id").size().value_counts()
        self.assertEqual(q.leads.to_dict(), attempts.to_dict())

    def test_08_concentration(self):
        q = self.query("08")
        self.assertEqual(q.premium.sum(), self.t["fact_booking"].premium.sum())
        self.assertEqual(q.cumulative_share_pct.iloc[-1], 100.0)
        self.assertTrue(q.premium.is_monotonic_decreasing)


if __name__ == "__main__":
    unittest.main()
