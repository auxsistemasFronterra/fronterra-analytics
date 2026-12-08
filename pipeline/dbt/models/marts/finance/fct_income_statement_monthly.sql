-- Estado de resultados mensual por entidad y cuenta (guía, 8.1 y anexo B.3). Misma lógica que la vista del partner
-- XBXP_DASHBOARD_EDORESULTADOS (FASA): cuentas afectables de los grupos 4 a 8, sin asientos de cierre de ejercicio
-- (trans_type -3). Signo de presentación: haber - debe (ingresos positivos, costos y gastos negativos), en moneda local
-- y en USD. Solo cuentas y meses con movimiento. Se cuadra contra la vista con pipeline/check_financials.py.
select
    concat(entity, '|', account_code, '|', cast(posting_month as string))  as income_statement_key,
    entity,
    posting_month,
    account_code,
    any_value(account_display_code)  as account_display_code,
    any_value(account_name)          as account_name,
    any_value(group_mask)            as group_mask,
    any_value(group_name_es)         as group_name_es,
    any_value(group_name_en)         as group_name_en,
    any_value(level_1_group)         as level_1_group,
    any_value(level_2_title)         as level_2_title,
    any_value(level_3_subtitle)      as level_3_subtitle,
    any_value(level_4_detail)        as level_4_detail,
    any_value(local_currency)        as local_currency,
    -sum(amount_local)               as amount_local,
    -sum(amount_usd)                 as amount_usd
from {{ ref('int_general_ledger') }}
where is_income_statement
  and not is_year_end_closing
group by entity, posting_month, account_code
