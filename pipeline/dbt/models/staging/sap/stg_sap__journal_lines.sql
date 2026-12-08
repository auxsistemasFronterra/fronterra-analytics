-- Renglones de asientos contables (JDT1 + encabezado OJDT) de FASA y FGI (guía, anexo B.3 y notas de A7).
-- Signo: amount_* = debe - haber. El estado de resultados usa el signo de presentación (haber - debe) en marts.
{% for e in var('entities') %}
select
    '{{ e | upper }}'                                   as entity,
    {{ entity_key(e, ['l.trans_id', 'l.line_id']) }}     as journal_line_key,
    {{ entity_key(e, ['l.trans_id']) }}                  as journal_entry_key,
    l.trans_id,
    l.line_id,
    h.number                                            as journal_number,
    h.trans_type,                                       -- tipo de documento origen (13 factura, 14 NC, 18 factura proveedor, 30 asiento manual, -3 cierre...)
    h.trans_type = '-3'                                 as is_year_end_closing,  -- trans_type llega como texto
    h.base_ref,
    l.created_by                                        as source_doc_entry,
    l.account                                           as account_code,
    l.short_name,                                       -- socio de negocio, o la misma cuenta si no hay socio
    l.short_name <> l.account                           as has_business_partner,
    l.contra_act                                        as contra_account_code,
    {{ sap_date('l.ref_date') }}                        as posting_date,
    {{ sap_date('l.due_date') }}                        as due_date,
    {{ sap_date('l.tax_date') }}                        as document_date,
    h.memo                                              as journal_memo,
    l.line_memo,
    l.ref1,
    l.ref2,
    h.ref3,
    l.project                                           as project_code,
    l.profit_code                                       as cost_center,
    '{{ var("local_currency")[e] }}'                    as local_currency,
    l.debit                                             as debit_local,
    l.credit                                            as credit_local,
    l.debit - l.credit                                  as amount_local,   -- MXN en FASA, USD en FGI
    l.sys_deb                                           as debit_usd,
    l.sys_cred                                          as credit_usd,
    l.sys_deb - l.sys_cred                              as amount_usd,     -- moneda de sistema (USD)
    {{ iso_currency('l.fc_currency', e) }}              as fc_currency,
    l.fc_debit - l.fc_credit                            as amount_fc,
    h.storno_to_tr                                      as reverses_trans_id,
    {{ sap_date('h.update_date') }}                     as updated_date
from {{ source('sap_' ~ e, 'jdt1') }} l
join {{ source('sap_' ~ e, 'ojdt') }} h on h.trans_id = l.trans_id
{% if not loop.last %}union all{% endif %}
{% endfor %}
