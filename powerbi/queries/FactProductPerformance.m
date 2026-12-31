let
    Source = RetailIQ_Source,
    Data = Source{[Schema="retail_sales", Item="v_product_performance"]}[Data],
    Typed = Table.TransformColumnTypes(Data, {{"product_id", Int64.Type}, {"units_sold", Int64.Type}, {"orders_containing_product", Int64.Type}, {"gross_revenue", Currency.Type}, {"discounts", Currency.Type}, {"net_revenue", Currency.Type}, {"cost_of_goods_sold", Currency.Type}, {"gross_profit", Currency.Type}, {"gross_margin_pct", type number}, {"category_revenue_rank", Int64.Type}, {"category_revenue_share_pct", type number}})
in Typed