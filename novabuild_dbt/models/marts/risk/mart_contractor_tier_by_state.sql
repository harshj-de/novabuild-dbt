SELECT
    state,
    {{ dbt_utils.pivot('tier', dbt_utils.get_column_values(ref('dim_contractors'), 'tier')) }}
FROM {{ ref('dim_contractors') }}
GROUP BY state