-- ============================================================
-- RetailIQ | Phase 3: Advanced Analytics Validation
-- Run after Phase 2 generation and 05_advanced_sales_analytics.sql.
-- ============================================================

USE retail_sales;

DROP PROCEDURE IF EXISTS assert_retailiq_phase3;
DELIMITER $$
CREATE PROCEDURE assert_retailiq_phase3()
BEGIN
    DECLARE object_count BIGINT DEFAULT 0;
    DECLARE issue_count BIGINT DEFAULT 0;

    -- All six analytical views must exist.
    SELECT COUNT(*) INTO object_count
    FROM information_schema.views
    WHERE table_schema = DATABASE()
      AND table_name IN (
          'v_order_line_profitability',
          'v_monthly_sales_performance',
          'v_product_performance',
          'v_customer_value',
          'v_store_performance',
          'v_return_category_metrics'
      );

    IF object_count <> 6 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 3 failed: one or more analytical views are missing';
    END IF;

    -- Every order item must be represented exactly once in the
    -- order-line profitability view.
    SELECT ABS(
        (SELECT COUNT(*) FROM order_items)
        - (SELECT COUNT(*) FROM v_order_line_profitability)
    ) INTO issue_count;

    IF issue_count <> 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 3 failed: order-line profitability view row count mismatch';
    END IF;

    -- The monthly analytics view must contain multiple periods.
    SELECT COUNT(*) INTO object_count
    FROM v_monthly_sales_performance;

    IF object_count < 12 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 3 failed: expected at least 12 monthly periods';
    END IF;

    -- Monthly net revenue must reconcile to eligible order lines.
    SELECT COUNT(*) INTO issue_count
    FROM (
        SELECT SUM(net_revenue) AS view_revenue
        FROM v_monthly_sales_performance
    ) monthly
    CROSS JOIN (
        SELECT SUM(net_sales) AS line_revenue
        FROM v_order_line_profitability
        WHERE order_status <> 'Cancelled'
    ) line_totals
    WHERE ABS(COALESCE(monthly.view_revenue, 0)
            - COALESCE(line_totals.line_revenue, 0)) > 0.01;

    IF issue_count <> 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 3 failed: monthly revenue does not reconcile to order lines';
    END IF;

    -- Customer view should retain all customers, including those
    -- without a non-cancelled order.
    SELECT COUNT(*) INTO issue_count
    FROM customers c
    LEFT JOIN v_customer_value v ON v.customer_id = c.customer_id
    WHERE v.customer_id IS NULL;

    IF issue_count <> 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 3 failed: customer value view omits customers';
    END IF;

    -- Every store should appear in the store performance report.
    SELECT COUNT(*) INTO issue_count
    FROM stores s
    LEFT JOIN v_store_performance v ON v.store_id = s.store_id
    WHERE v.store_id IS NULL;

    IF issue_count <> 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 3 failed: store performance view omits stores';
    END IF;

    -- Product ranks and category contribution must be valid.
    SELECT COUNT(*) INTO issue_count
    FROM v_product_performance
    WHERE category_revenue_rank < 1
       OR category_revenue_share_pct < 0
       OR category_revenue_share_pct > 100.01;

    IF issue_count <> 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 3 failed: invalid product rank or category revenue share';
    END IF;

    -- Profit must equal net sales less cost.
    SELECT COUNT(*) INTO issue_count
    FROM v_order_line_profitability
    WHERE ABS(gross_profit - (net_sales - total_cost)) > 0.01;

    IF issue_count <> 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 3 failed: order-line gross profit calculation mismatch';
    END IF;

    -- Return metrics must be between 0 and 100 percent.
    SELECT COUNT(*) INTO issue_count
    FROM v_return_category_metrics
    WHERE accepted_return_rate_pct < 0
       OR accepted_return_rate_pct > 100.01;

    IF issue_count <> 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 3 failed: invalid category return rate';
    END IF;

    -- At least one previous-month comparison should be available.
    SELECT COUNT(*) INTO object_count
    FROM v_monthly_sales_performance
    WHERE previous_month_revenue IS NOT NULL;

    IF object_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 3 failed: LAG month comparison is not populated';
    END IF;

    SELECT 'RetailIQ Phase 3 validation passed' AS result;
END$$
DELIMITER ;

CALL assert_retailiq_phase3();
DROP PROCEDURE assert_retailiq_phase3;
