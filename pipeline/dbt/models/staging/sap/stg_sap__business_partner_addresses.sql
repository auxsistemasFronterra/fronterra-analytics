-- Direcciones de socios de negocio (CRD1) de FASA y FGI: sirven para el país de envío (guía, 14.1).
{% for e in var('entities') %}
select
    '{{ e | upper }}'                                   as entity,
    {{ entity_key(e, ['card_code']) }}                   as business_partner_key,
    card_code,
    address                                             as address_name,
    adres_type                                          as address_type,   -- B facturar a, S enviar a
    line_num,
    country,
    state,
    city,
    zip_code
from {{ source('sap_' ~ e, 'crd1') }}
{% if not loop.last %}union all{% endif %}
{% endfor %}
