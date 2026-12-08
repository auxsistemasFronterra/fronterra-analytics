-- Libro mayor (guía, anexo B.2): cada renglón de asiento con su cuenta, niveles del catálogo y mes contable.
-- Todas las cuentas con movimientos son afectables (comprobado); el inner join no pierde renglones
-- (prueba assert_general_ledger_complete).
select
    j.entity,
    j.journal_line_key,
    j.journal_entry_key,
    j.trans_id,
    j.line_id,
    j.trans_type,
    j.is_year_end_closing,
    j.posting_date,
    date_trunc(j.posting_date, month)                   as posting_month,
    j.account_code,
    a.account_name,
    a.account_display_code,
    a.group_mask,
    a.group_name_es,
    a.group_name_en,
    a.is_balance_sheet,
    a.is_income_statement,
    a.level_1_group,
    a.level_2_title,
    a.level_3_subtitle,
    a.level_4_detail,
    j.short_name,
    j.has_business_partner,
    j.project_code,
    j.cost_center,
    j.line_memo,
    j.local_currency,
    j.debit_local,
    j.credit_local,
    j.amount_local,
    j.debit_usd,
    j.credit_usd,
    j.amount_usd
from {{ ref('stg_sap__journal_lines') }} j
join {{ ref('int_account_hierarchy') }} a
  on a.entity = j.entity and a.account_code = j.account_code
