-- Proyectos (OPRJ) de FASA y FGI.
{% for e in var('entities') %}
select
    '{{ e | upper }}'                                   as entity,
    prj_code                                            as project_code,
    prj_name                                            as project_name,
    {{ sap_date('valid_from') }}                        as valid_from,
    {{ sap_date('valid_to') }}                          as valid_to,
    active = 'Y'                                        as is_active
from {{ source('sap_' ~ e, 'oprj') }}
{% if not loop.last %}union all{% endif %}
{% endfor %}
