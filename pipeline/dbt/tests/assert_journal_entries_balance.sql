-- Cada asiento cuadra: debe = haber, en moneda local y en USD (partida doble). Debe devolver cero filas.
select entity, trans_id, sum(amount_local) as diff_local, sum(amount_usd) as diff_usd
from {{ ref('stg_sap__journal_lines') }}
group by 1, 2
having abs(sum(amount_local)) > 0.01 or abs(sum(amount_usd)) > 0.01
