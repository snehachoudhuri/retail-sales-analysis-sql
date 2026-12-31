let
    Source = RetailIQ_Source,
    Data = Source{[Schema="retail_sales", Item="v_customer_cohort_retention"]}[Data],
    Typed = Table.TransformColumnTypes(Data, {{"cohort_month", type date}, {"cohort_month_index", Int64.Type}, {"cohort_size", Int64.Type}, {"active_customers", Int64.Type}, {"retention_pct", type number}})
in Typed