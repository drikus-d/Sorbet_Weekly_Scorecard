with revenue as (
    select
        iff(
            payment_date >= to_date('{ytd_start_date}') --ytd_start_date
            and payment_date <= to_date('{mtd_end_date}'), --mtd_end_date (use max date to include MTD period Nov 1-4)
            'CURRENT',
            'PREVIOUS'
        ) as period,
        center_id,  
        iff(
            (payment_date >= to_date('{wtd_start_date}') --wtd_start_date            
            and payment_date <= to_date('{end_date}'))--end_date
            or (payment_date >= to_date('{ly_wtd_start_date}') --ly_wtd_start_date (fiscal week + 1)            
            and payment_date <= to_date('{ly_end_date}'))--ly_end_date (fiscal week + 1)
            , 
            1,
            0
        ) as wtd,
        iff(
            (payment_date >= to_date('{mtd_start_date}') --mtd_start_date            
            and payment_date <= to_date('{mtd_end_date}'))--mtd_end_date
            or (payment_date >= dateadd(year,-1,to_date('{mtd_start_date}')) --mtd_start_date            
            and payment_date <= dateadd(year,-1,to_date('{mtd_end_date}')))--mtd_end_date
            , 
            1,
            0
        ) as mtd,
        -- YTD flag: only include data up to ytd_end_date (today - 1 day), not mtd_end_date
        iff(
            (payment_date >= to_date('{ytd_start_date}') --ytd_start_date            
            and payment_date <= to_date('{ytd_end_date}'))--ytd_end_date (today - 1 day)
            or (payment_date >= dateadd(year,-1,to_date('{ytd_start_date}')) --ytd_start_date            
            and payment_date <= dateadd(year,-1,to_date('{ytd_end_date}')))--ytd_end_date
            , 
            1,
            0
        ) as ytd_flag,
        -- iff(is_service, revenue, 0) as service_revenue,
        -- iff(is_retail, revenue, 0) as retail_revenue,
        sum(revenue) as revenue
    from
        marts.finance.fact_revenue
    where
        is_loyalty_payment = false and 
        (
            (
                payment_date >= to_date('{ytd_start_date}') and payment_date <= to_date('{mtd_end_date}')
            )
            or
            (
                payment_date >= dateadd(year, -1, to_date('{ytd_start_date}'))
                and payment_date <= dateadd(year, -1, to_date('{mtd_end_date}'))
            )
        )
    group by all
),

budget as (
select distinct
    c.reporting_center_name as center,
    iff(
        (budget_date >= to_date('{wtd_start_date}') --wtd_start_date            
        and budget_date <= to_date('{end_date}'))--end_date
        or (budget_date >= to_date('{ly_wtd_start_date}') --ly_wtd_start_date (fiscal week + 1)            
        and budget_date <= to_date('{ly_end_date}'))--ly_end_date (fiscal week + 1)
        , 
        1,
        0
    ) as wtd,
    iff(
        (budget_date >= to_date('{mtd_start_date}') --mtd_start_date            
        and budget_date <= to_date('{mtd_end_date}'))--mtd_end_date
        or (budget_date >= dateadd(year,-1,to_date('{mtd_start_date}')) --mtd_start_date            
        and budget_date <= dateadd(year,-1,to_date('{mtd_end_date}')))--mtd_end_date
        , 
        1,
        0
    ) as mtd,
    -- YTD flag: only include data up to ytd_end_date (today - 1 day), not mtd_end_date
    iff(
        (budget_date >= to_date('{ytd_start_date}') --ytd_start_date            
        and budget_date <= to_date('{ytd_end_date}'))--ytd_end_date (today - 1 day)
        or (budget_date >= dateadd(year,-1,to_date('{ytd_start_date}')) --ytd_start_date            
        and budget_date <= dateadd(year,-1,to_date('{ytd_end_date}')))--ytd_end_date
        , 
        1,
        0
    ) as ytd_flag,
    -- sum(cb.daily_service_budget) as service_budget,
    -- sum(cb.daily_retail_budget) as retail_budget,
    sum((coalesce(cb.daily_service_budget, 0) + coalesce(cb.daily_retail_budget, 0))) as total_budget
from marts.finance.fact_center_budget as cb
inner join marts.common.dim_center as c
    on cb.center_name = c.reporting_center_name
where
    cb.budget_date >= to_date('{ytd_start_date}') and cb.budget_date <= to_date('{mtd_end_date}') 
      and coalesce(c.OPENING_DATE, '2015-01-01') <='{mtd_end_date}'
    and c.center_code is not null
    and c.reporting_brand_name not in ('No Zone', 'Sorbet Nails')
    and c.closing_date is null
    and c.is_reporting_branch = true
    and c.center_id is not  null
    and c.is_corporate = true
    group by all
),
center as (
    select
        CENTER_ID,
        REPORTING_BRAND_NAME as brand,
        REPORTING_CENTER_NAME as center,
        center_code,
        REGION,
        CATEGORY,
        STORE_SIZE,
        OPENING_DATE,
        CLOSING_DATE,
        IS_ICU,
        is_reporting_branch,
        is_corporate
    from
        marts.common.dim_center
    where is_reporting_branch = true
	and closing_date is null
	and REPORTING_BRAND_NAME not in ('No Zone', 'Sorbet Nails')
    and is_corporate = true
),
base as (
    select
        'Actual' as act_bud,
        1 as act_bud_order,
        TO_VARCHAR(round(sum(iff(wtd = 1, revenue, 0)))) as wtd,
        TO_VARCHAR(round(sum(iff(mtd = 1, revenue, 0)))) as mtd,
        -- YTD should only include data up to ytd_end_date (today - 1 day), not mtd_end_date
        TO_VARCHAR(round(sum(iff(ytd_flag = 1, revenue, 0)))) as ytd        
    from revenue as r
    left join center as c
        on c.center_id = r.center_id
    where brand is not null
        and is_reporting_branch = true 
	and c.closing_date is null
        and period = 'CURRENT'
    group by all

    union

    select
        'Last Year' as act_bud,
        3 as act_bud_order,
        TO_VARCHAR(round(sum(iff(wtd = 1, revenue, 0)))) as wtd,
        TO_VARCHAR(round(sum(iff(mtd = 1, revenue, 0)))) as mtd,
        -- YTD should only include data up to ytd_end_date (today - 1 day), not mtd_end_date
        TO_VARCHAR(round(sum(iff(ytd_flag = 1, revenue, 0)))) as ytd
    from revenue as r
    left join center as c
        on c.center_id = r.center_id
    where brand is not null
        and is_reporting_branch = true 
	and c.closing_date is null
        and period = 'PREVIOUS'
    group by all

    union

    select
        'Budget' as act_bud,
        2 as act_bud_order,
        TO_VARCHAR(round(sum(iff(wtd = 1, total_budget, 0)))) as wtd,
        TO_VARCHAR(round(sum(iff(mtd = 1, total_budget, 0)))) as mtd,
        -- YTD should only include data up to ytd_end_date (today - 1 day), not mtd_end_date
        TO_VARCHAR(round(sum(iff(ytd_flag = 1, total_budget, 0)))) as ytd
    from budget as r
    group by all
),
summary as (
    select *
    from base
    
    union
    
    select 'Last Year %' as act_bud,
            4 as act_bud_order,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Actual', wtd, 0)) / sum(iff(act_bud = 'Last Year', wtd, 0)))-1)*100,1)) || '%' as wtd,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Actual', mtd, 0)) / sum(iff(act_bud = 'Last Year', mtd, 0)))-1)*100,1)) || '%' as mtd,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Actual', ytd, 0)) / sum(iff(act_bud = 'Last Year', ytd, 0)))-1)*100,1)) || '%' as ytd   
    from base
    group by all
    
    union
    
    select 'Budget Variance Rands' as act_bud,
            5 as act_bud_order,
            TO_VARCHAR(round(sum(iff(act_bud = 'Actual', wtd, 0)) - sum(iff(act_bud = 'Budget', wtd, 0)))) as wtd,
            TO_VARCHAR(round(sum(iff(act_bud = 'Actual', mtd, 0)) - sum(iff(act_bud = 'Budget', mtd, 0)))) as mtd,
            TO_VARCHAR(round(sum(iff(act_bud = 'Actual', ytd, 0)) - sum(iff(act_bud = 'Budget', ytd, 0)))) as ytd   
    from base
    group by all
    
    union
    
    select 'Budget Variance %' as act_bud,
            6 as act_bud_order,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Actual', wtd, 0)) / sum(iff(act_bud = 'Budget', wtd, 0)))-1)*100,1)) || '%' as wtd,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Actual', mtd, 0)) / sum(iff(act_bud = 'Budget', mtd, 0)))-1)*100,1)) || '%' as mtd,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Actual', ytd, 0)) / sum(iff(act_bud = 'Budget', ytd, 0)))-1)*100,1)) || '%' as ytd   
    from base
    group by all
    
    union
    
    select '' as act_bud,
            0 as act_bud_order,
            'Rand' as wtd,
            'Rand' as mtd,
            'Rand' as ytd 
)

select act_bud as "Sales",
            wtd as "Last Week",
            mtd as "MTD",
            ytd as "YTD"
from summary
order by act_bud_order