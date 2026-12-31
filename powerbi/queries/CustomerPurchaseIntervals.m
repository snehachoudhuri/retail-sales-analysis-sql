let
    Source = RetailIQ_Source,
    Data = Source{[Schema="retail_sales", Item="v_customer_purchase_intervals"]}[Data],
    Typed = Table.TransformColumnTypes(Data, {{"customer_id", Int64.Type}, {"eligible_order_count", Int64.Type}, {"purchase_interval_count", Int64.Type}, {"average_days_between_orders", type number}, {"shortest_days_between_orders", Int64.Type}, {"longest_days_between_orders", Int64.Type}})
in Typed