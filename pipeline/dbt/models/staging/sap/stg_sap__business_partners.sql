-- Socios de negocio (OCRD + grupo OCRG) de FASA y FGI. Sin teléfonos ni correos: no hacen falta para el análisis.
-- is_intercompany sale de la tabla de referencia ref_intercompany_partners (seed).
{% for e in var('entities') %}
select
    '{{ e | upper }}'                                   as entity,
    {{ entity_key(e, ['c.card_code']) }}                 as business_partner_key,
    c.card_code,
    c.card_name,
    c.card_f_name                                       as foreign_name,
    c.card_type,                                        -- C cliente, S proveedor, L prospecto
    case c.card_type when 'C' then 'customer' when 'S' then 'vendor' when 'L' then 'lead' end      as card_type_en,
    case c.card_type when 'C' then 'cliente' when 'S' then 'proveedor' when 'L' then 'prospecto' end as card_type_es,
    c.group_code,
    g.group_name,
    {{ iso_currency('c.currency', e) }}                 as currency,
    c.lic_trad_num                                      as tax_id,
    c.country,
    c.city,
    c.frozen_for = 'Y'                                  as is_frozen,
    c.balance                                           as balance_local,
    '{{ var("local_currency")[e] }}'                    as local_currency,
    i.card_code is not null                             as is_intercompany,
    i.counterpart_entity                                as intercompany_entity,
    {{ sap_date('c.create_date') }}                     as created_date,
    {{ sap_date('c.update_date') }}                     as updated_date
from {{ source('sap_' ~ e, 'ocrd') }} c
left join {{ source('sap_' ~ e, 'ocrg') }} g on g.group_code = c.group_code
left join {{ ref('ref_intercompany_partners') }} i on i.entity = '{{ e | upper }}' and i.card_code = c.card_code
{% if not loop.last %}union all{% endif %}
{% endfor %}
