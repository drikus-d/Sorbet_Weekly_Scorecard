-- Store open logic: opening_date IS NULL = open (matches DAX BLANK() <= date = TRUE)
-- FIX: open_store_counts now includes stores open at any point since PY start_date,
--      so closed stores (e.g. Grayston, The Glen) appear in the pivot and get correct PY revenue.
--      is_closed / is_new flags then correctly categorise them.
-- FIX: revenue CTE PY closing_date now anchored to CY end_date (matches PBI Is_Store_Open page filter).
-- Store count: revenue-based per period (matches PBI visual COUNT DISTINCT behaviour)
with open_store_counts as (
    select
        c.center_id,
        c.REPORTING_BRAND_NAME  as brand,
        c.REGION                as region,
        c.CATEGORY              as category,
        c.REPORTING_CENTER_NAME as center,
        c.center_code,
        c.IS_ICU                as is_icu,
        c.OPENING_DATE          as opening_date,
        c.CLOSING_DATE          as closing_date
    from marts.common.dim_center c
    where c.is_reporting_branch = true
      and c.center_code          is not null
      and c.REPORTING_BRAND_NAME is not null
      -- Include any store open at any point from PY start onwards (covers closed stores for PY revenue)
      and (c.opening_date is null or c.opening_date <= to_date('{end_date}'))
      and (c.closing_date is null or c.closing_date >= to_date('{start_date_py}'))
      and ({like_for_like} = 0 or ({like_for_like} = 1 and c.is_like_for_like = true))
),

revenue as (
    select
        iff(
            r.payment_date >= to_date('{start_date}')
            and r.payment_date <= to_date('{end_date}'),
            'CURRENT',
            'PREVIOUS'
        ) as period,
        r.center_id,
        iff(r.is_service, r.revenue, 0) as service_revenue,
        iff(r.is_retail,  r.revenue, 0) as retail_revenue,
        r.revenue
    from marts.finance.fact_revenue r
    inner join marts.common.dim_center dc
        on dc.center_id = r.center_id
    where
        r.is_loyalty_payment = false
        and (
            (
                r.payment_date >= to_date('{start_date}') and r.payment_date <= to_date('{end_date}')
                and (dc.closing_date is null or dc.closing_date >= to_date('{end_date}'))
            )
            or
            (
                r.payment_date >= to_date('{start_date_py}') and r.payment_date <= to_date('{end_date_py}')
                and (dc.closing_date is null or dc.closing_date >= to_date('{end_date}'))
            )
        )
        and dc.is_reporting_branch = true
        and dc.center_code          is not null
        and (dc.opening_date is null or dc.opening_date <= to_date('{end_date}'))
        and ({like_for_like} = 0 or ({like_for_like} = 1 and dc.is_like_for_like = true))
),

budget as (
    select distinct
        c.reporting_center_name as center,
        sum(cb.daily_service_budget)                                   as service_budget,
        sum(cb.daily_retail_budget)                                    as retail_budget,
        sum(coalesce(cb.daily_service_budget, 0) + coalesce(cb.daily_retail_budget, 0)) as total_budget
    from marts.finance.fact_center_budget as cb
    inner join marts.common.dim_center as c
        on cb.center_name = c.reporting_center_name
    where
        cb.budget_date >= to_date('{start_date}') and cb.budget_date <= to_date('{end_date}')
        and (c.opening_date is null or c.opening_date <= to_date('{end_date}'))
        and (c.closing_date is null or c.closing_date >= to_date('{end_date}'))
        and c.center_code          is not null
        and c.is_reporting_branch  = true
        and c.center_id            is not null
        and ({like_for_like} = 0 or ({like_for_like} = 1 and c.is_like_for_like = true))
    group by all
),

base as (
    select
        osc.brand,
        osc.region,
        osc.category,
        osc.center,
        osc.is_icu,
        iff(osc.closing_date <= to_date('{end_date}')
            and osc.closing_date >= to_date('{start_date_py}'), true, false)    as is_closed,
        iff(osc.opening_date >= to_date('{start_date_py}'), true, false)        as is_new,
        -- revenue-based store counts per period to match PBI visual COUNT DISTINCT behaviour
        count(distinct iff(r.period = 'CURRENT'  and r.revenue > 0, osc.center, null)) as current_store_count,
        count(distinct iff(r.period = 'PREVIOUS' and r.revenue > 0 and (osc.closing_date is null or osc.closing_date >= to_date('{end_date}')), osc.center, null)) as previous_store_count,
        sum(iff(r.period = 'CURRENT',  r.service_revenue, 0)) as current_service_revenue,
        sum(iff(r.period = 'CURRENT',  r.retail_revenue,  0)) as current_retail_revenue,
        sum(iff(r.period = 'CURRENT',  r.revenue,         0)) as current_total_revenue,
        sum(iff(r.period = 'PREVIOUS', r.service_revenue, 0)) as previous_service_revenue,
        sum(iff(r.period = 'PREVIOUS', r.retail_revenue,  0)) as previous_retail_revenue,
        sum(iff(r.period = 'PREVIOUS', r.revenue,         0)) as previous_total_revenue
    from open_store_counts osc
    left join revenue r on r.center_id = osc.center_id
    where osc.brand is not null
    group by all
),

records as (
    select
        ba.brand,
        ba.region,
        ba.category,
        ba.center,
        ba.is_icu,
        ba.is_closed,
        ba.is_new,
        ba.current_store_count,
        ba.previous_store_count,
        ba.current_service_revenue,
        ba.current_retail_revenue,
        ba.current_total_revenue,
        ba.previous_service_revenue,
        ba.previous_retail_revenue,
        ba.previous_total_revenue,
        b.service_budget,
        b.retail_budget,
        b.total_budget
    from base as ba
    left join budget as b on b.center = ba.center
)

select * from records
