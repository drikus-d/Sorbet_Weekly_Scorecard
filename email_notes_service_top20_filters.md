# Service Top 20 Items - Filters and WHERE Clauses

## Date Logic
• **Current Period (Revenue Current)**: Uses WTD dates - Last week this year (e.g., 2025-10-27 to 2025-11-02)
• **Previous Year Period (Revenue PY)**: Uses fiscal week + 1 logic - Matching fiscal week from last year plus one week (e.g., 2024-10-28 to 2024-11-03)
• Both periods are calculated from the same base CTE to ensure consistent filtering

## Center/Store Filters
• **Reporting Branch Only**: `c.is_reporting_branch = TRUE` - Only includes reporting branches
• **Active Centers Only**: `c.closing_date IS NULL` - Excludes closed centers
• **Brand Exclusions**: `c.REPORTING_BRAND_NAME NOT IN ('No Zone', 'Sorbet Nails')` - Excludes specific brands
• **Valid Brand Required**: `c.REPORTING_BRAND_NAME IS NOT NULL` - Ensures brand name exists

## Revenue Type Filters
• **Service Revenue Only**: `r.is_service = TRUE` - Only includes service revenue from fact_revenue table
• **Loyalty Redemption Included**: No `is_loyalty_payment` filter - Both regular payments and loyalty redemptions are included (as indicated in the table title "**Loyalty Redemption included**")

## Item Filters
• **Valid Item Sub-Category Required**: `i.item_sub_category IS NOT NULL` - Ensures item sub-category exists for proper categorization
• **Day Package Exclusions**: No `is_day_package = false` filter - Day packages are included (removed to match validation queries)

## Data Aggregation Logic
• **Full Outer Join**: Uses FULL OUTER JOIN between current and previous periods to ensure all centers from both periods are included
• **Rounding**: Revenue and units are rounded to whole numbers in the final output
• **Grouping**: Data is grouped by category, sub_category, and center before final aggregation

## Table Structure
• Displays top 20 service items by current revenue
• Shows aggregated totals for each category (e.g., "Total Nails Offering")
• Includes both individual items and category totals in the same table

