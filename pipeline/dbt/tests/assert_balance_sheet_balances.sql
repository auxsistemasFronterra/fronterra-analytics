-- Cuadre del balance (guía, B.4): por entidad y mes, activo + pasivo + capital + resultados sin cerrar = 0
-- (signo debe - haber), en local y en USD. Debe devolver cero filas.
select entity, posting_month, sum(balance_local) as difference_local, sum(balance_usd) as difference_usd
from {{ ref('fct_balance_sheet_monthly') }}
group by 1, 2
having abs(sum(balance_local)) > 0.01 or abs(sum(balance_usd)) > 0.01
