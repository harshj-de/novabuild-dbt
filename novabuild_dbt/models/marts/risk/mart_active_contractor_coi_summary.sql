SELECT
    c.contractor_id,
    c.company_name,
    c.tier,
    COUNT(v.verification_id)                                                        AS coi_checks,
    SUM(CASE WHEN v.verification_result IN ('Non-Compliant', 'Deficient') THEN 1 ELSE 0 END) AS coi_failures
FROM {{ ref('dim_contractors') }} c
JOIN {{ ref('fct_coi_verifications') }} v
    ON c.contractor_id = v.contractor_id
WHERE {{ get_active_contractors('c.tier') }}
GROUP BY c.contractor_id, c.company_name, c.tier