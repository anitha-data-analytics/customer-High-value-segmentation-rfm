-- ============================================================
-- Step 3: RFM analysis and customer segmentation
-- Run AFTER 01_create_tables.sql and 02_sample_data.sql
--
-- Reference date: 31 Oct 2026 (end of the data). A fixed date is used
-- so that results are repeatable.
-- Monetary = historical loan amount, NOT company revenue.
-- Segment score bands are project-defined, not an industry standard.
-- ============================================================


-- ------------------------------------------------------------
-- 1. Frequency and Monetary (one row per customer)
-- ------------------------------------------------------------
SELECT customer_id,
       COUNT(DISTINCT loan_id) AS frequency,   -- number of loans taken
       SUM(loan_amount)        AS monetary     -- total loan amount
FROM loans
GROUP BY customer_id;


-- ------------------------------------------------------------
-- 2. Recency (days since the latest repayment)
-- Customers with no repayment yet have NULL recency.
-- ------------------------------------------------------------
SELECT customer_id,
       DATE '2026-10-31' - MAX(payment_date) AS recency
FROM repayments
GROUP BY customer_id;


-- ------------------------------------------------------------
-- 3. RFM scoring and segmentation
-- NTILE(5) splits customers into 5 equal groups (scores 1 to 5).
-- Recency is ordered DESC so that fewer days = higher score.
-- Total score bands: 13-15 Platinum, 10-12 Gold, 7-9 Silver, 3-6 At Risk
-- ------------------------------------------------------------
DROP TABLE IF EXISTS customer_segments;

CREATE TABLE customer_segments AS
WITH rfm_data AS (
    SELECT fm.customer_id, r.recency, fm.frequency, fm.monetary
    FROM (
        SELECT customer_id,
               COUNT(DISTINCT loan_id) AS frequency,
               SUM(loan_amount)        AS monetary
        FROM loans
        GROUP BY customer_id
    ) fm
    LEFT JOIN (
        SELECT customer_id,
               DATE '2026-10-31' - MAX(payment_date) AS recency
        FROM repayments
        GROUP BY customer_id
    ) r ON fm.customer_id = r.customer_id
),
rfm_scored AS (
    SELECT *,
           NTILE(5) OVER (ORDER BY recency DESC)  AS r_score,
           NTILE(5) OVER (ORDER BY frequency ASC) AS f_score,
           NTILE(5) OVER (ORDER BY monetary ASC)  AS m_score
    FROM rfm_data
),
final_scores AS (
    SELECT *, r_score + f_score + m_score AS total_score
    FROM rfm_scored
)
SELECT *,
       CASE
           WHEN total_score >= 13 THEN 'Platinum'
           WHEN total_score >= 10 THEN 'Gold'
           WHEN total_score >= 7  THEN 'Silver'
           ELSE 'At Risk'
       END AS segment
FROM final_scores;


-- ------------------------------------------------------------
-- 4. Handle customers with NULL recency (no repayment yet)
-- They get the lowest recency score (1); the total score and
-- segment are recalculated. The recency value itself stays NULL.
-- ------------------------------------------------------------
UPDATE customer_segments
SET r_score     = 1,
    total_score = 1 + f_score + m_score,
    segment = CASE
                  WHEN 1 + f_score + m_score >= 13 THEN 'Platinum'
                  WHEN 1 + f_score + m_score >= 10 THEN 'Gold'
                  WHEN 1 + f_score + m_score >= 7  THEN 'Silver'
                  ELSE 'At Risk'
              END
WHERE recency IS NULL;


-- ------------------------------------------------------------
-- 5. Customers and loan value by segment
-- ------------------------------------------------------------
SELECT segment,
       COUNT(DISTINCT customer_id) AS total_customers,
       SUM(monetary)               AS total_loan_value,
       ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1) AS pct_of_loan_value,
       ROUND(AVG(recency))         AS avg_days_inactive
FROM customer_segments
GROUP BY segment
ORDER BY total_loan_value DESC;


-- ------------------------------------------------------------
-- 6. Average annual income by segment
-- ------------------------------------------------------------
SELECT cs.segment,
       ROUND(AVG(c.income)) AS avg_annual_income
FROM customer_segments cs
JOIN customers c ON c.customer_id = cs.customer_id
GROUP BY cs.segment
ORDER BY avg_annual_income DESC;


-- ------------------------------------------------------------
-- 7. Repayment behaviour by segment (EMIs not paid on time)
-- ------------------------------------------------------------
SELECT cs.segment,
       COUNT(*) AS total_emis,
       ROUND(100.0 * COUNT(*) FILTER (WHERE r.payment_status <> 'On Time') / COUNT(*), 1)
           AS pct_not_on_time
FROM repayments r
JOIN customer_segments cs ON cs.customer_id = r.customer_id
GROUP BY cs.segment
ORDER BY cs.segment;


-- ------------------------------------------------------------
-- 8. High-value customers (Platinum, Gold) with the longest repayment gaps
-- A long gap does not prove churn. These are candidates for engagement.
-- ------------------------------------------------------------
SELECT customer_id, segment, recency, frequency, monetary
FROM customer_segments
WHERE segment IN ('Platinum', 'Gold')
  AND recency IS NOT NULL
ORDER BY recency DESC
LIMIT 20;


-- ------------------------------------------------------------
-- 9. Monthly loan disbursement trend
-- ------------------------------------------------------------
SELECT DATE_TRUNC('month', disbursement_date) AS month,
       COUNT(loan_id)                         AS total_loans,
       SUM(loan_amount)                       AS total_disbursement
FROM loans
GROUP BY DATE_TRUNC('month', disbursement_date)
ORDER BY month;


-- ------------------------------------------------------------
-- 10. Monthly repayment trend (amount paid, not profit)
-- ------------------------------------------------------------
SELECT DATE_TRUNC('month', payment_date) AS month,
       COUNT(payment_id)                 AS total_payments,
       SUM(amount_paid)                  AS total_repayment
FROM repayments
WHERE payment_date IS NOT NULL
GROUP BY DATE_TRUNC('month', payment_date)
ORDER BY month;


-- ------------------------------------------------------------
-- 11. Customer tenure (time since registration)
-- ------------------------------------------------------------
SELECT customer_id,
       customer_name,
       registration_date,
       AGE(DATE '2026-10-31', registration_date) AS customer_tenure
FROM customers
ORDER BY registration_date;


-- ------------------------------------------------------------
-- 12. Align campaign segment labels with the RFM segment names
-- (Run once. Lost and New remain as separate campaign categories.)
-- ------------------------------------------------------------
UPDATE campaign SET target_segment = 'Platinum' WHERE target_segment = 'Champions';
UPDATE campaign SET target_segment = 'Gold'     WHERE target_segment = 'Loyal';
UPDATE campaign SET target_segment = 'Silver'   WHERE target_segment = 'Regular';


-- ------------------------------------------------------------
-- 13. Campaign planning: campaigns and channels per segment
-- This describes campaign plans, not customer response.
-- ------------------------------------------------------------
SELECT target_segment,
       COUNT(DISTINCT campaign_id) AS total_campaigns,
       COUNT(DISTINCT channel)     AS channel_variety
FROM campaign
GROUP BY target_segment
ORDER BY total_campaigns DESC;
