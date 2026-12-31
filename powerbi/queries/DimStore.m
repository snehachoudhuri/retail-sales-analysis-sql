let
    Source = RetailIQ_Source,
    Data = Source{[Schema="retail_sales", Item="stores"]}[Data],
    Typed = Table.TransformColumnTypes(Data, {{"store_id", Int64.Type}, {"opened_on", type date}, {"is_active", type logical}})
in Typed