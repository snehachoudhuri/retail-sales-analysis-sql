let
    Source = RetailIQ_Source,
    Sql = "SELECT sr.return_id, sri.return_item_id, sr.order_id, sr.return_date, o.order_date, sr.return_status, sr.return_reason, sri.order_item_id, oi.product_id, o.customer_id, o.store_id, sri.quantity AS returned_quantity, sri.refund_amount FROM sales_returns sr JOIN sales_return_items sri ON sri.return_id = sr.return_id JOIN order_items oi ON oi.order_item_id = sri.order_item_id JOIN orders o ON o.order_id = sr.order_id",
    Data = Value.NativeQuery(Source, Sql),
    Typed = Table.TransformColumnTypes(Data, {{"return_id", Int64.Type}, {"return_item_id", Int64.Type}, {"order_id", Int64.Type}, {"return_date", type date}, {"order_date", type date}, {"order_item_id", Int64.Type}, {"product_id", Int64.Type}, {"customer_id", Int64.Type}, {"store_id", Int64.Type}, {"returned_quantity", Int64.Type}, {"refund_amount", Currency.Type}})
in Typed