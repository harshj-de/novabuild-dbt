SELECT *
FROM {{ ref('int_contractor_risk_features') }}
WHERE {{ get_active_contractors() }}
