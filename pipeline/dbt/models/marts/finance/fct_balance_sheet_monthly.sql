-- Balance general mensual (guía, 8.1 y anexo B.3): saldo acumulado al cierre de cada mes de las cuentas de los grupos
-- 1 a 3 (activo, pasivo, capital), más dos renglones de capital con el resultado que todavía no se ha cerrado contra
-- capital: el del ejercicio en curso (enero a mes, año calendario = ejercicio fiscal en ambas empresas según OFPR) y el de
-- ejercicios anteriores sin asiento de cierre. Así activo = pasivo + capital (prueba assert_balance_sheet_balances).
-- balance_* con signo debe - haber; presentation_* con activo, pasivo y capital positivos.
-- USD: suma de los importes en moneda de sistema de cada asiento (tipo de cambio del día), no conversión al tipo de cierre;
-- el método de conversión para el consolidado lo define Finanzas (guía, 8.1).
with tb as (
    select * from {{ ref('fct_trial_balance') }}
),

accounts as (
    select
        entity, posting_month, 'account' as line_type,
        account_code, account_display_code, account_name,
        group_mask, group_name_es, group_name_en,
        level_1_group, level_2_title, level_3_subtitle, level_4_detail,
        local_currency,
        closing_balance_local as balance_local,
        closing_balance_usd   as balance_usd
    from tb
    where is_balance_sheet
),

results as (
    select
        entity, posting_month, local_currency,
        sum(closing_balance_local) as unclosed_local,
        sum(sum(net_change_local)) over (partition by entity, extract(year from posting_month) order by posting_month)
                                   as current_year_local,
        sum(closing_balance_usd)   as unclosed_usd,
        sum(sum(net_change_usd)) over (partition by entity, extract(year from posting_month) order by posting_month)
                                   as current_year_usd
    from tb
    where is_income_statement
    group by entity, posting_month, local_currency
),

result_lines as (
    select
        entity, posting_month, 'current_year_result' as line_type,
        cast(null as string) as account_code, cast(null as string) as account_display_code,
        'Resultado del ejercicio / Current year result' as account_name,
        3 as group_mask, 'Capital contable' as group_name_es, 'Equity' as group_name_en,
        'Capital contable' as level_1_group, 'Resultado del ejercicio' as level_2_title,
        cast(null as string) as level_3_subtitle, cast(null as string) as level_4_detail,
        local_currency,
        current_year_local as balance_local,
        current_year_usd   as balance_usd
    from results
    union all
    select
        entity, posting_month, 'prior_years_result',
        null, null,
        'Resultados de ejercicios anteriores sin cerrar / Prior years unclosed result',
        3, 'Capital contable', 'Equity',
        'Capital contable', 'Resultado del ejercicio', null, null,
        local_currency,
        unclosed_local - current_year_local,
        unclosed_usd - current_year_usd
    from results
)

select
    concat(entity, '|', coalesce(account_code, line_type), '|', cast(posting_month as string)) as balance_sheet_key,
    *,
    case when group_mask = 1 then balance_local else -balance_local end as presentation_local,
    case when group_mask = 1 then balance_usd else -balance_usd end     as presentation_usd
from (
    select * from accounts
    union all
    select * from result_lines
)
