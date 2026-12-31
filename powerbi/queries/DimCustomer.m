let
    Source = RetailIQ_Source,
    Data = Source{[Schema="retail_sales", Item="customers"]}[Data],
    Typed = Table.TransformColumnTypes(Data, {{"customer_id", Int64.Type}, {"signup_date", type date}})
in Typed