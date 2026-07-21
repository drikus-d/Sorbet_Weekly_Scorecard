-- Store open logic: opening_date IS NULL treated as open (matches DAX BLANK() <= date = TRUE)
-- FIX: closing_date now checked per-period (CY rows vs CY end_date, PY rows vs PY end_date)
-- This ensures stores closed between PY end and CY end (e.g. Grayston, The Glen) are
-- correctly included in PY aggregations rather than excluded by the CY end_date filter.
-- Store count: revenue-based per period to match PBI visual COUNT DISTINCT behaviour
WITH total_stores AS (
    SELECT
        COUNT(DISTINCT IFF(
            r.payment_date >= TO_DATE('{start_date}') AND r.payment_date <= TO_DATE('{end_date}'),
            c.reporting_center_name, NULL
        )) AS total_current_center,
        COUNT(DISTINCT IFF(
            r.payment_date >= TO_DATE('{start_date_py}') AND r.payment_date <= TO_DATE('{end_date_py}'),
            c.reporting_center_name, NULL
        )) AS total_previous_center
    FROM marts.finance.fact_revenue r
    INNER JOIN marts.common.dim_center c ON c.center_id = r.center_id
    WHERE (
            (
                r.payment_date >= TO_DATE('{start_date}') AND r.payment_date <= TO_DATE('{end_date}')
                AND (c.closing_date IS NULL OR c.closing_date >= TO_DATE('{end_date}'))
            )
            OR
            (
                r.payment_date >= TO_DATE('{start_date_py}') AND r.payment_date <= TO_DATE('{end_date_py}')
                AND (c.closing_date IS NULL OR c.closing_date >= TO_DATE('{end_date_py}'))
            )
          )
      AND c.is_reporting_branch = TRUE
      AND c.center_code IS NOT NULL
      AND (c.opening_date IS NULL OR c.opening_date <= TO_DATE('{end_date}'))
      AND r.is_loyalty_payment = FALSE
      AND ({like_for_like} = 0 OR ({like_for_like} = 1 AND c.is_like_for_like = TRUE))
)
SELECT
    TRIM(i.{item_group}) AS category,
    SUM(IFF(r.payment_date >= TO_DATE('{start_date}') AND r.payment_date <= TO_DATE('{end_date}'), r.revenue, NULL)) AS current_total_revenue,
    SUM(IFF(r.payment_date >= TO_DATE('{start_date_py}') AND r.payment_date <= TO_DATE('{end_date_py}'), r.revenue, NULL)) AS previous_total_revenue,
    SUM(IFF(r.payment_date >= TO_DATE('{start_date}') AND r.payment_date <= TO_DATE('{end_date}'), r.quantity, NULL)) AS current_total_units,
    SUM(IFF(r.payment_date >= TO_DATE('{start_date_py}') AND r.payment_date <= TO_DATE('{end_date_py}'), r.quantity, NULL)) AS previous_total_units,
    COUNT(DISTINCT IFF(r.payment_date >= TO_DATE('{start_date}') AND r.payment_date <= TO_DATE('{end_date}'), c.reporting_center_name, NULL)) AS current_center,
    COUNT(DISTINCT IFF(r.payment_date >= TO_DATE('{start_date_py}') AND r.payment_date <= TO_DATE('{end_date_py}'), c.reporting_center_name, NULL)) AS previous_center,
    (SELECT total_current_center FROM total_stores) AS total_current_center,
    (SELECT total_previous_center FROM total_stores) AS total_previous_center
FROM
    marts.finance.fact_revenue AS r
LEFT JOIN marts.finance.dim_item AS i
    ON i.item_id = r.item_id
INNER JOIN marts.common.dim_center AS c
    ON c.center_id = r.center_id
WHERE
    (
        (
            r.payment_date >= TO_DATE('{start_date}')
            AND r.payment_date <= TO_DATE('{end_date}')
            AND (c.closing_date IS NULL OR c.closing_date >= TO_DATE('{end_date}'))
        )
        OR
        (
            r.payment_date >= TO_DATE('{start_date_py}')
            AND r.payment_date <= TO_DATE('{end_date_py}')
            AND (c.closing_date IS NULL OR c.closing_date >= TO_DATE('{end_date_py}'))
        )
    )
    AND c.is_reporting_branch = TRUE
    AND ({like_for_like} = 0 OR ({like_for_like} = 1 AND c.is_like_for_like = TRUE))
    AND c.center_code IS NOT NULL
    AND (c.opening_date IS NULL OR c.opening_date <= TO_DATE('{end_date}'))
    AND {is_service_filter}
GROUP BY TRIM(i.{item_group});
