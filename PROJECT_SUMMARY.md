# Sorbet Weekly Scorecard Project - Complete Summary

## 📋 Project Overview

This project generates a comprehensive **Sorbet Weekly Scorecard** Excel report with detailed business metrics, regional analysis, and service performance data. The application is built with **Streamlit** and connects to **Snowflake** to fetch data dynamically based on a retail fiscal calendar (4-5-4 calendar system).

---

## 🎯 Main Working File

**`Sorbet_Weekly_Scorecard.py`** - This is the main Streamlit application file that:
- Establishes Snowflake connection
- Provides UI for date selection
- Generates all data sections
- Exports to Excel format
- Handles file download

**Command to run:**
```bash
streamlit run Sorbet_Weekly_Scorecard.py --server.port 8506
```

**Access URL:** `http://localhost:8506`

---

## 📁 Complete File Structure

### Core Application Files

1. **`Sorbet_Weekly_Scorecard.py`** - Main Streamlit application
2. **`config.py`** - Configuration with Snowflake credentials and file paths
3. **`utils.py`** - Snowflake connection utilities
4. **`database_utils.py`** - Database query execution utilities
5. **`date_utils.py`** - Date calculation utilities (4-5-4 retail calendar logic)
6. **`excel_format.py`** - Excel formatting and generation functions
7. **`get_fiscal_week_dates.py`** - Fiscal week date lookup utilities (for Last Year date calculations)

### Supporting Modules

8. **`center_pivots.py`** - Store pivot analysis
9. **`clicks_loyalty_kpi.py`** - Loyalty KPI calculations
10. **`loyalty_kpi_pivot.py`** - Loyalty pivot functions (includes `loyalty_kpi_main()` and `loyalty_kpi_main_corporate()`)
11. **`daily_sales.py`** - Daily sales analysis
12. **`clicks_scorecard_weekly.py`** - Scorecard generation logic (legacy/utility)

### SQL Query Files (`sql/` directory)

**Core Queries:**
- `total_store_stats.sql` - Total business statistics
- `corporate_store_stats.sql` - Corporate stores only statistics
- `region_ytd.sql` - Year-to-date by region
- `region_ytd_corporate.sql` - Year-to-date by region (corporate only)
- `region_mtd.sql` - Month-to-date by region
- `region_last_week.sql` - Last week by region

**Item Analysis:**
- `item_service.sql` - Service top 20 items
- `item_service_corporate.sql` - Service top 20 items (corporate only)
- `item_service_total.sql` - Service total
- `item_retail.sql` - Retail top 20 items
- `item_retail_corporate.sql` - Retail top 20 items (corporate only)
- `item_retail_total.sql` - Retail total

**Transaction & Basket:**
- `trans_count_total.sql` - Transaction count total
- `trans_count_total_corporate.sql` - Transaction count total (corporate only)
- `trans_count_region.sql` - Transaction count by region
- `basket_avg_total.sql` - Basket average total
- `basket_avg_region.sql` - Basket average by region

**Other:**
- `daily_sales.sql` - Daily sales breakdown
- `daily_sales_corporate.sql` - Daily sales breakdown (corporate only)
- `loyalty_kpi.sql` - Loyalty KPI data
- `loyalty_kpi_corporate.sql` - Loyalty KPI data (corporate only)
- `ops_kpi.sql` - Operations KPI data
- `clicks_all_measures.sql` - All business measures
- `clicks_all_measures_corporate.sql` - All business measures (corporate only)
- `clicks_centers.sql` - Store center data
- `store_pivots_no_loyalty.sql` - Store pivots without loyalty

### Templates & Configuration

- **`clicks_scorecard_template.xlsx`** - Excel template for formatting
- **`requirements.txt`** - Python dependencies
- **`README.md`** - Project documentation
- **`setup.py`** - Setup configuration (if applicable)

---

## 🔐 Environment Variables & Configuration

### Snowflake Credentials (stored in `config.py`)

```python
SNOWFLAKE_ACCOUNT = "ecduzcj-tkb56505"
SNOWFLAKE_USER = "svc_integration"
SNOWFLAKE_PRIVATE_KEY = """-----BEGIN RSA PRIVATE KEY-----
[Your RSA Private Key Here]
-----END RSA PRIVATE KEY-----"""
SNOWFLAKE_ROLE = "ACCOUNTADMIN"
SNOWFLAKE_WAREHOUSE = "compute_wh"
SNOWFLAKE_DATABASE = "CWOLMARANS"
SNOWFLAKE_SCHEMA = "public"
```

**⚠️ Important:** The private key is stored directly in `config.py`. For production, consider using environment variables or a secrets manager.

### Alternative: Environment Variables Approach

If you want to use environment variables instead, you can modify `config.py` to read from `os.environ`:

```python
import os

SNOWFLAKE_ACCOUNT = os.getenv("SNOWFLAKE_ACCOUNT", "ecduzcj-tkb56505")
SNOWFLAKE_USER = os.getenv("SNOWFLAKE_USER", "svc_integration")
SNOWFLAKE_PRIVATE_KEY = os.getenv("SNOWFLAKE_PRIVATE_KEY", "")
SNOWFLAKE_ROLE = os.getenv("SNOWFLAKE_ROLE", "ACCOUNTADMIN")
SNOWFLAKE_WAREHOUSE = os.getenv("SNOWFLAKE_WAREHOUSE", "compute_wh")
SNOWFLAKE_DATABASE = os.getenv("SNOWFLAKE_DATABASE", "CWOLMARANS")
SNOWFLAKE_SCHEMA = os.getenv("SNOWFLAKE_SCHEMA", "public")
```

Then set environment variables:
```bash
# Windows PowerShell
$env:SNOWFLAKE_ACCOUNT="ecduzcj-tkb56505"
$env:SNOWFLAKE_USER="svc_integration"
$env:SNOWFLAKE_PRIVATE_KEY="-----BEGIN RSA PRIVATE KEY-----\n...\n-----END RSA PRIVATE KEY-----"
$env:SNOWFLAKE_ROLE="ACCOUNTADMIN"
$env:SNOWFLAKE_WAREHOUSE="compute_wh"
$env:SNOWFLAKE_DATABASE="CWOLMARANS"
$env:SNOWFLAKE_SCHEMA="public"
```

---

## 📦 Python Dependencies

**`requirements.txt`:**
```
pandas==1.5.3
numpy==1.24.3
openpyxl==3.1.2
boto3==1.34.0
PyJWT==2.8.0
requests==2.31.0
streamlit
snowflake-connector-python
```

**Installation:**
```bash
pip install -r requirements.txt
```

---

## 🗄️ Database Schema

### Key Tables Used

1. **`marts.common.dim_date_retail`** - Retail calendar table
   - Contains fiscal week information
   - Fields: `fiscal_year`, `week_of_fiscal_year`, `week_start_date`, `week_end_date`, `calendar_date`
   - Used for dynamic Last Year date calculations

2. **`marts.finance.fact_revenue`** - Revenue fact table
   - Main revenue data source
   - Fields: `payment_date`, `center_id`, `item_id`, `revenue`, `quantity`, etc.

3. **`marts.common.dim_center`** - Store/center dimension
   - Fields: `center_id`, `is_corporate`, `is_reporting_branch`, `closing_date`, etc.
   - Used for filtering corporate stores

4. **`marts.finance.dim_item`** - Item dimension
   - Item details and classifications

---

## 📊 Excel Report Structure

The Excel report is generated with the following sections and locations:

### Column A (Main Tables)

1. **Row 1:** Report title
2. **Row 2:** Weekly Performance header with TY and LY dates
3. **Row 3:** Period TY and Period LY information
4. **Row 4+:** Total Business table
5. **Row 4+:** Daily Sales table
6. **Row 14:** Year to Date by Region table
7. **Row 24:** Service Top 20 Items table
8. **Row 58:** Retail Top 20 Items table
9. **Row 91:** Transaction Count Total table

### Column L (Corporate Tables)

1. **Row 4:** Corporate Stores Only table (Column L width: 44)
2. **Row 14:** Year to Date by Region - Corporate table
3. **Row 24:** Service Top 20 Items - Corporate table
4. **Row 58:** Retail Top 20 Items - Corporate table
5. **Row 91:** Transaction Count Total - Corporate table
6. **Row 141:** Corporate Daily Sales Last Week table
7. **Row 156:** Clicks Loyalty KPI Corporate table
8. **Row 190:** Corporate Loyalty KPI table

### Formatting Features

- **Header rows:** Blue background, white bold text
- **Percentage columns:** Right-aligned with conditional coloring:
  - Green background for positive values
  - Red background for negative values
- **Total rows:** Bold text with gray background
- **Numeric columns:** Right-aligned with thousand separators
- **Text columns:** Left-aligned
- **Dynamic Last Year dates:** Calculated using fiscal week lookup from `dim_date_retail` table

---

## 🔧 Key Features & Logic

### 1. Dynamic Date Calculation

The system uses a **4-5-4 retail calendar** (fiscal year starts September 1st):
- **Week-to-Date (WTD):** Current week dates
- **Month-to-Date (MTD):** Current month based on retail calendar
- **Year-to-Date (YTD):** Current fiscal year from September 1st

### 2. Last Year Date Calculation

**Critical Business Rule:**
- Queries `marts.common.dim_date_retail` for the fiscal week of the current year's dates
- Adds 1 to the fiscal week number
- Looks up the corresponding fiscal week in the previous year
- Returns the start and end dates for that fiscal week

**Implementation:** `get_fiscal_week_dates.py`

### 3. Corporate Store Filtering

All corporate tables filter using: `AND c.is_corporate = true` (from `marts.common.dim_center` table)

**Note:** The filter is applied consistently across all CTEs in corporate SQL queries to ensure only corporate stores are included in calculations.

### 4. Excel Encoding Handling

The system includes robust Unicode handling:
- String sanitization function (`sanitize_string`) removes problematic characters
- Windows-specific temporary file saving to avoid encoding issues
- UTF-8 encoding enforcement for stdout/stderr

---

## 🚀 Quick Start Guide

### Step 1: Install Dependencies
```bash
pip install -r requirements.txt
```

### Step 2: Configure Snowflake
Edit `config.py` with your Snowflake credentials (or use environment variables).

### Step 3: Run Application
```bash
streamlit run Sorbet_Weekly_Scorecard.py --server.port 8506
```

### Step 4: Use the Application
1. Open browser to `http://localhost:8506`
2. Select a "Run Date" (the system will calculate all date ranges automatically)
3. Click "🔍 Generate Scorecard"
4. Wait for data to load
5. Click "📥 Download Excel Report"

---

## 📝 Key Configuration in `config.py`

### FILE_PATHS Dictionary

All SQL file paths are defined in `config.py`:

```python
FILE_PATHS = {
    "TOTAL_STORE_STATS_PATH": "sql/total_store_stats.sql",
    "CORPORATE_STORE_STATS_PATH": "sql/corporate_store_stats.sql",
    "REGION_YTD_PATH": "sql/region_ytd.sql",
    "REGION_YTD_CORPORATE_PATH": "sql/region_ytd_corporate.sql",
    "ITEM_SERVICE_TOP_20": "sql/item_service.sql",
    "ITEM_SERVICE_TOP_20_CORPORATE": "sql/item_service_corporate.sql",
    "ITEM_RETAIL_TOP_20": "sql/item_retail.sql",
    "ITEM_RETAIL_TOP_20_CORPORATE": "sql/item_retail_corporate.sql",
    "TRANS_COUNT_TOTAL_PATH": "sql/trans_count_total.sql",
    "TRANS_COUNT_TOTAL_CORPORATE_PATH": "sql/trans_count_total_corporate.sql",
    "DAILY_SALES_PATH": "sql/daily_sales.sql",
    "DAILY_SALES_CORPORATE_PATH": "sql/daily_sales_corporate.sql",
    "LOYALTY_KPI_PATH": "sql/loyalty_kpi.sql",
    "LOYALTY_KPI_CORPORATE_PATH": "sql/loyalty_kpi_corporate.sql",
    "CLICKS_ALL_MEASURES_PATH": "sql/clicks_all_measures.sql",
    "CLICKS_ALL_MEASURES_CORPORATE_PATH": "sql/clicks_all_measures_corporate.sql",
    # ... more paths
}
```

### Column Formatting Mappings

The `config.py` file also contains:
- `NUMERIC_COLS` - Columns to format as numbers
- `PERCENTAGE_COLUMNS` - Columns to format as percentages
- `COLUMN_RENAME_MAPPING` - Column renaming mappings
- `PERCENTAGE_CALCULATION_MAPPING` - How to calculate percentage columns
- `OPS_METRIC_FORMAT_MAPPING` - Formatting for operations metrics

---

## 🔍 Troubleshooting

### Common Issues

1. **Excel file not generating:**
   - Check Unicode encoding issues (handled by `sanitize_string` function)
   - Verify template file exists: `clicks_scorecard_template.xlsx`
   - Check Windows temp directory permissions

2. **Snowflake connection errors:**
   - Verify credentials in `config.py`
   - Check network connectivity
   - Verify role and warehouse permissions

3. **Date calculation errors:**
   - Ensure `dim_date_retail` table is accessible
   - Verify fiscal year data exists for selected dates
   - Check `get_fiscal_week_dates.py` for fallback logic

4. **Corporate tables showing no data:**
   - Verify `is_corporate = 1` filter is correct
   - Check if corporate stores exist in `dim_center` table

---

## 📈 Current State & Recent Changes

### Latest Features (As of Current State)

1. ✅ **Dynamic Last Year dates** - Calculated from fiscal week calendar
2. ✅ **Corporate store tables** - All main tables replicated for corporate stores only
3. ✅ **Excel formatting** - Conditional coloring, proper alignment, column widths
4. ✅ **Unicode handling** - Robust string sanitization for Windows
5. ✅ **Fiscal week lookup** - Uses `dim_date_retail` table for accurate date calculations
6. ✅ **Corporate Loyalty KPI** - Corporate version of Loyalty KPI table with Green/Blue/Silver/Gold tier breakdown
7. ✅ **Clicks Loyalty KPI Corporate** - Corporate version of Clicks Loyalty KPI metrics
8. ✅ **Corporate Daily Sales** - Corporate version of daily sales breakdown

### Excel Report Layout

**Column A (Main Tables):**
- Row 1: Title
- Row 2: Weekly Performance header with dates
- Row 3: Period TY/LY
- Row 4+: Total Business
- Row 14: Year to Date by Region
- Row 24: Service Top 20 Items
- Row 58: Retail Top 20 Items
- Row 91: Transaction Count Total

**Column L (Corporate Tables):**
- Row 4: Corporate Stores Only (width: 44)
- Row 14: Year to Date by Region - Corporate
- Row 24: Service Top 20 Items - Corporate
- Row 58: Retail Top 20 Items - Corporate
- Row 91: Transaction Count Total - Corporate
- Row 141: Corporate Daily Sales Last Week
- Row 156: Clicks Loyalty KPI Corporate
- Row 190: Corporate Loyalty KPI

---

## 🎯 Next Steps for Future Development

1. **Add new tables** - Follow the pattern:
   - Create SQL file in `sql/` directory
   - Add path to `config.py` FILE_PATHS
   - Add data generation in `Sorbet_Weekly_Scorecard.py`
   - Add Excel formatting in `excel_format.py`

2. **Modify Excel formatting** - Edit `excel_format.py`:
   - Update `write_headers()` for header formatting
   - Update `write_data()` for data formatting
   - Add conditional formatting logic as needed

3. **Add new date ranges** - Edit `date_utils.py`:
   - Add new date calculation functions
   - Update `get_all_report_dates()` to include new ranges

---

## 📞 Support & Maintenance

- **Main Application:** `Sorbet_Weekly_Scorecard.py`
- **Excel Formatting:** `excel_format.py`
- **Date Calculations:** `date_utils.py` and `get_fiscal_week_dates.py`
- **Database Queries:** `sql/` directory
- **Configuration:** `config.py`

---

## ✅ Verification Checklist

Before running the application, verify:

- [ ] All dependencies installed (`pip install -r requirements.txt`)
- [ ] Snowflake credentials configured in `config.py`
- [ ] Template file exists: `clicks_scorecard_template.xlsx`
- [ ] All SQL files present in `sql/` directory
- [ ] Snowflake connection test successful
- [ ] Port 8506 available (or change port in command)

---

**Last Updated:** November 2025  
**Project Status:** Active Development  
**Version:** 1.1 (Current State)

### Recent Updates (November 2025)

- ✅ **Corporate Loyalty KPI Table** - Added corporate version of Loyalty KPI table
  - New SQL file: `sql/loyalty_kpi_corporate.sql`
  - New function: `loyalty_kpi_main_corporate()` in `loyalty_kpi_pivot.py`
  - Excel location: Column L, Row 190
  - Uses same logic as regular Loyalty KPI table with `is_corporate = true` filter
  - Aligned WHERE clauses with Total Business table logic (INNER JOIN, proper closing_date filter, etc.)




