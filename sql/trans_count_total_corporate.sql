with revenue as (
    select
        iff(
            payment_date >= to_date('{ytd_start_date}') --ytd_start_date
            and payment_date <= to_date('{mtd_end_date}'), --mtd_end_date (use max date to include MTD period)
            'CURRENT',
            'PREVIOUS'
        ) as period,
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
        count(distinct r.invoice_no) as transaction_count
    from
        marts.finance.fact_revenue r
    inner join marts.common.dim_center as c
        on c.center_id = r.center_id
    where
        is_loyalty_payment = false 
        and c.is_reporting_branch = true
        and c.closing_date is null
        and c.REPORTING_BRAND_NAME not in ('No Zone', 'Sorbet Nails')
        and c.REPORTING_BRAND_NAME is not null
        and c.is_corporate = true  -- Corporate stores only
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
    group by period, wtd, mtd, ytd_flag
),
service_revenue as (
    select
        iff(
            payment_date >= to_date('{ytd_start_date}') --ytd_start_date
            and payment_date <= to_date('{mtd_end_date}'), --mtd_end_date (use max date to include MTD period)
            'CURRENT',
            'PREVIOUS'
        ) as period,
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
        count(distinct r.invoice_no) as transaction_count
    from
        marts.finance.fact_revenue r
    inner join marts.common.dim_center as c
        on c.center_id = r.center_id
    where
        is_loyalty_payment = false 
        and r.is_service = true
        and c.is_reporting_branch = true
        and c.closing_date is null
        and c.REPORTING_BRAND_NAME not in ('No Zone', 'Sorbet Nails')
        and c.REPORTING_BRAND_NAME is not null
        and c.is_corporate = true  -- Corporate stores only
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
    group by period, wtd, mtd, ytd_flag
),
retail_revenue as (
    select
        iff(
            payment_date >= to_date('{ytd_start_date}') --ytd_start_date
            and payment_date <= to_date('{mtd_end_date}'), --mtd_end_date (use max date to include MTD period)
            'CURRENT',
            'PREVIOUS'
        ) as period,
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
        count(distinct r.invoice_no) as transaction_count
    from
        marts.finance.fact_revenue r
    inner join marts.common.dim_center as c
        on c.center_id = r.center_id
    where
        is_loyalty_payment = false 
        and r.is_retail = true
        and c.is_reporting_branch = true
        and c.closing_date is null
        and c.REPORTING_BRAND_NAME not in ('No Zone', 'Sorbet Nails')
        and c.REPORTING_BRAND_NAME is not null
        and c.is_corporate = true  -- Corporate stores only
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
    group by period, wtd, mtd, ytd_flag
),
base as (
    select
        'Actual' as act_bud,
        1 as act_bud_order,
        TO_VARCHAR(round(sum(iff(wtd = 1, transaction_count, 0)))) as wtd,
        TO_VARCHAR(round(sum(iff(mtd = 1, transaction_count, 0)))) as mtd,
        -- YTD should only include data up to ytd_end_date (today - 1 day), not mtd_end_date
        TO_VARCHAR(round(sum(iff(ytd_flag = 1, transaction_count, 0)))) as ytd
    from revenue as r
    where period = 'CURRENT'
    group by all

    union

    select
        'Last Year' as act_bud,
        3 as act_bud_order,
        TO_VARCHAR(round(sum(iff(wtd = 1, transaction_count, 0)))) as wtd,
        TO_VARCHAR(round(sum(iff(mtd = 1, transaction_count, 0)))) as mtd,
        -- YTD should only include data up to ytd_end_date (today - 1 day), not mtd_end_date
        TO_VARCHAR(round(sum(iff(ytd_flag = 1, transaction_count, 0)))) as ytd
    from revenue as r
    where period = 'PREVIOUS'
    group by all

    union

    select
        'Service Actual' as act_bud,
        5 as act_bud_order,
        TO_VARCHAR(round(sum(iff(wtd = 1, transaction_count, 0)))) as wtd,
        TO_VARCHAR(round(sum(iff(mtd = 1, transaction_count, 0)))) as mtd,
        -- YTD should only include data up to ytd_end_date (today - 1 day), not mtd_end_date
        TO_VARCHAR(round(sum(iff(ytd_flag = 1, transaction_count, 0)))) as ytd
    from service_revenue as r
    where period = 'CURRENT'
    group by all

    union

    select
        'Service Last Year' as act_bud,
        7 as act_bud_order,
        TO_VARCHAR(round(sum(iff(wtd = 1, transaction_count, 0)))) as wtd,
        TO_VARCHAR(round(sum(iff(mtd = 1, transaction_count, 0)))) as mtd,
        -- YTD should only include data up to ytd_end_date (today - 1 day), not mtd_end_date
        TO_VARCHAR(round(sum(iff(ytd_flag = 1, transaction_count, 0)))) as ytd
    from service_revenue as r
    where period = 'PREVIOUS'
    group by all

    union

    select
        'Retail Actual' as act_bud,
        9 as act_bud_order,
        TO_VARCHAR(round(sum(iff(wtd = 1, transaction_count, 0)))) as wtd,
        TO_VARCHAR(round(sum(iff(mtd = 1, transaction_count, 0)))) as mtd,
        -- YTD should only include data up to ytd_end_date (today - 1 day), not mtd_end_date
        TO_VARCHAR(round(sum(iff(ytd_flag = 1, transaction_count, 0)))) as ytd
    from retail_revenue as r
    where period = 'CURRENT'
    group by all

    union

    select
        'Retail Last Year' as act_bud,
        11 as act_bud_order,
        TO_VARCHAR(round(sum(iff(wtd = 1, transaction_count, 0)))) as wtd,
        TO_VARCHAR(round(sum(iff(mtd = 1, transaction_count, 0)))) as mtd,
        -- YTD should only include data up to ytd_end_date (today - 1 day), not mtd_end_date
        TO_VARCHAR(round(sum(iff(ytd_flag = 1, transaction_count, 0)))) as ytd
    from retail_revenue as r
    where period = 'PREVIOUS'
    group by all
),
summary as (
    select *
    from base
    
    union
    
    select 'Last Year %' as act_bud,
            4 as act_bud_order,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Actual', wtd, 0)) / NULLIF(sum(iff(act_bud = 'Last Year', wtd, 0)), 0))-1)*100,2)) || '%' as wtd,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Actual', mtd, 0)) / NULLIF(sum(iff(act_bud = 'Last Year', mtd, 0)), 0))-1)*100,2)) || '%' as mtd,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Actual', ytd, 0)) / NULLIF(sum(iff(act_bud = 'Last Year', ytd, 0)), 0))-1)*100,2)) || '%' as ytd
    from base
    where act_bud in ('Actual', 'Last Year')
    group by all
    
    union
    
    select 'Service Last Year %' as act_bud,
            8 as act_bud_order,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Service Actual', wtd, 0)) / NULLIF(sum(iff(act_bud = 'Service Last Year', wtd, 0)), 0))-1)*100,2)) || '%' as wtd,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Service Actual', mtd, 0)) / NULLIF(sum(iff(act_bud = 'Service Last Year', mtd, 0)), 0))-1)*100,2)) || '%' as mtd,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Service Actual', ytd, 0)) / NULLIF(sum(iff(act_bud = 'Service Last Year', ytd, 0)), 0))-1)*100,2)) || '%' as ytd
    from base
    where act_bud in ('Service Actual', 'Service Last Year')
    group by all
    
    union
    
    select 'Retail Last Year %' as act_bud,
            12 as act_bud_order,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Retail Actual', wtd, 0)) / NULLIF(sum(iff(act_bud = 'Retail Last Year', wtd, 0)), 0))-1)*100,2)) || '%' as wtd,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Retail Actual', mtd, 0)) / NULLIF(sum(iff(act_bud = 'Retail Last Year', mtd, 0)), 0))-1)*100,2)) || '%' as mtd,
            TO_VARCHAR(ROUND(((sum(iff(act_bud = 'Retail Actual', ytd, 0)) / NULLIF(sum(iff(act_bud = 'Retail Last Year', ytd, 0)), 0))-1)*100,2)) || '%' as ytd
    from base
    where act_bud in ('Retail Actual', 'Retail Last Year')
    group by all
    
    union
    
    select '' as act_bud,
            0 as act_bud_order,
            '' as wtd,
            '' as mtd,
            '' as ytd 
)

select act_bud as "Region",
            wtd as "Last Week",
            mtd as "MTD",
            ytd as "YTD"
from summary
order by act_bud_order



