# Sorbet Weekly Scorecard Project

## 📊 Overview
This project generates a comprehensive Sorbet Weekly Scorecard Excel report with detailed business metrics, regional analysis, and service performance data.

## 🚀 Quick Start

### Prerequisites
- Python 3.8+
- Streamlit
- Snowflake access

### Installation
```bash
pip install -r requirements.txt
```

### Configuration
Update `config.py` with your Snowflake credentials:
- SNOWFLAKE_ACCOUNT
- SNOWFLAKE_USER  
- SNOWFLAKE_PRIVATE_KEY
- SNOWFLAKE_ROLE
- SNOWFLAKE_WAREHOUSE
- SNOWFLAKE_DATABASE
- SNOWFLAKE_SCHEMA

### Run Application
```bash
streamlit run Sorbet_Weekly_Scorecard.py --server.port 8506
```

Access at: `http://localhost:8506`

## 📁 Project Structure

### Core Files
- `Sorbet_Weekly_Scorecard.py` - Main Streamlit application
- `config.py` - Configuration with Snowflake credentials
- `utils.py` - Snowflake connection utilities
- `clicks_scorecard_weekly.py` - Scorecard generation logic
- `excel_format.py` - Excel formatting functions
- `date_utils.py` - Date calculation utilities
- `database_utils.py` - Database query utilities

### Supporting Files
- `center_pivots.py` - Store pivot analysis
- `clicks_loyalty_kpi.py` - Loyalty KPI calculations
- `loyalty_kpi_pivot.py` - Loyalty pivot functions
- `daily_sales.py` - Daily sales analysis

### SQL Files (`/sql/` directory)
- `basket_avg_region.sql` - Regional basket averages
- `basket_avg_total.sql` - Total basket averages
- `clicks_all_measures.sql` - All business measures
- `clicks_centers.sql` - Store center data
- `corporate_store_stats.sql` - Corporate store statistics
- `daily_sales.sql` - Daily sales data
- `item_retail.sql` - Retail item analysis
- `item_service.sql` - Service item analysis
- `loyalty_kpi.sql` - Loyalty KPI data
- `ops_kpi.sql` - Operations KPI data
- `region_ytd.sql` - Year-to-date regional data
- `total_store_stats.sql` - Total store statistics
- `trans_count_region.sql` - Regional transaction counts
- `trans_count_total.sql` - Total transaction counts

### Templates
- `clicks_scorecard_template.xlsx` - Excel template for formatting

## 📊 Report Sections

1. **Total Business** - Overall business performance metrics
2. **Corporate Stores Only** - Corporate store specific metrics  
3. **Year to Date by Region** - Regional performance breakdown
4. **Service Top 20 Items** - Top performing service items
5. **Retail Top 20 Items** - Top performing retail items
6. **Transaction Count** - Transaction volume analysis
7. **Basket Size** - Average basket analysis
8. **Daily Sales** - Daily sales breakdown
9. **Loyalty KPI** - Loyalty program metrics

## 🔧 Environment Variables

```bash
SNOWFLAKE_ACCOUNT="ecduzcj-tkb56505"
SNOWFLAKE_USER="svc_integration"
SNOWFLAKE_PRIVATE_KEY="[RSA Private Key]"
SNOWFLAKE_ROLE="ACCOUNTADMIN"
SNOWFLAKE_WAREHOUSE="compute_wh"
SNOWFLAKE_DATABASE="CWOLMARANS"
SNOWFLAKE_SCHEMA="public"
```

## 📝 Usage

1. **Select Date Range** - Choose the reporting period
2. **Generate Scorecard** - Click to create the Excel report
3. **Download Report** - Download the generated Excel file
4. **Email Report** - Send via email (if configured)

## 🎨 Excel Features

- Professional formatting with conditional colors
- Blue headers for sections
- Red text for negative variances
- Green text for positive growth
- Proper column widths and alignment
- Merged cells for section headers

## 🔍 Troubleshooting

- Ensure Snowflake credentials are correct
- Check that all SQL files are present
- Verify Python dependencies are installed
- Check Snowflake connection permissions

## 📞 Support

For technical support, contact the development team.
