SELECT
    contractor_id,
    company_name,
    trade,
    state,
    tier,
    emr
FROM {{ ref('dim_contractors') }}
WHERE {{ get_active_contractors() }}