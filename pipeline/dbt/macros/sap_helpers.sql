{#
  Ayudas para los modelos de staging de SAP (FASA y FGI se unen con union all y la columna entity).
#}

{# Columna que puede no existir en una entidad (campos de usuario U_ propios de FASA o FGI): si falta, va NULL del tipo dado. #}
{% macro optional_column(relation, column, data_type='string') -%}
    {%- if execute -%}
        {%- set names = adapter.get_columns_in_relation(relation) | map(attribute='name') | map('lower') | list -%}
        {%- if column | lower in names -%}{{ column }}{%- else -%}cast(null as {{ data_type }}){%- endif -%}
    {%- else -%}
        cast(null as {{ data_type }})
    {%- endif -%}
{%- endmacro %}

{# Llave de texto con la entidad: FASA-123. Los dos SAP repiten números, por eso toda llave lleva la entidad (guía, 4). #}
{% macro entity_key(entity, cols) -%}
    concat('{{ entity | upper }}'{% for c in cols %}, '-', cast({{ c }} as string){% endfor %})
{%- endmacro %}

{# Moneda de SAP a código ISO: SAP usa MXP para pesos; en FGI la moneda local (USD) se llama "$". #}
{% macro iso_currency(column, entity) -%}
    case
        when {{ column }} = 'MXP' then 'MXN'
        when {{ column }} = 'CAN' then 'CAD'
        when {{ column }} = '$' then '{{ var("local_currency")[entity] }}'
        else {{ column }}
    end
{%- endmacro %}

{# Moneda local según la columna entity (FASA -> MXN, FGI -> USD), desde var('local_currency') #}
{% macro local_currency(entity_column) -%}
    case {{ entity_column }}{% for e, cur in var('local_currency').items() %} when '{{ e | upper }}' then '{{ cur }}'{% endfor %} end
{%- endmacro %}

{# Fecha de SAP (TIMESTAMP a medianoche en BigQuery) a DATE #}
{% macro sap_date(column) -%}
    cast({{ column }} as date)
{%- endmacro %}
