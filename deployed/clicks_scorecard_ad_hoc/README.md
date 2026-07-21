# `deployed/clicks_scorecard_ad_hoc` — mirror of the LIVE finance app

**Read this before deploying anything to `STREAMLIT.PUBLIC.CLICKS_SCORECARD_AD_HOC`.**

## Why this folder exists

The code in the repo root (`sql/`, `Sorbet_Weekly_Scorecard.py`) is **not** what is running in
`@STREAMLIT.PUBLIC.CLICKS_SCORECARD_AD_HOC`. The live app was last deployed on **10 April 2026** from
loose files on a laptop, and the repo never caught up. Deploying the repo root over the live app would
silently regress it.

Concretely, the live `sql/store_pivots_no_loyalty.sql` has four things the repo-root copy does not:

| Feature | Live | Repo root |
|---|---|---|
| PY date parameters `{start_date_py}` / `{end_date_py}` (the app's "Start Date PY / End Date PY" pickers) | yes | no — hardcodes `dateadd(year,-1,...)` |
| `{like_for_like}` toggle | yes | no |
| "only stores open in the current date range" rule (`closing_date >= end_date` on both period branches) | yes | no |
| Store counts derived from revenue, matching the PBI visual | yes | no — plain `count(distinct center)` |

This folder is a **faithful mirror of the deployed app**, so that there is a reviewable, version-controlled
source to deploy from.

## How these files were identified

Snowflake will not let you read a Streamlit stage back — `GET`, `snow stage copy` and
`SELECT $1 FROM @stage/file` all fail. `LIST` is all you get: name, size, md5 and date.

Stage sizes are the **AES-padded** size, i.e. always rounded up to the next multiple of 16 bytes. That makes
`ceil(local_size / 16) * 16 == stage_size` a strong fingerprint. Every file here was matched to the live
stage that way and the match was asserted in code before copying:

```
sql/clicks_all_measures.sql       13699 -> 13712    clicks_scorecard.py     15009 -> 15024
sql/clicks_centers.sql             2517 ->  2528    center_pivots.py        12714 -> 12720
sql/items_with_loyalty.sql         3823 ->  3824    clicks_loyalty_kpi.py   16676 -> 16688
sql/ops_kpi.sql                   14831 -> 14832    ops_kpi.py              16605 -> 16608
sql/store_pivots_no_loyalty.sql    5765 ->  5776    item_pivots.py          13105 -> 13120
                                                    utils.py                 8126 ->  8128
                                                    export_to_excel.py      11750 -> 11760
                                                    rename_columns.py       15190 -> 15200
                                                    excel_format.py         29297 -> 29312
```

## ⚠️ THREE LIVE FILES ARE MISSING AND CANNOT BE RECOVERED

No local copy matches the stage fingerprint for these, and the stage cannot be read back:

| File | Stage size |
|---|---|
| `sql/loyalty_kpi.sql` | 15,280 |
| `loyalty_kpi_pivot.py` | 11,504 |
| `config.py` | 20,160 |

**Therefore this folder is NOT yet a safe whole-app deploy source.** Deploying it wholesale would push
stale versions of those three files (or drop them). They must be recovered from whoever last deployed,
or accepted as-is and re-derived, before this folder can replace the live app in full.

## The only change made here

`sql/store_pivots_no_loyalty.sql`, budget CTE — the R273,144 NULL-arithmetic bug:

```sql
-- before
sum(cb.daily_service_budget + cb.daily_retail_budget)          as total_budget
-- after
sum(coalesce(cb.daily_service_budget, 0) + coalesce(cb.daily_retail_budget, 0)) as total_budget
```

If a centre has a service budget but a NULL retail budget for a day, `service + NULL = NULL`, `SUM` drops
the row, and that centre's service budget vanishes from the Total (it stays correct in the Service Budget
column). The BI report sums each column independently, which is why BI was right and Streamlit was short.
W46 2026 had 40 such centre-days = exactly R273,144.

Every other file in this folder is byte-identical to what is live.

## Verification

Run `sql/store_pivots_no_loyalty.sql` with
`start_date=2026-07-13, end_date=2026-07-19, start_date_py=2025-07-14, end_date_py=2025-07-20, like_for_like=0`.

Expected — only the Total Budget moves:

| | Before fix (live today) | After fix |
|---|---|---|
| Total Revenue Current | 21,321,265.17 | 21,321,265.17 (unchanged) |
| Total Revenue Previous | 20,684,684.63 | 20,684,684.63 (unchanged) |
| Store count current / previous | 206 / 197 | 206 / 197 (unchanged) |
| Service Budget | 17,829,314 | 17,829,314 (unchanged) |
| Retail Budget | 5,243,552 | 5,243,552 (unchanged) |
| **Total Budget** | **22,799,722** | **23,072,866** (= BI) |

Confirmed against Snowflake on 2026-07-21.

## Recommended deploy

Safest is to replace **only** `sql/store_pivots_no_loyalty.sql` on the live stage, leaving the other 16
files untouched — that avoids the three unrecoverable files entirely. Verify in the app afterwards
(13–19 Jul 2026, Group by Brand): Total Budget must read **23,072,866**, and Total Revenue Previous must
still read **20,684,684.63** with counts 206 / 197. If those move, the wrong file went up.
