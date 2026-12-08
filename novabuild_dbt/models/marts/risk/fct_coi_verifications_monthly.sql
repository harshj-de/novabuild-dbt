{{
    config(
        materialized = 'incremental',
        incremental_strategy = 'microbatch',
        event_time = 'created_at',
        begin = '2021-01-01',
        batch_size = 'month',
        lookback = 1
    )
}}

SELECT
    verification_id,
    contractor_id,
    project_id,
    verification_result,
    created_at
FROM {{ ref('stg_coi_verifications') }}