{% macro drop_dev_schemas() %}

    {% set prefix = target.schema | trim | upper %}

    {% if not prefix.startswith('DBT_') or prefix == 'DBT_' %}
        {{ exceptions.raise_compiler_error("Refusing to drop: target schema '" ~ prefix ~ "' is not a DBT_<name> dev schema") }}
    {% endif %}

    {{ log("Looking for schemas starting with " ~ prefix, info=True) }}

    {% set find_schemas %}
        SELECT schema_name
        FROM {{ target.database }}.information_schema.schemata
        WHERE STARTSWITH(schema_name, '{{ prefix }}')
    {% endset %}

    {% set results = run_query(find_schemas) %}

    {% if execute %}
        {% for schema in results.columns[0].values() %}
            {{ log("Dropping schema " ~ schema, info=True) }}
            {% do run_query("DROP SCHEMA IF EXISTS " ~ target.database ~ "." ~ schema ~ " CASCADE") %}
        {% endfor %}
    {% endif %}

{% endmacro %}