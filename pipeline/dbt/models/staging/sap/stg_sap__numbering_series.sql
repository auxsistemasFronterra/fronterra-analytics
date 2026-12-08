-- Series de numeración (NNM1) de FASA y FGI. Sirve para la regla FACL de fletes y aduanas (guía, 7): DocNum se repite
-- entre series, así que una factura se identifica por serie + número.
{% for e in var('entities') %}
select
    '{{ e | upper }}'                                   as entity,
    object_code,                                        -- tipo de documento de SAP (13 factura, 18 factura de proveedor...)
    series,
    series_name,
    doc_sub_type                                        as document_subtype,
    begin_str                                           as prefix,
    end_str                                             as suffix,
    remark,
    locked = 'Y'                                        as is_locked
from {{ source('sap_' ~ e, 'nnm1') }}
{% if not loop.last %}union all{% endif %}
{% endfor %}
