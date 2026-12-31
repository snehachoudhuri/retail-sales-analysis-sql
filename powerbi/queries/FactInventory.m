let
    Source = RetailIQ_Source,
    Data = Source{[Schema="retail_sales", Item="inventory"]}[Data],
    Typed = Table.TransformColumnTypes(Data, {{"store_id", Int64.Type}, {"product_id", Int64.Type}, {"quantity_on_hand", Int64.Type}, {"reorder_level", Int64.Type}, {"last_updated", type datetime}})
in Typed