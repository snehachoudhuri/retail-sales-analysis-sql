let
    Source = RetailIQ_Source,
    Data = Source{[Schema="retail_sales", Item="v_order_line_profitability"]}[Data],
    Filtered = Table.SelectRows(Data, each [order_status] <> "Cancelled"),
    Typed = Table.TransformColumnTypes(Filtered, {{"order_date", type date}, {"order_id", Int64.Type}, {"order_item_id", Int64.Type}, {"customer_id", Int64.Type}, {"store_id", Int64.Type}, {"product_id", Int64.Type}, {"quantity", Int64.Type}, {"unit_price", Currency.Type}, {"gross_sales", Currency.Type}, {"discount_amount", Currency.Type}, {"net_sales", Currency.Type}, {"unit_cost", Currency.Type}, {"total_cost", Currency.Type}, {"gross_profit", Currency.Type}, {"gross_margin_pct", type number}})
in Typed