-- Artículos (OITM + grupo OITB) de FASA y FGI. Los códigos de artículo son idénticos en ambas (guía, 9).
-- Ojo (regla 16): el peso en la descripción del producto terminado no es confiable; los kilos salen de la fruta consumida.
{% for e in var('entities') %}
select
    '{{ e | upper }}'                                   as entity,
    {{ entity_key(e, ['i.item_code']) }}                 as item_key,
    i.item_code,
    i.item_name,
    i.frgn_name                                         as foreign_name,
    i.itms_grp_cod                                      as item_group_code,
    g.itms_grp_nam                                      as item_group_name,
    i.invnt_item = 'Y'                                  as is_inventory_item,
    i.sell_item = 'Y'                                   as is_sales_item,
    i.prchse_item = 'Y'                                 as is_purchase_item,
    i.man_btch_num = 'Y'                                as is_batch_managed,
    i.invntry_uom                                       as inventory_uom,
    i.sal_unit_msr                                      as sales_uom,
    i.num_in_sale                                       as inventory_units_per_sales_uom,
    i.buy_unit_msr                                      as purchase_uom,
    i.num_in_buy                                        as inventory_units_per_purchase_uom,
    i.s_weight1                                         as sales_weight,
    i.frozen_for = 'Y'                                  as is_frozen,
    i.avg_price                                         as avg_cost_local,
    '{{ var("local_currency")[e] }}'                    as local_currency,
    {{ sap_date('i.create_date') }}                     as created_date,
    {{ sap_date('i.update_date') }}                     as updated_date
from {{ source('sap_' ~ e, 'oitm') }} i
left join {{ source('sap_' ~ e, 'oitb') }} g on g.itms_grp_cod = i.itms_grp_cod
{% if not loop.last %}union all{% endif %}
{% endfor %}
