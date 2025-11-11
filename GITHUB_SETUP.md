# GitHub Setup Instructions

## Repository Created Locally ✅

Your local git repository has been initialized and all files have been committed (except `config.py` which contains sensitive credentials and is excluded via `.gitignore`).

## Next Steps to Push to GitHub

### Option 1: Using GitHub CLI (Recommended)

1. **Authenticate with GitHub CLI:**
   ```bash
   gh auth login
   ```
   - Select "GitHub.com"
   - Select "HTTPS"
   - Authenticate via web browser (you'll need to enter your Personal Access Token if MFA is enabled)

2. **Create the repository on GitHub:**
   ```bash
   gh repo create Sorbet_Weekly_Scorecard --public --source=. --remote=origin --push
   ```

### Option 2: Manual Setup via GitHub Website

1. **Create the repository on GitHub:**
   - Go to https://github.com/new
   - Repository name: `Sorbet_Weekly_Scorecard`
   - Choose Public or Private
   - **DO NOT** initialize with README, .gitignore, or license (we already have these)
   - Click "Create repository"

2. **Push your code:**
   ```bash
   git remote add origin https://github.com/drikus-d/Sorbet_Weekly_Scorecard.git
   git branch -M main
   git push -u origin main
   ```
   
   **Note:** When prompted for password, use a **Personal Access Token** (not your GitHub password):
   - Go to: https://github.com/settings/tokens
   - Click "Generate new token" → "Generate new token (classic)"
   - Give it a name like "Sorbet Project"
   - Select scopes: `repo` (full control of private repositories)
   - Generate and copy the token
   - Use this token as your password when pushing

### Option 3: Using Personal Access Token Directly

1. **Create a Personal Access Token:**
   - Go to: https://github.com/settings/tokens
   - Click "Generate new token" → "Generate new token (classic)"
   - Name: "Sorbet Project"
   - Scopes: Check `repo` (full control)
   - Click "Generate token"
   - **Copy the token immediately** (you won't see it again!)

2. **Add remote and push:**
   ```bash
   git remote add origin https://github.com/drikus-d/Sorbet_Weekly_Scorecard.git
   git branch -M main
   git push -u origin main
   ```
   
   When prompted:
   - Username: `drikus-d`
   - Password: **Paste your Personal Access Token** (not your GitHub password)

## Important Notes

- ✅ `config.py` is excluded from git (contains sensitive Snowflake credentials)
- ✅ All other project files are committed
- ✅ `.gitignore` is configured to protect sensitive files
- ⚠️ You'll need to manually add `config.py` on your deployment server with the correct credentials

## After Pushing

Your repository will be available at:
**https://github.com/drikus-d/Sorbet_Weekly_Scorecard**

