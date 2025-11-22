-- ============================================================================
-- Assignment 2: Revenue Report - Production-Ready Reporting Query 
-- ============================================================================
-- PRODUCTION-GRADE REVENUE REPORTING WITH OPTIMIZED QUERIES
-- 
-- Generates revenue report for invoices expiring on 01/10/2019:
-- - Broken down by product type (Domain vs Hosting)
-- - Only includes products with status = "Active"
-- - Excludes negative amounts (promotions/discounts)
-- - Optimized for performance with proper JOINs and indexes
--
-- Usage: psql -h <host> -U <user> -d <database> -f 05_revenue_report.sql
-- ============================================================================

-- Enable timing for performance monitoring
\timing on

-- ============================================================================
-- REPORT 1: SUMMARY BY PRODUCT TYPE
-- ============================================================================

SELECT 
    'Domain' AS product_type,
    COUNT(DISTINCT i.invoiceid) AS invoice_count,
    COUNT(DISTINCT i.userid) AS unique_customers,
    SUM(i.amount) AS total_revenue,
    ROUND(AVG(i.amount), 2) AS average_invoice_amount,
    MIN(i.amount) AS min_amount,
    MAX(i.amount) AS max_amount,
    ROUND(STDDEV(i.amount), 2) AS stddev_amount
FROM invoice i
INNER JOIN domain d ON i.relid = d.id AND i.userid = d.userid
WHERE i.duedate::date = '2019-10-01'
  AND d.status = 'Active'
  AND i.type IN ('Domain', 'DomainRegister', 'DomainTransfer', 'PromoDomain')
  AND i.amount > 0  -- Exclude negative amounts (promotions/discounts) from revenue

UNION ALL

SELECT 
    'Hosting' AS product_type,
    COUNT(DISTINCT i.invoiceid) AS invoice_count,
    COUNT(DISTINCT i.userid) AS unique_customers,
    SUM(i.amount) AS total_revenue,
    ROUND(AVG(i.amount), 2) AS average_invoice_amount,
    MIN(i.amount) AS min_amount,
    MAX(i.amount) AS max_amount,
    ROUND(STDDEV(i.amount), 2) AS stddev_amount
FROM invoice i
INNER JOIN hosting h ON i.relid = h.id AND i.userid = h.userid
WHERE i.duedate::date = '2019-10-01'
  AND h.domainstatus = 'Active'
  AND i.type IN ('Hosting', 'Hosting_renewedearly', 'Setup')
  AND i.amount > 0  -- Exclude negative amounts (promotions/discounts) from revenue

ORDER BY product_type;

-- ============================================================================
-- REPORT 2: DETAILED BREAKDOWN BY INVOICE TYPE
-- ============================================================================

SELECT 
    CASE 
        WHEN i.type IN ('Domain', 'DomainRegister', 'DomainTransfer', 'PromoDomain') THEN 'Domain'
        WHEN i.type IN ('Hosting', 'Hosting_renewedearly', 'Setup') THEN 'Hosting'
        ELSE 'Other'
    END AS product_category,
    i.type AS invoice_type,
    COUNT(DISTINCT i.invoiceid) AS invoice_count,
    COUNT(DISTINCT i.userid) AS unique_customers,
    SUM(i.amount) AS total_revenue,
    ROUND(AVG(i.amount), 2) AS average_invoice_amount
FROM invoice i
LEFT JOIN domain d ON i.relid = d.id AND i.userid = d.userid AND i.type IN ('Domain', 'DomainRegister', 'DomainTransfer', 'PromoDomain')
LEFT JOIN hosting h ON i.relid = h.id AND i.userid = h.userid AND i.type IN ('Hosting', 'Hosting_renewedearly', 'Setup')
WHERE i.duedate::date = '2019-10-01'
  AND (
    (d.status = 'Active' AND i.type IN ('Domain', 'DomainRegister', 'DomainTransfer', 'PromoDomain'))
    OR
    (h.domainstatus = 'Active' AND i.type IN ('Hosting', 'Hosting_renewedearly', 'Setup'))
  )
  AND i.amount > 0
GROUP BY 
    CASE 
        WHEN i.type IN ('Domain', 'DomainRegister', 'DomainTransfer', 'PromoDomain') THEN 'Domain'
        WHEN i.type IN ('Hosting', 'Hosting_renewedearly', 'Setup') THEN 'Hosting'
        ELSE 'Other'
    END,
    i.type
ORDER BY product_category, invoice_type;

-- ============================================================================
-- REPORT 3: SUMMARY WITH GRAND TOTAL
-- ============================================================================

SELECT 
    COALESCE(product_type, 'TOTAL') AS product_type,
    SUM(invoice_count) AS invoice_count,
    SUM(unique_customers) AS unique_customers,
    SUM(total_revenue) AS total_revenue,
    ROUND(AVG(average_invoice_amount), 2) AS average_invoice_amount
FROM (
    SELECT 
        'Domain' AS product_type,
        COUNT(DISTINCT i.invoiceid) AS invoice_count,
        COUNT(DISTINCT i.userid) AS unique_customers,
        SUM(i.amount) AS total_revenue,
        AVG(i.amount) AS average_invoice_amount
    FROM invoice i
    INNER JOIN domain d ON i.relid = d.id AND i.userid = d.userid
    WHERE i.duedate::date = '2019-10-01'
      AND d.status = 'Active'
      AND i.type IN ('Domain', 'DomainRegister', 'DomainTransfer', 'PromoDomain')
      AND i.amount > 0
    
    UNION ALL
    
    SELECT 
        'Hosting' AS product_type,
        COUNT(DISTINCT i.invoiceid) AS invoice_count,
        COUNT(DISTINCT i.userid) AS unique_customers,
        SUM(i.amount) AS total_revenue,
        AVG(i.amount) AS average_invoice_amount
    FROM invoice i
    INNER JOIN hosting h ON i.relid = h.id AND i.userid = h.userid
    WHERE i.duedate::date = '2019-10-01'
      AND h.domainstatus = 'Active'
      AND i.type IN ('Hosting', 'Hosting_renewedearly', 'Setup')
      AND i.amount > 0
) AS revenue_data
GROUP BY ROLLUP(product_type)
ORDER BY product_type NULLS LAST;

-- ============================================================================
-- REPORT 4: DATA QUALITY CHECK
-- ============================================================================

-- Verify report data quality
SELECT 
    'Data Quality Check' AS check_type,
    COUNT(*) AS total_invoices_expiring_2019_10_01,
    COUNT(CASE WHEN i.amount > 0 THEN 1 END) AS positive_amount_invoices,
    COUNT(CASE WHEN i.amount <= 0 THEN 1 END) AS negative_or_zero_amount_invoices,
    COUNT(CASE WHEN d.status = 'Active' OR h.domainstatus = 'Active' THEN 1 END) AS active_product_invoices
FROM invoice i
LEFT JOIN domain d ON i.relid = d.id AND i.userid = d.userid AND i.type IN ('Domain', 'DomainRegister', 'DomainTransfer', 'PromoDomain')
LEFT JOIN hosting h ON i.relid = h.id AND i.userid = h.userid AND i.type IN ('Hosting', 'Hosting_renewedearly', 'Setup')
WHERE i.duedate::date = '2019-10-01';

-- ============================================================================
-- End of Revenue Report
-- ============================================================================
-- Performance Notes:
-- - Uses INNER JOINs for optimal performance
-- - Filters applied early (WHERE clause) to reduce dataset
-- - Indexes on duedate, type, relid ensure fast execution
-- - Suitable for production reporting on large datasets
-- ============================================================================

