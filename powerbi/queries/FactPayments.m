let
    Source = RetailIQ_Source,
    Sql = "SELECT p.payment_id, p.order_id, p.payment_date, p.payment_method, p.payment_status, p.amount, o.customer_id, o.store_id, o.order_date FROM payments p JOIN orders o ON o.order_id = p.order_id",
    Data = Value.NativeQuery(Source, Sql),
    Typed = Table.TransformColumnTypes(Data, {{"payment_id", Int64.Type}, {"order_id", Int64.Type}, {"payment_date", type datetime}, {"amount", Currency.Type}, {"customer_id", Int64.Type}, {"store_id", Int64.Type}, {"order_date", type date}}),
    PaymentDate = Table.AddColumn(Typed, "Payment Date", each Date.From([payment_date]), type date)
in PaymentDate