let
    Source = RetailIQ_Source,
    Data = Source{[Schema="retail_sales", Item="v_customer_rfm"]}[Data],
    Typed = Table.TransformColumnTypes(Data, {{"customer_id", Int64.Type}, {"as_of_date", type date}, {"last_purchase_date", type date}, {"recency_days", Int64.Type}, {"frequency_orders", Int64.Type}, {"monetary_value", Currency.Type}, {"recency_score", Int64.Type}, {"frequency_score", Int64.Type}, {"monetary_score", Int64.Type}})
in Typed