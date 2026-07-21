-- FIX: dim_store_count, base_lines, total_base closing_date now checked per-period.
-- Stores closed between PY end_date and CY end_date correctly included in PREVIOUS period.
-- Rolling CTE retains closing_date >= end_date (CY-anchored rolling window, unchanged).
-- unique_centers / average_store_size use CY end_date anchor (current store footprint, unchanged).
with -- LFL applied via is_like_for_like column directly
dim_store_count as (
    select
        c.{group},
        count(distinct iff(
            r.payment_date >= to_date('{start_date}') and r.payment_date <= to_date('{end_date}'),
            c.reporting_center_name, null
        )) as current_store_count,
        count(distinct iff(
            r.payment_date >= to_date('{start_date_py}') and r.payment_date <= to_date('{end_date_py}'),
            c.reporting_center_name, null
        )) as previous_store_count
    from marts.finance.fact_revenue r
    inner join marts.common.dim_center c on c.center_id = r.center_id
    where (
            (
                r.payment_date >= to_date('{start_date}') and r.payment_date <= to_date('{end_date}')
                and (c.closing_date is null or c.closing_date >= to_date('{end_date}'))
            )
            or
            (
                r.payment_date >= to_date('{start_date_py}') and r.payment_date <= to_date('{end_date_py}')
                and (c.closing_date is null or c.closing_date >= to_date('{end_date_py}'))
            )
          )
      and c.is_reporting_branch = true
      and c.{group}             is not null
      and c.center_code         is not null
      and (c.opening_date is null or c.opening_date <= to_date('{end_date}'))
      and r.is_loyalty_payment  = false
      and ({like_for_like} = 0 or ({like_for_like} = 1 and c.is_like_for_like = true and c.center_code not in ('MBA', 'TWE', 'SMG', 'GMA', 'KAI', 'MEM', 'THP', 'SAN', 'SOU', 'LHS', 'AFF', 'CRN', 'EGN', 'MOS', 'CLE', 'FJU')))
    group by all
    union all
    select
        'TOTAL',
        count(distinct iff(
            r.payment_date >= to_date('{start_date}') and r.payment_date <= to_date('{end_date}'),
            c.reporting_center_name, null
        )) as current_store_count,
        count(distinct iff(
            r.payment_date >= to_date('{start_date_py}') and r.payment_date <= to_date('{end_date_py}'),
            c.reporting_center_name, null
        )) as previous_store_count
    from marts.finance.fact_revenue r
    inner join marts.common.dim_center c on c.center_id = r.center_id
    where (
            (
                r.payment_date >= to_date('{start_date}') and r.payment_date <= to_date('{end_date}')
                and (c.closing_date is null or c.closing_date >= to_date('{end_date}'))
            )
            or
            (
                r.payment_date >= to_date('{start_date_py}') and r.payment_date <= to_date('{end_date_py}')
                and (c.closing_date is null or c.closing_date >= to_date('{end_date_py}'))
            )
          )
      and c.is_reporting_branch = true
      and c.center_code         is not null
      and (c.opening_date is null or c.opening_date <= to_date('{end_date}'))
      and r.is_loyalty_payment  = false
      and ({like_for_like} = 0 or ({like_for_like} = 1 and c.is_like_for_like = true and c.center_code not in ('MBA', 'TWE', 'SMG', 'GMA', 'KAI', 'MEM', 'THP', 'SAN', 'SOU', 'LHS', 'AFF', 'CRN', 'EGN', 'MOS', 'CLE', 'FJU')))
),
base_lines as (
    select
        iff(
            r.payment_date >= to_date('{start_date}')
            and r.payment_date <= to_date('{end_date}'),
            'CURRENT',
            'PREVIOUS'
        ) as period,
        c.{group},
        count(distinct c.reporting_center_name) as store_count,
        sum(r.revenue) as revenue,
        sum(iff(is_service = true, r.revenue, 0)) as service_revenue,
        sum(iff(is_retail = true, r.revenue, 0)) as retail_revenue,
        sum(r.quantity) as units_sold,
        sum(iff(is_service = true, r.quantity, 0)) as service_units_sold,
        sum(iff(is_retail = true, r.quantity, 0)) as retail_units_sold,
        count(distinct r.invoice_no) as total_transaction_count,
        count(distinct(iff(is_service = true, r.invoice_no, null))) as service_transaction_count,
        count(distinct(iff(is_retail = true, r.invoice_no, null))) as retail_transaction_count,
        count(distinct r.guest_code) as unique_guest_count,
        count(distinct(iff(r.is_first_visit = true, r.guest_code, null))) as new_guest_count
    from marts.finance.fact_revenue as r
    inner join marts.common.dim_center as c
        on c.center_id = r.center_id
    where
        (
            (
                r.payment_date >= to_date('{start_date}') and r.payment_date <= to_date('{end_date}')
                and (c.closing_date is null or c.closing_date >= to_date('{end_date}'))
            )
            or
            (
                r.payment_date >= to_date('{start_date_py}') and r.payment_date <= to_date('{end_date_py}')
                and (c.closing_date is null or c.closing_date >= to_date('{end_date_py}'))
            )
        )
        and c.is_reporting_branch = true
        and ({like_for_like} = 0 or ({like_for_like} = 1 and c.is_like_for_like = true and c.center_code not in ('MBA', 'TWE', 'SMG', 'GMA', 'KAI', 'MEM', 'THP', 'SAN', 'SOU', 'LHS', 'AFF', 'CRN', 'EGN', 'MOS', 'CLE', 'FJU')))
        and c.center_code is not null
        and (c.opening_date is null or c.opening_date <= to_date('{end_date}'))
        and is_loyalty_payment = false
    group by all
),
total_base as (
    select
        iff(
            r.payment_date >= to_date('{start_date}')
            and r.payment_date <= to_date('{end_date}'),
            'CURRENT','PREVIOUS') as period,
        'TOTAL',
        count(distinct c.reporting_center_name) as total_store_count,
        sum(r.revenue) as revenue_total,
        sum(iff(is_service = true, r.revenue, 0)) as total_service_revenue,
        sum(iff(is_retail = true, r.revenue, 0)) as total_retail_revenue,
        sum(r.quantity) as units_sold,
        sum(iff(is_service = true, r.quantity, 0)) as total_service_units_sold,
        sum(iff(is_retail = true, r.quantity, 0)) as total_retail_units_sold,
        count(distinct r.invoice_no) as total_transaction_count,
        count(distinct(iff(is_service = true, r.invoice_no, null))) as service_transaction_count,
        count(distinct(iff(is_retail = true, r.invoice_no, null))) as retail_transaction_count,
        count(distinct r.guest_code) as total_unique_guest_count,
        count(distinct(iff(r.is_first_visit = true, r.guest_code, null))) as total_new_guest_count
    from marts.finance.fact_revenue as r
    inner join marts.common.dim_center as c
        on c.center_id = r.center_id
    where
        (
            (
                r.payment_date >= to_date('{start_date}') and r.payment_date <= to_date('{end_date}')
                and (c.closing_date is null or c.closing_date >= to_date('{end_date}'))
            )
            or
            (
                r.payment_date >= to_date('{start_date_py}') and r.payment_date <= to_date('{end_date_py}')
                and (c.closing_date is null or c.closing_date >= to_date('{end_date_py}'))
            )
        )
        and c.is_reporting_branch = true
        and c.center_code is not null
        and (c.opening_date is null or c.opening_date <= to_date('{end_date}'))
        and is_loyalty_payment = false
    group by all
),
base as (
    select * from base_lines
    union all
    select * from total_base
),
unique_centers as (
   select
        {group},
        center_code,
        reporting_center_name as center,
        store_size 
    from marts.common.dim_center
    where (opening_date is null or opening_date <= to_date('{end_date}'))
    and (closing_date is null or closing_date >= to_date('{end_date}'))
    and is_reporting_branch = true and {group} is not null
    group by all
),
average_store_size as (
    select 
        {group},
        avg(store_size) as avg_store_size
    from unique_centers
    group by all
    union all
    select 'TOTAL', avg(store_size) as avg_store_size
    from unique_centers
),
current_main as (
    select 
        b.{group},
        b.revenue,
        b.service_revenue,
        b.retail_revenue,
        b.revenue/dsc.current_store_count as avg_total_sales_per_store,
        b.revenue/ast.avg_store_size/dsc.current_store_count as average_trading_density,
        b.service_revenue/dsc.current_store_count as avg_service_sales_per_store,
        b.service_units_sold/dsc.current_store_count as avg_service_units_sold,
        b.retail_revenue/dsc.current_store_count as avg_retail_sales_per_store,
        b.retail_units_sold/dsc.current_store_count as avg_retail_units_sold,
        b.total_transaction_count,
        b.total_transaction_count/dsc.current_store_count as avg_total_transactions_per_store,
        avg_total_sales_per_store/avg_total_transactions_per_store as total_basket_size_average,
        b.service_revenue/b.service_transaction_count as service_basket_size,
        b.retail_revenue/b.retail_transaction_count as retail_basket_size,
        b.unique_guest_count,
        b.new_guest_count,
        trunc(b.new_guest_count/dsc.current_store_count, 0) as new_guest_per_store,
        b.total_transaction_count/b.unique_guest_count as avg_guest_frequency_spend
    from base as b 
    inner join average_store_size as ast 
        on b.{group} = ast.{group}
    inner join dim_store_count as dsc
        on dsc.{group} = b.{group}
    where period = 'CURRENT'
    group by all order by 1
),
previous_main as (
    select 
        base.{group},
        revenue as revenue_previous,
        revenue/dsc.previous_store_count as avg_total_sales_per_store_previous,
        service_revenue as service_revenue_previous,
        service_revenue/dsc.previous_store_count as avg_service_sales_per_store_previous,
        retail_revenue as retail_revenue_previous,
        retail_revenue/dsc.previous_store_count as avg_retail_sales_per_store_previous,
        total_transaction_count as total_transaction_count_previous,
        total_transaction_count/dsc.previous_store_count as avg_total_transactions_per_store_previous,
        service_transaction_count as service_transaction_count_previous,
        avg_total_sales_per_store_previous/avg_total_transactions_per_store_previous as total_basket_size_average_previous,
        service_revenue_previous/service_transaction_count as service_basket_size_previous,
        retail_revenue/retail_transaction_count as retail_basket_size_previous,
        unique_guest_count as unique_guest_count_previous,
        new_guest_count as new_guest_count_previous,
        total_transaction_count/unique_guest_count as avg_guest_frequency_spend_previous
    from base
    inner join dim_store_count as dsc
        on dsc.{group} = base.{group}
    where period = 'PREVIOUS'
),
rolling_12_month_spend as (
    select
        c.{group},
        count(distinct r.guest_code) as rolling_unique_guest,
        count(distinct r.invoice_no) as rolling_transactions,
        rolling_transactions/ NULLIF(rolling_unique_guest, 0) as frequency_spend_rolling_12
    from
        marts.finance.fact_revenue as r
        inner join marts.common.dim_center as c on c.center_id = r.center_id
    where   
        payment_date > dateadd(year, -1, to_date('{end_date}')) and payment_date <= to_date('{end_date}')
        and c.is_reporting_branch = true
        and (c.opening_date is null or c.opening_date <= to_date('{end_date}'))
        and (c.closing_date is null or c.closing_date >= to_date('{end_date}'))
        and r.is_loyalty_payment = false
    group by all
    union all
    select
        'TOTAL',
        count(distinct r.guest_code) as rolling_unique_guest,
        count(distinct r.invoice_no) as rolling_transactions,
        rolling_transactions/ NULLIF(rolling_unique_guest, 0) as frequency_spend_rolling_12
    from
        marts.finance.fact_revenue as r
        inner join marts.common.dim_center as c on c.center_id = r.center_id
    where   
        payment_date > dateadd(year, -1, to_date('{end_date}')) and payment_date <= to_date('{end_date}')
        and c.is_reporting_branch = true
        and (c.opening_date is null or c.opening_date <= to_date('{end_date}'))
        and (c.closing_date is null or c.closing_date >= to_date('{end_date}'))
        and r.is_loyalty_payment = false
    group by all
),
combined_main as (
    select 
        cm.{group},
        cm.avg_total_sales_per_store,
        ((cm.revenue/nullif(pm.revenue_previous, 0)) - 1) as total_sales_growth,
        cm.average_trading_density,
        cm.avg_service_sales_per_store,
        ((cm.service_revenue/nullif(pm.service_revenue_previous, 0)) - 1) as total_service_sales_growth,
        (cm.avg_service_sales_per_store/cm.avg_total_sales_per_store) as avg_services_to_avg_total_current,
        pm.avg_service_sales_per_store_previous/pm.avg_total_sales_per_store_previous as avg_services_to_avg_total_previous,
        cm.avg_service_units_sold,
        cm.avg_retail_sales_per_store,
        ((cm.retail_revenue/nullif(pm.retail_revenue_previous, 0)) - 1) as total_retail_sales_growth,
        (cm.avg_retail_sales_per_store/cm.avg_total_sales_per_store) as avg_retail_to_avg_total_current,
        pm.avg_retail_sales_per_store_previous/pm.avg_total_sales_per_store_previous as avg_retail_to_avg_total_previous,
        avg_retail_units_sold,
        cm.total_transaction_count,
        pm.total_transaction_count_previous,
        cm.avg_total_transactions_per_store,
        ((cm.total_transaction_count/total_transaction_count_previous) - 1) as transactions_growth,
        total_basket_size_average,
        ((total_basket_size_average/total_basket_size_average_previous) - 1) as average_basket_size_growth,
        cm.service_basket_size,
        ((cm.service_basket_size/pm.service_basket_size_previous) -1) as service_basket_size_growth,
        cm.retail_basket_size,
        ((cm.retail_basket_size/pm.retail_basket_size_previous) -1) as retail_basket_size_growth,
        cm.unique_guest_count,
        ((cm.unique_guest_count/pm.unique_guest_count_previous) - 1) as unique_guest_growth,
        rs.rolling_unique_guest,
        cm.new_guest_count,
        (cm.new_guest_count/cm.unique_guest_count) as new_guest_growth,
        cm.new_guest_per_store,
        cm.avg_guest_frequency_spend,
        ((cm.avg_guest_frequency_spend/pm.avg_guest_frequency_spend_previous) - 1) as avg_frequency_spend_growth,
        rs.frequency_spend_rolling_12
    from current_main as cm 
    left join previous_main as pm
        on cm.{group} = pm.{group}
    left join rolling_12_month_spend as rs
        on rs.{group} = pm.{group}
)
select * from combined_main
