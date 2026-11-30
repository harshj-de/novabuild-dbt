WITH unioned AS (
    {{ dbt_utils.union_relations(
        relations=[source('novabuild', 'claims'), source('novabuild', 'claims_archive')]
    ) }}
)
SELECT
    {{ dbt_utils.generate_surrogate_key(['_dbt_source_relation', 'claim_id']) }} AS claim_sk,
    _dbt_source_relation                    AS source_table,
    claim_id,
    project_id,
    TRY_TO_DATE(loss_date)                  AS loss_date,
    status                                  AS claim_status,
    incurred_loss::NUMBER(15,2)             AS incurred_loss
FROM unioned