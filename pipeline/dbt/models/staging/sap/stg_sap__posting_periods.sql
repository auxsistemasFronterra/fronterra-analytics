-- Periodos contables (OFPR) de FASA y FGI: dan el inicio del ejercicio fiscal para el balance (guía, anexo B).
{% for e in var('entities') %}
select
    '{{ e | upper }}'                                   as entity,
    abs_entry                                           as period_id,
    code                                                as period_code,
    name                                                as period_name,
    category                                            as fiscal_year,
    indicator,
    {{ sap_date('f_ref_date') }}                        as period_start,
    {{ sap_date('t_ref_date') }}                        as period_end,
    period_stat                                         as period_status   -- N abierto, Y cerrado, C cerrado salvo ventas
from {{ source('sap_' ~ e, 'ofpr') }}
{% if not loop.last %}union all{% endif %}
{% endfor %}
