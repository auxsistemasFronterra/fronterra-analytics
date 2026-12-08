-- Balanza contra SAP (guía, B.4): el saldo final del último mes de cada cuenta = saldo actual de la cuenta en SAP
-- (OACT.CurrTotal en moneda local, OACT.SysTotal en USD). Debe devolver cero filas.
with last_month as (
    select entity, account_code, closing_balance_local, closing_balance_usd
    from {{ ref('fct_trial_balance') }}
    qualify posting_month = max(posting_month) over (partition by entity)
),

sap as (
{% for e in var('entities') %}
    select '{{ e | upper }}' as entity, acct_code as account_code, curr_total, sys_total
    from {{ source('sap_' ~ e, 'oact') }}
    where postable = 'Y'
    {% if not loop.last %}union all{% endif %}
{% endfor %}
)

select s.entity, s.account_code, s.curr_total, l.closing_balance_local, s.sys_total, l.closing_balance_usd
from sap s
left join last_month l using (entity, account_code)
where abs(coalesce(l.closing_balance_local, 0) - s.curr_total) > 0.01
   or abs(coalesce(l.closing_balance_usd, 0) - s.sys_total) > 0.01
