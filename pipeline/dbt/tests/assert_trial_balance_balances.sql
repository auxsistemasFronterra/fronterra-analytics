-- La balanza cuadra cada mes (partida doble): cargos = abonos y la suma de saldos finales es cero, en local y en USD.
-- Debe devolver cero filas.
select
    entity,
    posting_month,
    sum(debit_local) - sum(credit_local) as diff_movements_local,
    sum(closing_balance_local)           as diff_closing_local,
    sum(debit_usd) - sum(credit_usd)     as diff_movements_usd,
    sum(closing_balance_usd)             as diff_closing_usd
from {{ ref('fct_trial_balance') }}
group by 1, 2
having abs(sum(debit_local) - sum(credit_local)) > 0.01
    or abs(sum(closing_balance_local)) > 0.01
    or abs(sum(debit_usd) - sum(credit_usd)) > 0.01
    or abs(sum(closing_balance_usd)) > 0.01
