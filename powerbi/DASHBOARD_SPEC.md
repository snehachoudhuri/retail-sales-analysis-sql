# RetailIQ Dashboard Blueprint

Design: 16:9 widescreen, light #F5F7FA background, white visual surfaces, navy #162235 text, teal #18A999 primary accent, amber #FF9F1C comparison accent. INR currency (₹). Footer: “RetailIQ | Synthetic dataset | 2024–2025”.

## Page 1 — Executive Overview
KPI cards: Net Revenue, Gross Profit, Gross Margin %, Orders, Customers, Average Order Value. Monthly revenue line with MoM tooltip; revenue by store; revenue by category; top five products. Slicers: date, store, category.

## Page 2 — Product & Store Performance
Category-to-product matrix with units, net revenue, gross profit and margin; top-10 products; product revenue-versus-margin scatter (bubble size = units); store/channel comparison table.

## Page 3 — Customer Intelligence
Cards: customers, Champions, high inactivity-risk customers, average recency. RFM segment donut and average-spend bar; cohort retention heatmap (cohort month × cohort month index); customer details with segment, recency, frequency, monetary and inactivity explanation. Label inactivity as rule-based risk, not predicted churn.

## Page 4 — Returns & Inventory
Cards: accepted/refunded returned units, return rate, refunds and low-stock store/product pairs. Returned units by reason; refund trends by return month; stock by store/category; low-stock table; payment mix with payment success tooltip.

## Table grain
FactSales = one row/order item; FactReturns = one returned order item; FactPayments = one payment/order; FactInventory = one store/product pair; CustomerRFM, CustomerInactivityRisk, CustomerPurchaseIntervals = one row/customer; FactMonthlySales = one row/month; FactProductPerformance = one row/product; FactStorePerformance = one row/store; CohortRetention = one cohort/month-index row.