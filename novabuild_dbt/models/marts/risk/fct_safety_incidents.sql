{{ config(
    materialized = 'incremental',
    unique_key = 'incident_id',
    incremental_strategy = 'merge',
    on_schema_change = 'sync_all_columns'
) }}

SELECT
    incident_id,
    project_id,
    contractor_id,
    incident_date,
    incident_type,
    severity,
    injured_count,
    lost_days,
    osha_recordable,
    created_at
FROM {{ ref('stg_safety_incidents') }}
{% if is_incremental() %}
WHERE created_at >= (SELECT DATEADD(day, -7, MAX(created_at)) FROM {{ this }})
{% endif %}