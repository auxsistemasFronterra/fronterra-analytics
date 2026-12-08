-- Centros de costo / reglas de distribución (OOCR) de FASA y FGI.
{% for e in var('entities') %}
select
    '{{ e | upper }}'                                   as entity,
    ocr_code                                            as cost_center,
    ocr_name                                            as cost_center_name,
    dim_code                                            as dimension,
    active = 'Y'                                        as is_active
from {{ source('sap_' ~ e, 'oocr') }}
{% if not loop.last %}union all{% endif %}
{% endfor %}
