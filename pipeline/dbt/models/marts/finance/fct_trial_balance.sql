-- Balanza de comprobación mensual (guía, 8.1 y anexo B): por entidad, cuenta afectable y mes, saldo inicial, cargos,
-- abonos y saldo final, en moneda local y en USD. Signo debe - haber (activo positivo; pasivo, capital e ingresos negativos).
-- Saldos acumulados desde el primer asiento de cada empresa en SAP (FASA dic-2025, FGI may-2026): la historia de JDT1
-- está completa (la suma de todos los renglones de cada cuenta = OACT.CurrTotal), así que no hacen falta saldos
-- iniciales externos. Prueba assert_trial_balance_matches_sap. Incluye asientos de cierre de ejercicio.
with ledger as (
    select * from {{ ref('int_general_ledger') }}
),

entity_months as (
    -- Del primer mes con asientos de cada entidad al mes actual (o al último con asientos, si hay posteriores)
    select l.entity, d.month_start as posting_month
    from (
        select entity, min(posting_month) as first_month,
               greatest(max(posting_month), date_trunc(current_date('{{ var("business_timezone") }}'), month)) as last_month
        from ledger
        group by 1
    ) l
    join (select distinct month_start from {{ ref('dim_date') }}) d
      on d.month_start between l.first_month and l.last_month
),

accounts as (
    select * from {{ ref('int_account_hierarchy') }} where is_postable
),

movements as (
    select
        entity, account_code, posting_month,
        sum(debit_local)  as debit_local,
        sum(credit_local) as credit_local,
        sum(amount_local) as net_local,
        sum(debit_usd)    as debit_usd,
        sum(credit_usd)   as credit_usd,
        sum(amount_usd)   as net_usd
    from ledger
    group by 1, 2, 3
),

grid as (
    select
        a.entity, a.account_code, m.posting_month,
        coalesce(mv.debit_local, 0)  as debit_local,
        coalesce(mv.credit_local, 0) as credit_local,
        coalesce(mv.net_local, 0)    as net_local,
        coalesce(mv.debit_usd, 0)    as debit_usd,
        coalesce(mv.credit_usd, 0)   as credit_usd,
        coalesce(mv.net_usd, 0)      as net_usd
    from accounts a
    join entity_months m on m.entity = a.entity
    left join movements mv
      on mv.entity = a.entity and mv.account_code = a.account_code and mv.posting_month = m.posting_month
),

balances as (
    select
        *,
        sum(net_local) over (partition by entity, account_code order by posting_month) as closing_local,
        sum(net_usd)   over (partition by entity, account_code order by posting_month) as closing_usd
    from grid
)

select
    concat(b.entity, '|', b.account_code, '|', cast(b.posting_month as string))  as trial_balance_key,
    b.entity,
    b.posting_month,
    b.account_code,
    a.account_display_code,
    a.account_name,
    a.group_mask,
    a.group_name_es,
    a.group_name_en,
    a.is_balance_sheet,
    a.is_income_statement,
    a.level_1_group,
    a.level_2_title,
    a.level_3_subtitle,
    a.level_4_detail,
    {{ local_currency('b.entity') }}      as local_currency,
    b.closing_local - b.net_local         as opening_balance_local,
    b.debit_local,
    b.credit_local,
    b.net_local                           as net_change_local,
    b.closing_local                       as closing_balance_local,
    b.closing_usd - b.net_usd             as opening_balance_usd,
    b.debit_usd,
    b.credit_usd,
    b.net_usd                             as net_change_usd,
    b.closing_usd                         as closing_balance_usd
from balances b
join accounts a on a.entity = b.entity and a.account_code = b.account_code
