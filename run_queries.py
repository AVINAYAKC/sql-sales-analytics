"""Load the CSV files into an in-memory SQLite database and run every query.

    python run_queries.py          run all queries, print them and save results/*.csv
    python run_queries.py 05       run only the query whose file name starts with 05
"""
import csv
import sqlite3
import sys
from pathlib import Path

ROOT = Path(__file__).parent
TABLES = ["dim_date", "dim_advisor", "dim_product", "fact_lead", "fact_appointment", "fact_booking", "fact_target"]


def load_database() -> sqlite3.Connection:
    con = sqlite3.connect(":memory:")
    con.execute("PRAGMA foreign_keys = ON")
    con.executescript((ROOT / "schema.sql").read_text(encoding="utf-8"))
    for table in TABLES:
        with open(ROOT / "data" / f"{table}.csv", newline="", encoding="utf-8") as f:
            reader = csv.reader(f)
            marks = ",".join("?" * len(next(reader)))
            con.executemany(f"INSERT INTO {table} VALUES ({marks})", reader)
    con.commit()
    return con


def run(con: sqlite3.Connection, path: Path) -> tuple[list, list]:
    cursor = con.execute(path.read_text(encoding="utf-8"))
    return [c[0] for c in cursor.description], cursor.fetchall()


def main() -> None:
    prefix = sys.argv[1] if len(sys.argv) > 1 else ""
    paths = sorted((ROOT / "queries").glob(f"{prefix}*.sql"))
    if not paths:
        sys.exit(f"No query starts with '{prefix}'")
    con = load_database()
    (ROOT / "results").mkdir(exist_ok=True)
    for path in paths:
        header, rows = run(con, path)
        with open(ROOT / "results" / f"{path.stem}.csv", "w", newline="", encoding="utf-8") as f:
            csv.writer(f).writerows([header, *rows])
        print(f"\n== {path.stem}")
        text = [[("" if v is None else f"{v:,}" if isinstance(v, int) else str(v)) for v in r] for r in rows]
        widths = [max(len(x) for x in col) for col in zip(header, *text)]
        for line in [header, *text]:
            print("  ".join(v.rjust(w) for v, w in zip(line, widths)))


if __name__ == "__main__":
    main()
