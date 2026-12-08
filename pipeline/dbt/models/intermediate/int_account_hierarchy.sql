-- Catálogo de cuentas con sus niveles 1 a 4 (guía, anexo B.2), con la misma lógica que la vista del partner
-- XBXP_DASHBOARD_EDORESULTADOS: se sube por FatherNum hasta 4 veces y cada nivel toma el nombre del ancestro de ese nivel.
-- El catálogo tiene 5 niveles como máximo (prueba en _intermediate.yml); el nivel 5 es la cuenta misma.
with accounts as (
    select * from {{ ref('stg_sap__accounts') }}
),

tree as (
    select
        a.*,
        p1.account_name as parent_1_name,   -- padre
        p2.account_name as parent_2_name,   -- abuelo
        p3.account_name as parent_3_name,
        p4.account_name as parent_4_name
    from accounts a
    left join accounts p1 on p1.entity = a.entity and p1.account_code = a.parent_account_code
    left join accounts p2 on p2.entity = a.entity and p2.account_code = p1.parent_account_code
    left join accounts p3 on p3.entity = a.entity and p3.account_code = p2.parent_account_code
    left join accounts p4 on p4.entity = a.entity and p4.account_code = p3.parent_account_code
)

select
    entity,
    account_key,
    account_code,
    account_display_code,
    account_name,
    parent_account_code,
    account_level,
    group_mask,
    -- Nombres comunes a FASA y FGI (cuentas de nivel 1 de ambos catálogos); 9 y 10 no se usan
    case group_mask
        when 1 then 'Activo' when 2 then 'Pasivo' when 3 then 'Capital contable' when 4 then 'Ingresos'
        when 5 then 'Costo de ventas' when 6 then 'Gastos' when 7 then 'Financieros'
        when 8 then 'Otros ingresos y egresos' end                        as group_name_es,
    case group_mask
        when 1 then 'Assets' when 2 then 'Liabilities' when 3 then 'Equity' when 4 then 'Revenue'
        when 5 then 'Cost of sales' when 6 then 'Expenses' when 7 then 'Financing'
        when 8 then 'Other revenues and expenses' end                     as group_name_en,
    group_mask between 1 and 3                                            as is_balance_sheet,
    group_mask between 4 and 8                                            as is_income_statement,
    case account_level
        when 1 then account_name when 2 then parent_1_name when 3 then parent_2_name
        when 4 then parent_3_name when 5 then parent_4_name end           as level_1_group,
    case account_level
        when 2 then account_name when 3 then parent_1_name when 4 then parent_2_name
        when 5 then parent_3_name end                                     as level_2_title,
    case account_level
        when 3 then account_name when 4 then parent_1_name when 5 then parent_2_name end
                                                                          as level_3_subtitle,
    case account_level
        when 4 then account_name when 5 then parent_1_name end            as level_4_detail,
    is_postable,
    account_type,
    account_currency,
    is_cash_account,
    sat_grouping_code,
    account_nature
from tree
