-- =====================================================================
-- DEPLOY = point each app at a commit. No file copying.
-- Prereq: setup_git_integration.sql has been run once, and your change
-- is committed + pushed to `main`.
-- =====================================================================

USE ROLE ACCOUNTADMIN;
USE DATABASE STREAMLIT;
USE SCHEMA PUBLIC;

-- STEP 0 (deploy time, every time): pull the latest commit.
ALTER GIT REPOSITORY STREAMLIT.PUBLIC.SORBET_SCORECARD_REPO FETCH;


-- ---------------------------------------------------------------------
-- OPTION A (RECOMMENDED, zero-copy): the app reads straight from the repo.
-- After this, the live app IS the `main` branch. Drift becomes impossible.
--
-- First read each app's CURRENT main file so you keep it unchanged:
--     DESCRIBE STREAMLIT STREAMLIT.PUBLIC.CLICKS_SCORECARD_AD_HOC;
-- then set ROOT_LOCATION to the repo path and keep MAIN_FILE as-is.
-- (Confirm each app's folder under deployed/ and its MAIN_FILE first.)
-- ---------------------------------------------------------------------

ALTER STREAMLIT STREAMLIT.PUBLIC.CLICKS_SCORECARD_AD_HOC SET
  ROOT_LOCATION = '@STREAMLIT.PUBLIC.SORBET_SCORECARD_REPO/branches/main/deployed/clicks_scorecard_ad_hoc'
  MAIN_FILE     = 'clicks_scorecard.py';   -- <-- use the value from DESCRIBE

-- Repeat for every app (same repo, its own folder + main file):
--   CLICKS_CORPORATE_SCORECARD_AD_HOC
--   CLICKS_SCORECARD_EXCEL_EXTRACT
--   CLICKS_SCORECARD_EXCEL_EXTRACT_LIKE_FOR_LIKE
--   CLICKS_SCORECARD_AD_HOC_EXCLUSIONS
-- Once repointed, a deploy is just STEP 0 (FETCH) - every app updates together.


-- ---------------------------------------------------------------------
-- OPTION B (fallback, atomic copy): if you must keep the current stage
-- topology, copy a committed ref onto the stage in one shot. Clear first
-- so no stale file survives, then copy - this is atomic per app and can
-- never leave a half-updated new-SQL / old-Python mix.
-- ---------------------------------------------------------------------

-- REMOVE @STREAMLIT.PUBLIC.CLICKS_SCORECARD_AD_HOC/clicks_scorecard_ad_hoc/;
-- COPY FILES INTO @STREAMLIT.PUBLIC.CLICKS_SCORECARD_AD_HOC/clicks_scorecard_ad_hoc/
--   FROM @STREAMLIT.PUBLIC.SORBET_SCORECARD_REPO/branches/main/deployed/clicks_scorecard_ad_hoc/;
-- (repeat per app; then run smoke_test.py)


-- STEP FINAL (every deploy): prove it renders before telling the client.
--     python deploy/smoke_test.py
