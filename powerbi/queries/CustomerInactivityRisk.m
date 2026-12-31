let
    Source = RetailIQ_Source,
    Data = Source{[Schema="retail_sales", Item="v_customer_inactivity_risk"]}[Data],
    Typed = Table.TransformColumnTypes(Data, {{"customer_id", Int64.Type}, {"last_purchase_date", type date}, {"recency_days", Int64.Type}, {"frequency_orders", Int64.Type}, {"monetary_value", Currency.Type}})
in Typed