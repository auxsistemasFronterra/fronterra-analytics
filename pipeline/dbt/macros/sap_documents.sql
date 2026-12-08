{#
  Encabezados y líneas de documentos de marketing de SAP (facturas, notas de crédito, y después compras, pedidos y
  entregas): misma estructura en OINV/ORIN/OPCH... y en INV1/RIN1/PCH1... Se usan desde los modelos stg_sap__*.
  Importes: *_local en la moneda local de la entidad (MXN en FASA, USD en FGI), *_usd en moneda de sistema (USD),
  *_fc en la moneda del documento si es extranjera. Las canceladas se conservan marcadas (is_canceled): la cancelación
  en SAP deja el original con CANCELED = 'Y' y crea un documento espejo con CANCELED = 'C'; ninguno de los dos cuenta.
#}

{% macro stg_document_header(header_table, address_table=none) %}
{% for e in var('entities') %}
{%- set src = source('sap_' ~ e, header_table) %}
select
    '{{ e | upper }}'                                       as entity,
    {{ entity_key(e, ['h.doc_entry']) }}                     as document_key,
    h.doc_entry,
    h.doc_num,
    h.series,
    h.doc_type                                              as document_type,      -- I artículos, S servicios
    h.doc_status                                            as document_status,    -- O abierto, C cerrado
    h.canceled                                              as canceled_flag,      -- N, Y (cancelado), C (documento de cancelación)
    h.canceled in ('Y', 'C')                                as is_canceled,
    {{ sap_date('h.doc_date') }}                            as posting_date,
    {{ sap_date('h.doc_due_date') }}                        as due_date,
    {{ sap_date('h.tax_date') }}                            as document_date,
    h.card_code,
    h.card_name,
    h.num_at_card                                           as partner_reference,
    {{ iso_currency('h.doc_cur', e) }}                      as document_currency,
    h.doc_rate                                              as document_rate,
    h.sys_rate                                              as system_rate,
    '{{ var("local_currency")[e] }}'                        as local_currency,
    h.doc_total                                             as total_local,
    h.doc_total_fc                                          as total_fc,
    h.doc_total_sy                                          as total_usd,
    h.vat_sum                                               as tax_local,
    h.vat_sum_sy                                            as tax_usd,
    h.disc_sum                                              as discount_local,
    h.paid_to_date                                          as paid_local,
    h.paid_sys                                              as paid_usd,
    h.trans_id,
    h.project                                               as project_code,
    h.slp_code                                              as sales_employee_code,
    h.ship_to_code,
    h.comments,
    {{ optional_column(src, 'u_folio_fronterra') }}         as folio_fronterra,
    {{ optional_column(src, 'u_num_lote') }}                as lot_number_raw,
    {{ optional_column(src, 'u_territorio') }}              as territory,
    {{ optional_column(src, 'u_ship_date', 'timestamp') }}  as ship_date_raw,
    {% if address_table %}
    a.country_s                                             as ship_to_country,
    a.country_b                                             as bill_to_country,
    {% endif %}
    {{ sap_date('h.create_date') }}                         as created_date,
    {{ sap_date('h.update_date') }}                         as updated_date
from {{ src }} h
{% if address_table %}
left join {{ source('sap_' ~ e, address_table) }} a on a.doc_entry = h.doc_entry
{% endif %}
{% if not loop.last %}union all{% endif %}
{% endfor %}
{% endmacro %}


{% macro stg_document_lines(line_table) %}
{% for e in var('entities') %}
select
    '{{ e | upper }}'                                       as entity,
    {{ entity_key(e, ['l.doc_entry', 'l.line_num']) }}       as document_line_key,
    {{ entity_key(e, ['l.doc_entry']) }}                     as document_key,
    l.doc_entry,
    l.line_num,
    l.vis_order                                             as line_order,
    l.line_status,
    {{ sap_date('l.doc_date') }}                            as posting_date,
    l.item_code,
    l.dscription                                            as item_description,
    l.quantity,
    l.unit_msr                                              as unit_of_measure,
    l.num_per_msr                                           as units_per_measure,
    l.inv_qty                                               as inventory_quantity,
    l.price,
    {{ iso_currency('l.currency', e) }}                     as price_currency,
    l.rate                                                  as line_rate,
    l.disc_prcnt                                            as discount_percent,
    '{{ var("local_currency")[e] }}'                        as local_currency,
    l.line_total                                            as line_total_local,   -- sin IVA, después de descuento
    l.total_frgn                                            as line_total_fc,
    l.total_sum_sy                                          as line_total_usd,
    l.vat_sum                                               as tax_local,
    l.vat_sum_sy                                            as tax_usd,
    l.grss_profit                                           as gross_profit_local, -- utilidad que calcula SAP (precio - costo de inventario)
    l.grss_prof_sc                                          as gross_profit_usd,
    l.stock_price                                           as stock_unit_cost_local,
    l.whs_code                                              as warehouse_code,
    l.acct_code                                             as account_code,
    l.cogs_acct                                             as cogs_account_code,
    l.project                                               as project_code,
    l.ocr_code                                              as cost_center,
    l.base_type,
    l.base_entry,
    l.base_line,
    l.free_txt                                              as free_text
from {{ source('sap_' ~ e, line_table) }} l
{% if not loop.last %}union all{% endif %}
{% endfor %}
{% endmacro %}
