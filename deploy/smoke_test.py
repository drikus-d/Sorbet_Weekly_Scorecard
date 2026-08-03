"""
smoke_test.py - prove every scorecard SQL renders BEFORE telling the client.

Catches the exact two things that keep breaking us:
  1. a {placeholder} in a .sql that the caller never passes   -> the KeyError class
  2. a query that formats fine but errors at run time         -> the divide-by-zero class

It walks deployed/<app>/sql/*.sql, auto-detects every {placeholder}, and for
WTD / MTD / YTD windows: (a) checks we have a value for every placeholder, then
(b) actually runs the query. Any miss is printed as FAIL. Green = safe to ship.

Run:  python deploy/smoke_test.py
Connection: uses config.py (same as the apps) if present, else SNOWFLAKE_* env vars.
"""

import os
import re
import sys
import glob
from datetime import date, timedelta

# ---- the ONE param builder. App callers should mirror this exactly. ----
def build_params(window: str, today: date | None = None) -> dict:
    today = today or date.today()
    if window == "WTD":                      # last complete Mon-Sun
        last_sun = today - timedelta(days=today.weekday() + 1)
        start, end = last_sun - timedelta(days=6), last_sun
    elif window == "MTD":
        start, end = today.replace(day=1), today
    elif window == "YTD":                     # calendar year; swap for fiscal if needed
        start, end = today.replace(month=1, day=1), today
    else:
        raise ValueError(window)

    def ly(d): return d.replace(year=d.year - 1)
    p = {
        "start_date":        start.isoformat(),
        "end_date":          end.isoformat(),
        "start_date_py":     ly(start).isoformat(),
        "end_date_py":       ly(end).isoformat(),
        "ly_wtd_start_date": ly(start).isoformat(),
        "ly_end_date":       ly(end).isoformat(),
        "like_for_like":     0,
    }
    return p

PLACEHOLDER = re.compile(r"\{(\w+)\}")

def get_connection():
    try:
        import config  # repo convention (gitignored)
        import snowflake.connector as sc
        return sc.connect(
            account=config.SNOWFLAKE_ACCOUNT, user=config.SNOWFLAKE_USER,
            password=getattr(config, "SNOWFLAKE_PASSWORD", None),
            role=getattr(config, "SNOWFLAKE_ROLE", None),
            warehouse=getattr(config, "SNOWFLAKE_WAREHOUSE", None),
            database=getattr(config, "SNOWFLAKE_DATABASE", None),
        )
    except Exception:
        import snowflake.connector as sc
        return sc.connect(
            account=os.environ["SNOWFLAKE_ACCOUNT"], user=os.environ["SNOWFLAKE_USER"],
            password=os.environ.get("SNOWFLAKE_PASSWORD"),
            role=os.environ.get("SNOWFLAKE_ROLE"),
            warehouse=os.environ.get("SNOWFLAKE_WAREHOUSE"),
            database=os.environ.get("SNOWFLAKE_DATABASE"),
        )

def main():
    root = os.path.join(os.path.dirname(__file__), "..", "deployed")
    sql_files = sorted(glob.glob(os.path.join(root, "*", "sql", "*.sql")))
    if not sql_files:
        print("No SQL files found under deployed/*/sql/ - run from the repo root.")
        sys.exit(2)

    conn = get_connection()
    cur = conn.cursor()
    results = []  # (app, sql, window, status, detail)

    for path in sql_files:
        app = os.path.basename(os.path.dirname(os.path.dirname(path)))
        name = os.path.basename(path)
        sql = open(path, "r", encoding="utf-8").read()
        needed = set(PLACEHOLDER.findall(sql))

        for window in ("WTD", "MTD", "YTD"):
            params = build_params(window)
            missing = needed - params.keys()
            if missing:                                   # the KeyError class, caught early
                results.append((app, name, window, "FAIL", f"unmapped placeholder(s): {sorted(missing)}"))
                continue
            try:
                cur.execute(sql.format(**params))
                cur.fetchone()
                results.append((app, name, window, "PASS", ""))
            except Exception as e:                        # the run-time class (divide-by-zero etc.)
                results.append((app, name, window, "FAIL", str(e).splitlines()[0][:120]))

    cur.close(); conn.close()

    fails = [r for r in results if r[3] == "FAIL"]
    w = max(len(r[1]) for r in results)
    print(f"\n{'APP':<38} {'SQL':<{w}} {'WIN':<4} STATUS  DETAIL")
    print("-" * (60 + w))
    for app, name, window, status, detail in results:
        print(f"{app:<38} {name:<{w}} {window:<4} {status:<6}  {detail}")
    print(f"\n{len(results) - len(fails)} passed, {len(fails)} failed.")
    sys.exit(1 if fails else 0)

if __name__ == "__main__":
    main()
