let
    Source = RetailIQ_Source,
    Data = Source{[Schema="retail_sales", Item="v_store_performance"]}[Data],
    Typed = Table.TransformColumnTypes(Data, {{"store_id", Int64.Type}, {"completed_or_open_orders", Int64.Type}, {"purchasing_customers", Int64.Type}, {"units_sold", Int64.Type}, {"net_revenue", Currency.Type}, {"cost_of_goods_sold", Currency.Type}, {"gross_profit", Currency.Type}, {"gross_margin_pct", type number}})
in Typed