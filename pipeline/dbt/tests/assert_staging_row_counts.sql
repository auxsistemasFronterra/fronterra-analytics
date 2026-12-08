-- Staging no pierde ni duplica filas: cada modelo tiene las mismas filas que su tabla cruda, por entidad.
-- Debe devolver cero filas.
{% set pairs = [
    ('stg_sap__sales_invoices', 'oinv'),
    ('stg_sap__sales_invoice_lines', 'inv1'),
    ('stg_sap__credit_notes', 'orin'),
    ('stg_sap__credit_note_lines', 'rin1'),
    ('stg_sap__accounts', 'oact'),
    ('stg_sap__journal_lines', 'jdt1'),
    ('stg_sap__business_partners', 'ocrd'),
    ('stg_sap__business_partner_addresses', 'crd1'),
    ('stg_sap__items', 'oitm'),
    ('stg_sap__numbering_series', 'nnm1'),
    ('stg_sap__warehouses', 'owhs'),
    ('stg_sap__projects', 'oprj'),
    ('stg_sap__cost_centers', 'oocr'),
    ('stg_sap__posting_periods', 'ofpr'),
] %}

with counts as (
{% for model, raw in pairs %}
    {% for e in var('entities') %}
    select '{{ model }}' as model, '{{ e | upper }}' as entity,
           (select count(*) from {{ ref(model) }} where entity = '{{ e | upper }}') as staging_rows,
           (select count(*) from {{ source('sap_' ~ e, raw) }}) as raw_rows
    {% if not loop.last %}union all{% endif %}
    {% endfor %}
    {% if not loop.last %}union all{% endif %}
{% endfor %}
)

select * from counts where staging_rows <> raw_rows
