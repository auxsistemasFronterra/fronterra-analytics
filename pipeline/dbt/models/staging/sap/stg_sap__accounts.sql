-- Catálogo de cuentas (OACT) de FASA y FGI (guía, anexo B.2). Los catálogos son distintos entre entidades: para el
-- consolidado se mapean con ref_account_mapping (Finanzas).
{% for e in var('entities') %}
{%- set src = source('sap_' ~ e, 'oact') %}
select
    '{{ e | upper }}'                                   as entity,
    {{ entity_key(e, ['acct_code']) }}                   as account_key,
    acct_code                                           as account_code,
    format_code                                         as account_display_code,
    acct_name                                           as account_name,
    father_num                                          as parent_account_code,
    levels                                              as account_level,
    group_mask,                                         -- 1 activo, 2 pasivo, 3 capital, 4 ingresos, 5 costos, 6-8 gastos y otros
    postable = 'Y'                                      as is_postable,
    act_type                                            as account_type,
    {{ iso_currency('act_curr', e) }}                   as account_currency,
    frozen_for = 'Y'                                    as is_frozen,
    finanse = 'Y'                                       as is_cash_account,
    {{ optional_column(src, 'u_cod_agrup') }}           as sat_grouping_code,
    {{ optional_column(src, 'u_cod_agrup_nivel') }}     as sat_grouping_level,
    {{ optional_column(src, 'u_natur') }}               as account_nature
from {{ src }}
{% if not loop.last %}union all{% endif %}
{% endfor %}
