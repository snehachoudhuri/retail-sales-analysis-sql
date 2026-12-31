let
    Source = RetailIQ_Source,
    Data = Source{[Schema="retail_sales", Item="v_monthly_sales_performance"]}[Data],
    Typed = Table.TransformColumnTypes(Data, {{"sales_month", type date}, {"order_count", Int64.Type}, {"purchasing_customers", Int64.Type}, {"units_sold", Int64.Type}, {"gross_revenue", Currency.Type}, {"discounts", Currency.Type}, {"net_revenue", Currency.Type}, {"cost_of_goods_sold", Currency.Type}, {"gross_profit", Currency.Type}, {"gross_margin_pct", type number}, {"previous_month_revenue", Currency.Type}, {"month_over_month_growth_pct", type number}})
in Typed