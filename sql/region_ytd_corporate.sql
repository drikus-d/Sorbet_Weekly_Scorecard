with revenue as (
    select
        iff(
            payment_date >= to_date('{ytd_start_date}') --ytd_start_date
            and payment_date <= to_date('{mtd_end_date}'), --mtd_end_date (use max date to include MTD period Nov 1-4)
            'CURRENT',
            'PREVIOUS'
        ) as period,
        iff(
            (payment_date >= to_date('{wtd_start_date}') --wtd_start_date            
            and payment_date <= to_date('{end_date}'))--end_date
            or (payment_date >= dateadd(year,-1,to_date('{wtd_start_date}')) --wtd_start_date            
            and payment_date <= dateadd(year,-1,to_date('{end_date}')))--end_date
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
        c.region,
        sum(revenue) as revenue
    from
        marts.finance.fact_revenue r
    inner join marts.common.dim_center as c
        on c.center_id = r.center_id
            and c.is_reporting_branch = true
    where
        REPORTING_BRAND_NAME not in ('No Zone', 'Sorbet Nails') and is_reporting_branch = true 
        and REPORTING_BRAND_NAME is not null
	and c.closing_date is null
        and is_loyalty_payment = false
        and c.is_corporate = true
        and (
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
        or (budget_date >= dateadd(year,-1,to_date('{wtd_start_date}')) --wtd_start_date            
        and budget_date <= dateadd(year,-1,to_date('{end_date}')))--end_date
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
    c.region,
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
base as (
    select
        'Actual' as act_bud,
        --TO_VARCHAR(round(sum(iff(wtd = 1, revenue, 0)))) as wtd,
        --TO_VARCHAR(round(sum(iff(mtd = 1, revenue, 0)))) as mtd,
        -- YTD should only include data up to ytd_end_date (today - 1 day), not mtd_end_date
        TO_VARCHAR(round(sum(iff(region = 'Inland - West' and ytd_flag = 1, revenue, 0)))) as INLAND_WEST,
        TO_VARCHAR(round(sum(iff(region = 'Inland - Outlying' and ytd_flag = 1, revenue, 0)))) as INLAND_OUTLYING,
        TO_VARCHAR(round(sum(iff(region = 'Inland - North' and ytd_flag = 1, revenue, 0)))) as INLAND_NORTH,
        TO_VARCHAR(round(sum(iff(region = 'Inland - South' and ytd_flag = 1, revenue, 0)))) as INLAND_SOUTH,
        TO_VARCHAR(round(sum(iff(region = 'Inland - East' and ytd_flag = 1, revenue, 0)))) as INLAND_EAST,
        TO_VARCHAR(round(sum(iff(region = 'Western Cape' and ytd_flag = 1, revenue, 0)))) as WESTERN_CAPE,
        TO_VARCHAR(round(sum(iff(region = 'KwaZulu-Natal' and ytd_flag = 1, revenue, 0)))) as KWAZULU_NATAL
    from revenue as r
    where period = 'CURRENT'
    group by all

    union

    select
        'Last Year' as act_bud,
        -- TO_VARCHAR(round(sum(iff(wtd = 1, revenue, 0)))) as wtd,
        -- TO_VARCHAR(round(sum(iff(mtd = 1, revenue, 0)))) as mtd,
        -- YTD should only include data up to ytd_end_date (today - 1 day), not mtd_end_date
        TO_VARCHAR(round(sum(iff(region = 'Inland - West' and ytd_flag = 1, revenue, 0)))) as INLAND_WEST,
        TO_VARCHAR(round(sum(iff(region = 'Inland - Outlying' and ytd_flag = 1, revenue, 0)))) as INLAND_OUTLYING,
        TO_VARCHAR(round(sum(iff(region = 'Inland - North' and ytd_flag = 1, revenue, 0)))) as INLAND_NORTH,
        TO_VARCHAR(round(sum(iff(region = 'Inland - South' and ytd_flag = 1, revenue, 0)))) as INLAND_SOUTH,
        TO_VARCHAR(round(sum(iff(region = 'Inland - East' and ytd_flag = 1, revenue, 0)))) as INLAND_EAST,
        TO_VARCHAR(round(sum(iff(region = 'Western Cape' and ytd_flag = 1, revenue, 0)))) as WESTERN_CAPE,
        TO_VARCHAR(round(sum(iff(region = 'KwaZulu-Natal' and ytd_flag = 1, revenue, 0)))) as KWAZULU_NATAL
    from revenue as r
    where period = 'PREVIOUS'
    group by all

    union

    select
        'Budget' as act_bud,
        -- TO_VARCHAR(round(sum(iff(wtd = 1, total_budget, 0)))) as wtd,
        -- TO_VARCHAR(round(sum(iff(mtd = 1, total_budget, 0)))) as mtd,
        -- YTD should only include data up to ytd_end_date (today - 1 day), not mtd_end_date
        TO_VARCHAR(round(sum(iff(region = 'Inland - West' and ytd_flag = 1, total_budget, 0)))) as "Inland - West",
        TO_VARCHAR(round(sum(iff(region = 'Inland - Outlying' and ytd_flag = 1, total_budget, 0)))) as "Inland - Outlying",
        TO_VARCHAR(round(sum(iff(region = 'Inland - North' and ytd_flag = 1, total_budget, 0)))) as "Inland - North",
        TO_VARCHAR(round(sum(iff(region = 'Inland - South' and ytd_flag = 1, total_budget, 0)))) as "Inland - South",
        TO_VARCHAR(round(sum(iff(region = 'Inland - East' and ytd_flag = 1, total_budget, 0)))) as "Inland - East",
        TO_VARCHAR(round(sum(iff(region = 'Western Cape' and ytd_flag = 1, total_budget, 0)))) as "Western Cape",
        TO_VARCHAR(round(sum(iff(region = 'KwaZulu-Natal' and ytd_flag = 1, total_budget, 0)))) as "KwaZulu-Natal"
    from budget as r
    group by all
),
summary as (
    select *
    from base
    
    union
    
    select 'Last Year %' as act_bud,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Actual', INLAND_WEST, 0)) / NULLIF(sum(iff(act_bud = 'Last Year', INLAND_WEST, 0)), 0))-1)*100,2)) || '%' as INLAND_WEST,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Actual', INLAND_OUTLYING, 0)) / NULLIF(sum(iff(act_bud = 'Last Year', INLAND_OUTLYING, 0)), 0))-1)*100,2)) || '%' as INLAND_OUTLYING,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Actual', INLAND_NORTH, 0)) / NULLIF(sum(iff(act_bud = 'Last Year', INLAND_NORTH, 0)), 0))-1)*100,2)) || '%' as INLAND_NORTH,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Actual', INLAND_SOUTH, 0)) / NULLIF(sum(iff(act_bud = 'Last Year', INLAND_SOUTH, 0)), 0))-1)*100,2)) || '%' as INLAND_SOUTH,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Actual', INLAND_EAST, 0)) / NULLIF(sum(iff(act_bud = 'Last Year', INLAND_EAST, 0)), 0))-1)*100,2)) || '%' as INLAND_EAST,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Actual', WESTERN_CAPE, 0)) / NULLIF(sum(iff(act_bud = 'Last Year', WESTERN_CAPE, 0)), 0))-1)*100,2)) || '%' as WESTERN_CAPE,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Actual', KWAZULU_NATAL, 0)) / NULLIF(sum(iff(act_bud = 'Last Year', KWAZULU_NATAL, 0)), 0))-1)*100,2)) || '%' as KWAZULU_NATAL
    from base
    group by all
    
    union
    
    select 'Budget Variance Rands' as act_bud,
            TO_VARCHAR(round(sum(iff(act_bud = 'Actual', INLAND_WEST, 0)) - sum(iff(act_bud = 'Budget', INLAND_WEST, 0)))) as INLAND_WEST,
            TO_VARCHAR(round(sum(iff(act_bud = 'Actual', INLAND_OUTLYING, 0)) - sum(iff(act_bud = 'Budget', INLAND_OUTLYING, 0)))) as INLAND_OUTLYING,
            TO_VARCHAR(round(sum(iff(act_bud = 'Actual', INLAND_NORTH, 0)) - sum(iff(act_bud = 'Budget', INLAND_NORTH, 0)))) as INLAND_NORTH,
            TO_VARCHAR(round(sum(iff(act_bud = 'Actual', INLAND_SOUTH, 0)) - sum(iff(act_bud = 'Budget', INLAND_SOUTH, 0)))) as INLAND_SOUTH,
            TO_VARCHAR(round(sum(iff(act_bud = 'Actual', INLAND_EAST, 0)) - sum(iff(act_bud = 'Budget', INLAND_EAST, 0)))) as INLAND_EAST,
            TO_VARCHAR(round(sum(iff(act_bud = 'Actual', WESTERN_CAPE, 0)) - sum(iff(act_bud = 'Budget', WESTERN_CAPE, 0)))) as WESTERN_CAPE,
            TO_VARCHAR(round(sum(iff(act_bud = 'Actual', KWAZULU_NATAL, 0)) - sum(iff(act_bud = 'Budget', KWAZULU_NATAL, 0)))) as KWAZULU_NATAL   
    from base
    group by all
    
    union
    
    select 'Budget Variance %' as act_bud,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Actual', INLAND_WEST, 0)) / NULLIF(sum(iff(act_bud = 'Budget', INLAND_WEST, 0)), 0))-1)*100,2)) || '%' as INLAND_WEST,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Actual', INLAND_OUTLYING, 0)) / NULLIF(sum(iff(act_bud = 'Budget', INLAND_OUTLYING, 0)), 0))-1)*100,2)) || '%' as INLAND_OUTLYING,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Actual', INLAND_NORTH, 0)) / NULLIF(sum(iff(act_bud = 'Budget', INLAND_NORTH, 0)), 0))-1)*100,2)) || '%' as INLAND_NORTH,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Actual', INLAND_SOUTH, 0)) / NULLIF(sum(iff(act_bud = 'Budget', INLAND_SOUTH, 0)), 0))-1)*100,2)) || '%' as INLAND_SOUTH,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Actual', INLAND_EAST, 0)) / NULLIF(sum(iff(act_bud = 'Budget', INLAND_EAST, 0)), 0))-1)*100,2)) || '%' as INLAND_EAST,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Actual', WESTERN_CAPE, 0)) / NULLIF(sum(iff(act_bud = 'Budget', WESTERN_CAPE, 0)), 0))-1)*100,2)) || '%' as WESTERN_CAPE,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Actual', KWAZULU_NATAL, 0)) / NULLIF(sum(iff(act_bud = 'Budget', KWAZULU_NATAL, 0)), 0))-1)*100,2)) || '%' as KWAZULU_NATAL   
    from base
    group by all
    
    union
    
    select '' as act_bud,
            'Rand' as INLAND_WEST,
            'Rand' as INLAND_OUTLYING,
            'Rand' as INLAND_NORTH,
            'Rand' as INLAND_SOUTH,
            'Rand' as INLAND_EAST,
            'Rand' as WESTERN_CAPE,
            'Rand' as KWAZULU_NATAL 
)

select act_bud as "Region",
            INLAND_WEST as "Inland - West",
            INLAND_OUTLYING as "Inland - Outlying",
            INLAND_NORTH as "Inland - North",
            INLAND_SOUTH as "Inland - South",
            INLAND_EAST as "Inland - East",
            WESTERN_CAPE as "Western Cape",
            KWAZULU_NATAL as "KwaZulu-Natal"
from summary
order by case act_bud
    when 'Actual' then 1
    when 'Budget' then 2
    when 'Last Year' then 3
    when 'Last Year %' then 4
    when 'Budget Variance Rands' then 5
    when 'Budget Variance %' then 6
    else 0
end


