# Deploying the scorecard apps - the long-term fix

## Why this exists

We have hit the same failure three times (R273k budget, the standardisation rollout, the 3 Aug WTD OPS KPI break): **what is live drifted from what was tested.**

The cause is not carelessness. It is the deploy method. Today an app goes live by hand-copying loose files onto a Snowflake stage from someone's laptop. Nothing ties the live app to a commit. So three copies exist and drift apart:

- the **repo** (often behind - changes never committed),
- a **developer's laptop** (the real latest, but only on that machine),
- the **live stage** (a snapshot of whoever pushed last, and it can be half-updated - new SQL against old Python, which is exactly the `KeyError` we just had).

This folder removes the drift by making **the live app run straight from a git commit.** Deploy stops being a copy and becomes "point at a known commit."

---

## The one rule

**Never hand-copy files onto a stage again. The live app reads from the git repo. To ship, you commit and fetch. That's it.**

---

## One-time setup (do once, ~15 min)

1. Create a GitHub Personal Access Token (read-only on this repo is enough).
2. Open `setup_git_integration.sql`, paste the token where marked, run it once. This creates a Snowflake GIT REPOSITORY object that points at `github.com/drikus-d/Sorbet_Weekly_Scorecard`.
3. Repoint each app at the repo (top of `deploy_from_git.sql`). After this, an app *is* its `main` branch.

## Every deploy after that (~30 seconds)

1. Commit and push your change (so the repo is the source of truth).
2. Run the two lines in `deploy_from_git.sql`: `ALTER GIT REPOSITORY ... FETCH;` then the per-app refresh.
3. Run `python smoke_test.py` **before** you tell the client it is done. It loads every SQL for WTD, MTD and YTD and fails loudly on the two things that keep biting us:
   - a `{placeholder}` in SQL that the caller does not pass (the `KeyError` class), and
   - a query that runs but errors (the division-by-zero class).

If smoke_test is green, it is actually deployed and actually renders. No more "the client is our smoke test."

---

## Two more things that stop the drift for good

**1. Kill the duplication.** The same files (`clicks_centers.sql`, `store_pivots_no_loyalty.sql`, `clicks_loyalty_kpi.py`, `center_pivots.py`, `ops_kpi.*`) are copied into 6+ app stages. A fix pushed to one app never reaches the others - that is why Gao's AD_HOC app and the Excel-extract apps broke separately today. Move the shared SQL/py into **one** folder that every app reads, so a fix lands once. Until then, `deploy_from_git.sql` deploys **all** apps in one go so they can never be half-done.

**2. Safe defaults on shared functions.** Any function whose signature changed must give the new params a default, so a missed call site degrades instead of crashing:

```python
def loyalty_kpi_centers(session, start_date, end_date,
                        start_date_py=None, end_date_py=None, like_for_like=0):
    if start_date_py is None:
        start_date_py = (pd.to_datetime(start_date) - pd.DateOffset(years=1)).strftime('%Y-%m-%d')
    if end_date_py is None:
        end_date_py   = (pd.to_datetime(end_date)   - pd.DateOffset(years=1)).strftime('%Y-%m-%d')
    ...
```

Same on `loyalty_kpi_centers_main_table` and `base_group_by_results`. With defaults in place, the class of bug we just spent a morning on cannot happen again.

---

## The order to do it in

1. Commit the current standardisation code (the working copy that already passes all params) so the repo is finally the truth.
2. Add the safe defaults.
3. Run the one-time setup, repoint the apps, run smoke_test.
4. When there is breathing room, factor out the shared files so there is one copy, not six.

After step 3, "live vs tested" drift is gone: live *is* a commit, and smoke_test proves it renders before anyone sees it.
