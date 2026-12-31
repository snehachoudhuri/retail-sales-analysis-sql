-- ============================================================
-- RetailIQ | Phase 4: Customer Intelligence Validation
-- Run after 06_customer_intelligence.sql.
-- ============================================================

USE retail_sales;

DROP PROCEDURE IF EXISTS assert_retailiq_phase4;
DELIMITER $$
CREATE PROCEDURE assert_retailiq_phase4()
BEGIN
    DECLARE object_count BIGINT DEFAULT 0;
    DECLARE issue_count BIGINT DEFAULT 0;

    -- Five customer-intelligence views must exist.
    SELECT COUNT(*) INTO object_count
    FROM information_schema.views
    WHERE table_schema = DATABASE()
      AND table_name IN (
          'v_customer_rfm',
          'v_rfm_segment_summary',
          'v_customer_cohort_retention',
          'v_customer_purchase_intervals',
          'v_customer_inactivity_risk'
      );

    IF object_count <> 5 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 4 failed: customer-intelligence views are missing';
    END IF;

    -- RFM view must retain all customers, including non-buyers.
    SELECT ABS(
        (SELECT COUNT(*) FROM customers)
        - (SELECT COUNT(*) FROM v_customer_rfm)
    ) INTO issue_count;

    IF issue_count <> 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 4 failed: RFM view customer coverage mismatch';
    END IF;

    -- Purchased customers have 1..5 scores; non-buyers have no RFM scores.
    SELECT COUNT(*) INTO issue_count
    FROM v_customer_rfm
    WHERE (frequency_orders = 0 AND (
              recency_score IS NOT NULL
              OR frequency_score IS NOT NULL
              OR monetary_score IS NOT NULL
              OR rfm_cell IS NOT NULL
          ))
       OR (frequency_orders > 0 AND (
              recency_score NOT BETWEEN 1 AND 5
              OR frequency_score NOT BETWEEN 1 AND 5
              OR monetary_score NOT BETWEEN 1 AND 5
              OR rfm_cell IS NULL
          ));

    IF issue_count <> 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 4 failed: RFM scoring contains invalid values';
    END IF;

    -- Directionality: score 5 must be better than score 1.
    IF (
        SELECT AVG(CASE WHEN recency_score = 5 THEN recency_days END)
             > AVG(CASE WHEN recency_score = 1 THEN recency_days END)
        FROM v_customer_rfm
        WHERE frequency_orders > 0
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 4 failed: Recency score direction is inverted';
    END IF;

    IF (
        SELECT AVG(CASE WHEN frequency_score = 5 THEN frequency_orders END)
             < AVG(CASE WHEN frequency_score = 1 THEN frequency_orders END)
        FROM v_customer_rfm
        WHERE frequency_orders > 0
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 4 failed: Frequency score direction is inverted';
    END IF;

    IF (
        SELECT AVG(CASE WHEN monetary_score = 5 THEN monetary_value END)
             < AVG(CASE WHEN monetary_score = 1 THEN monetary_value END)
        FROM v_customer_rfm
        WHERE frequency_orders > 0
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 4 failed: Monetary score direction is inverted';
    END IF;

    -- Segment labels must belong to the documented set.
    SELECT COUNT(*) INTO issue_count
    FROM v_customer_rfm
    WHERE rfm_segment NOT IN (
        'Champions',
        'Loyal Customers',
        'New Customers',
        'Potential Loyalists',
        'At Risk',
        'Hibernating',
        'Promising',
        'Needs Attention',
        'Never Purchased'
    );

    IF issue_count <> 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 4 failed: unknown RFM segment label';
    END IF;

    -- Cohort retention must be valid and never exceed cohort size.
    SELECT COUNT(*) INTO issue_count
    FROM v_customer_cohort_retention
    WHERE cohort_month_index < 0
       OR active_customers < 0
       OR active_customers > cohort_size
       OR retention_pct < 0
       OR retention_pct > 100.01;

    IF issue_count <> 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 4 failed: invalid cohort retention values';
    END IF;

    -- Every represented cohort must have a month-zero baseline of 100%.
    SELECT COUNT(*) INTO issue_count
    FROM v_customer_cohort_retention
    WHERE cohort_month_index = 0
      AND (
          active_customers <> cohort_size
          OR ABS(retention_pct - 100.00) > 0.01
      );

    IF issue_count <> 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 4 failed: cohort month-zero retention is not 100%';
    END IF;

    SELECT COUNT(*) INTO issue_count
    FROM (
        SELECT DISTINCT cohort_month
        FROM v_customer_cohort_retention
    ) cohorts
    LEFT JOIN v_customer_cohort_retention baseline
      ON baseline.cohort_month = cohorts.cohort_month
     AND baseline.cohort_month_index = 0
    WHERE baseline.cohort_month IS NULL;

    IF issue_count <> 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 4 failed: a cohort is missing its month-zero baseline';
    END IF;

    -- Repeat-purchase interval counts should equal orders minus one.
    SELECT COUNT(*) INTO issue_count
    FROM v_customer_purchase_intervals
    WHERE purchase_interval_count <> GREATEST(eligible_order_count - 1, 0)
       OR purchase_interval_count < 0
       OR average_days_between_orders < 0
       OR shortest_days_between_orders < 0
       OR longest_days_between_orders < 0;

    IF issue_count <> 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 4 failed: repeat-purchase interval calculation mismatch';
    END IF;

    -- Risk view must cover all customers and use known labels.
    SELECT ABS(
        (SELECT COUNT(*) FROM customers)
        - (SELECT COUNT(*) FROM v_customer_inactivity_risk)
    ) INTO issue_count;

    IF issue_count <> 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 4 failed: inactivity-risk customer coverage mismatch';
    END IF;

    SELECT COUNT(*) INTO issue_count
    FROM v_customer_inactivity_risk
    WHERE inactivity_risk NOT IN ('High', 'Medium', 'Low', 'Unengaged')
       OR risk_reason IS NULL;

    IF issue_count <> 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 4 failed: invalid inactivity-risk classification';
    END IF;

    -- Segment summary must reconcile to the underlying RFM view.
    SELECT ABS(
        (SELECT COUNT(*) FROM v_customer_rfm)
        - (SELECT SUM(customer_count) FROM v_rfm_segment_summary)
    ) INTO issue_count;

    IF issue_count <> 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Phase 4 failed: RFM segment summary does not reconcile';
    END IF;

    SELECT 'RetailIQ Phase 4 validation passed' AS result;
END$$
DELIMITER ;

CALL assert_retailiq_phase4();
DROP PROCEDURE assert_retailiq_phase4;
