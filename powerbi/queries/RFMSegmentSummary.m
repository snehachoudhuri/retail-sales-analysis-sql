let
    Source = RetailIQ_Source,
    Data = Source{[Schema="retail_sales", Item="v_rfm_segment_summary"]}[Data],
    Typed = Table.TransformColumnTypes(Data, {{"customer_count", Int64.Type}, {"customer_share_pct", type number}, {"average_recency_days", type number}, {"average_orders_per_customer", type number}, {"average_historical_spend", Currency.Type}, {"segment_historical_revenue", Currency.Type}})
in Typed