-- Tipos de cambio capturados en SAP (ORTT; en FASA los actualiza n8n desde Banxico). rate = unidades de moneda local por
-- 1 unidad de currency (FASA: pesos por dólar). Se descartan tasas en cero o vacías: SAP trae días precargados en 0.
-- Los días sin tasa (fines de semana, festivos) se llenan en int_exchange_rates_daily (regla 12).
{% for e in var('entities') %}
select
    '{{ e | upper }}'                                   as entity,
    {{ sap_date('rate_date') }}                         as rate_date,
    {{ iso_currency('currency', e) }}                   as currency,
    '{{ var("local_currency")[e] }}'                    as local_currency,
    rate
from {{ source('sap_' ~ e, 'ortt') }}
where rate is not null and rate > 0
{% if not loop.last %}union all{% endif %}
{% endfor %}
