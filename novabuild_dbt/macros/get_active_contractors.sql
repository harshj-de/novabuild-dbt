{% macro get_active_contractors(tier_column='tier') %}
    {{ tier_column }} IN ('Preferred', 'Standard')
{% endmacro %}