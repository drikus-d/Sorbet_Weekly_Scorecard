WITH base AS (
    SELECT
        IFF(
            r.payment_date >= TO_DATE('{wtd_start_date}') --wtd_start_date
            AND r.payment_date <= TO_DATE('{end_date}'),--end_date
            'CURRENT',
            'PREVIOUS'
        ) AS period,
        c.reporting_center_name AS center,
        -- Dynamically set either item_category (retail) or item_sub_category (service)
        trim(i.item_category) AS category,
        trim(i.item_sub_category) as sub_category,
        SUM(r.revenue) AS revenue,
        SUM(r.quantity) AS units,
        iff(itt.item_type_name in ('Day Package Refund', 'Day Package'), true, false) as is_day_package
    FROM
        marts.finance.fact_revenue AS r
    LEFT JOIN marts.finance.dim_item AS i
        ON i.item_id = r.item_id
    left join marts.finance.dim_item_type as itt 
        on itt.item_type_value = r.item_type_value
    INNER JOIN marts.common.dim_center AS c
        ON c.center_id = r.center_id
    WHERE 
        (
            (
                r.payment_date >= TO_DATE('{wtd_start_date}') --wtd_start_date (Last week this year)
                AND r.payment_date <= TO_DATE('{end_date}')--end_date (Last week this year)
            )
            OR
            (
                r.payment_date >= TO_DATE('{ly_wtd_start_date}') --ly_wtd_start_date (fiscal week + 1)
                AND r.payment_date <= TO_DATE('{ly_end_date}') --ly_end_date (fiscal week + 1)
            )
        )
        AND c.is_reporting_branch = TRUE
	and c.closing_date is null
        AND c.REPORTING_BRAND_NAME not in ('No Zone', 'Sorbet Nails')
        AND c.REPORTING_BRAND_NAME is not null
        AND r.is_service = true  -- Filter: Only include service revenue from fact_revenue (applies to both Current and PY)
        -- Removed is_day_package = false filter to match validation queries
        -- Note: item_sub_category IS NOT NULL filter removed for Total Service Items to include ALL service items
    GROUP BY all
),
current_period AS (
    SELECT * FROM base WHERE period = 'CURRENT'
),
previous_period AS (
    SELECT * FROM base WHERE period = 'PREVIOUS'
),
summary_top_20 as (
    SELECT 
        COALESCE(c.category, p.category) AS category,
        COALESCE(c.sub_category, p.sub_category) AS sub_category,
        sum(round(COALESCE(c.revenue, 0))) AS revenue_current,
        sum(round(COALESCE(p.revenue, 0))) AS revenue_py,
        sum(round(COALESCE(c.units, 0))) AS units_current,
        sum(round(COALESCE(p.units, 0))) AS units_py
    FROM 
        current_period c
    FULL OUTER JOIN 
        previous_period p
    ON 
        c.category = p.category 
        AND c.sub_category = p.sub_category
        AND c.center = p.center
    GROUP BY ALL
    ORDER BY 3 desc
    LIMIT 20
),
summary_total as (
    SELECT 
        sum(round(COALESCE(c.revenue, 0))) AS revenue_current,
        sum(round(COALESCE(p.revenue, 0))) AS revenue_py,
        sum(round(COALESCE(c.units, 0))) AS units_current,
        sum(round(COALESCE(p.units, 0))) AS units_py
    FROM 
        current_period c
    FULL OUTER JOIN 
        previous_period p
    ON 
        c.category = p.category 
        AND c.sub_category = p.sub_category
        AND c.center = p.center
    GROUP BY ALL
),
summary_top_20_total as (
    select sum(revenue_current) AS revenue_current,
        sum(revenue_py) AS revenue_py,
        sum(units_current) AS units_current,
        sum(units_py) AS units_py
    from summary_top_20
),
combined_formatted as (
    SELECT 
        'Total Service Items' as "Service Items Comparison",
        a.revenue_current as "Group Revenue Current",
        a.revenue_py as "Group Revenue Previous",
        a.units_current as "Group Total Units Current",
        a.units_py as "Group Total Units Previous",
        ROUND((b.revenue_current/a.revenue_current)*100,2) || '%' as "Top 20 Current Revenue Over Total %",
        ROUND((b.revenue_py/a.revenue_py)*100,2) || '%' as "Top 20 Previous Revenue Over Total %",
        ROUND((b.units_current/a.units_current)*100,2) || '%' as "Top 20 Current Units Over Total %",
        ROUND((b.units_py/a.units_py)*100,2) || '%' as "Top 20 Previous Units Over Total %"
    FROM summary_total a
    CROSS JOIN summary_top_20_total b
)
select *
from combined_formatted
;

