-- Almacenes (OWHS) de FASA y FGI. En FGI, Envision y Fresh House son los almacenes de fruta en EE.UU. (guía, 11).
{% for e in var('entities') %}
select
    '{{ e | upper }}'                                   as entity,
    {{ entity_key(e, ['whs_code']) }}                    as warehouse_key,
    whs_code                                            as warehouse_code,
    whs_name                                            as warehouse_name,
    country,
    state,
    city,
    inactive = 'Y'                                      as is_inactive,
    locked = 'Y'                                        as is_locked
from {{ source('sap_' ~ e, 'owhs') }}
{% if not loop.last %}union all{% endif %}
{% endfor %}
