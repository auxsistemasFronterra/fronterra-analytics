-- El libro mayor no pierde renglones al unir con el catálogo: mismas filas e importes que stg_sap__journal_lines.
-- Debe devolver cero filas.
with gl as (
    select entity, count(*) as n, sum(abs(amount_local)) as total from {{ ref('int_general_ledger') }} group by 1
),
jl as (
    select entity, count(*) as n, sum(abs(amount_local)) as total from {{ ref('stg_sap__journal_lines') }} group by 1
)
select jl.entity, jl.n as journal_lines, gl.n as ledger_lines
from jl
left join gl using (entity)
where gl.n is null or gl.n <> jl.n or abs(gl.total - jl.total) > 0.01
