let
    Source = RetailIQ_Source,
    Data = Source{[Schema="retail_sales", Item="products"]}[Data],
    Typed = Table.TransformColumnTypes(Data, {{"product_id", Int64.Type}, {"price", Currency.Type}})
in Typed