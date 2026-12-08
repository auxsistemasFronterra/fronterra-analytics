-- Un tipo de cambio por entidad, moneda y día, sin huecos (guía, regla 12): fines de semana y festivos toman el último
-- tipo de cambio disponible. Desde la primera tasa de cada moneda hasta hoy (no usa las tasas precargadas a futuro).
with rates as (
    -- una tasa por día y moneda (si SAP trajera dos, se toma la mayor)
    select entity, rate_date, currency, local_currency, max(rate) as rate
    from {{ ref('stg_sap__exchange_rates') }}
    group by 1, 2, 3, 4
),

bounds as (
    select entity, currency, local_currency, min(rate_date) as first_date
    from rates
    group by 1, 2, 3
),

calendar as (
    select b.entity, b.currency, b.local_currency, d.date_day
    from bounds b
    join {{ ref('dim_date') }} d
      on d.date_day between b.first_date and current_date('{{ var("business_timezone") }}')
)

select
    c.entity,
    c.date_day                                          as rate_date,
    c.currency,
    c.local_currency,
    last_value(r.rate ignore nulls) over (
        partition by c.entity, c.currency order by c.date_day
        rows between unbounded preceding and current row)                       as rate,
    r.rate is null                                      as is_carried_forward
from calendar c
left join rates r
  on r.entity = c.entity and r.currency = c.currency and r.rate_date = c.date_day
