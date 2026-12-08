{% macro check_business_critical_tests() %}
  {% if execute %}
    {% set missing = [] %}

    {% for node in graph.nodes.values() if node.resource_type == 'model' and 'business_critical' in node.tags %}
      {% set found = [] %}
      {% for t in graph.nodes.values() if t.resource_type == 'test' and node.unique_id in t.depends_on.nodes %}
        {% if t.test_metadata %}
          {% do found.append(t.test_metadata.name) %}
        {% endif %}
      {% endfor %}

      {% for required in ['unique', 'not_null'] %}
        {% if required not in found %}
          {% do missing.append(node.name ~ ' is missing a ' ~ required ~ ' test') %}
        {% endif %}
      {% endfor %}
    {% endfor %}

    {% if missing %}
      {{ exceptions.raise_compiler_error("Governance check failed: " ~ (missing | join('; '))) }}
    {% else %}
      {{ log("Governance check passed: every business_critical model has unique + not_null tests", info=True) }}
    {% endif %}
  {% endif %}
{% endmacro %}