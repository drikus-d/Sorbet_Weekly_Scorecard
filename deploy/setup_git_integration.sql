-- =====================================================================
-- ONE-TIME SETUP: bind Snowflake to the GitHub repo so apps deploy
-- from a commit instead of from hand-copied files.
-- Run once, as ACCOUNTADMIN (or a role with CREATE INTEGRATION).
-- =====================================================================

USE ROLE ACCOUNTADMIN;
USE DATABASE STREAMLIT;
USE SCHEMA PUBLIC;

-- 1) Secret holding a GitHub Personal Access Token (read-only on this repo
--    is enough). Paste the token below. Rotate it like any other secret.
CREATE OR REPLACE SECRET STREAMLIT.PUBLIC.GITHUB_SECRET
  TYPE     = password
  USERNAME = 'drikus-d'
  PASSWORD = 'PASTE_GITHUB_PAT_HERE';   -- <-- replace, then treat this file as sensitive

-- 2) API integration that allows Snowflake to reach this GitHub account.
CREATE OR REPLACE API INTEGRATION GITHUB_API_INTEGRATION
  API_PROVIDER = git_https_api
  API_ALLOWED_PREFIXES = ('https://github.com/drikus-d')
  ALLOWED_AUTHENTICATION_SECRETS = (STREAMLIT.PUBLIC.GITHUB_SECRET)
  ENABLED = TRUE;

-- 3) The Git repository object. After this, Snowflake can read any commit
--    of the repo as if it were a stage.
CREATE OR REPLACE GIT REPOSITORY STREAMLIT.PUBLIC.SORBET_SCORECARD_REPO
  API_INTEGRATION = GITHUB_API_INTEGRATION
  GIT_CREDENTIALS = STREAMLIT.PUBLIC.GITHUB_SECRET
  ORIGIN          = 'https://github.com/drikus-d/Sorbet_Weekly_Scorecard.git';

-- 4) Pull the latest and confirm you can see the tree.
ALTER GIT REPOSITORY STREAMLIT.PUBLIC.SORBET_SCORECARD_REPO FETCH;
LS @STREAMLIT.PUBLIC.SORBET_SCORECARD_REPO/branches/main/deployed/;

-- Done. From now on, deploying = commit + push + run deploy_from_git.sql.
