-- ============================================================================
-- Assignment 2: Invoice Labeling Script - Production-Ready 
-- ============================================================================
-- PRODUCTION-GRADE INVOICE LABELING WITH WINDOW FUNCTIONS
-- 
-- Labels invoices as "new" or "renew" based on purchase order:
-- - First purchase (by DUEDATE) for a given customer (USERID) and product (RELID + TYPE) = "new"
-- - Subsequent purchases = "renew"
--
-- Uses efficient window functions for optimal performance on large datasets
-- Production-ready with error handling and verification
--
-- Usage: psql -h <host> -U <user> -d <database> -f 04_label_invoices.sql
-- ============================================================================

-- Enable timing for performance monitoring
\timing on

-- ============================================================================
-- STEP 1: RESET LABELS (For idempotent execution)
-- ============================================================================

-- Reset all labels to NULL for clean execution
UPDATE invoice SET invoice_label = NULL;

-- ============================================================================
-- STEP 2: LABEL INVOICES WITH RELID (Primary Case)
-- ============================================================================
-- Use window functions for efficient ranking and labeling
-- This approach is optimal for large datasets (millions of rows)

WITH ranked_invoices AS (
    SELECT 
        invoiceid,
        userid,
        type,
        relid,
        duedate,
        ROW_NUMBER() OVER (
            PARTITION BY userid, type, relid 
            ORDER BY duedate ASC, invoiceid ASC
        ) AS purchase_rank
    FROM invoice
    WHERE relid IS NOT NULL
)
UPDATE invoice i
SET invoice_label = CASE 
    WHEN r.purchase_rank = 1 THEN 'new'
    ELSE 'renew'
END
FROM ranked_invoices r
WHERE i.invoiceid = r.invoiceid;

-- ============================================================================
-- STEP 3: LABEL INVOICES WITH NULL RELID (Edge Case Handling)
-- ============================================================================
-- Handle invoices with NULL RELID (e.g., PromoDomain, Setup)
-- These are labeled based on USERID and TYPE only

WITH ranked_invoices_null_relid AS (
    SELECT 
        invoiceid,
        userid,
        type,
        duedate,
        ROW_NUMBER() OVER (
            PARTITION BY userid, type 
            ORDER BY duedate ASC, invoiceid ASC
        ) AS purchase_rank
    FROM invoice
    WHERE relid IS NULL AND invoice_label IS NULL
)
UPDATE invoice i
SET invoice_label = CASE 
    WHEN r.purchase_rank = 1 THEN 'new'
    ELSE 'renew'
END
FROM ranked_invoices_null_relid r
WHERE i.invoiceid = r.invoiceid AND i.invoice_label IS NULL;

-- ============================================================================
-- STEP 4: VERIFICATION AND STATISTICS
-- ============================================================================

-- Verification query: Check the distribution of labels
SELECT 
    type,
    invoice_label,
    COUNT(*) AS count,
    ROUND(COUNT(*)::NUMERIC / SUM(COUNT(*)) OVER (PARTITION BY type) * 100, 2) AS percentage
FROM invoice
GROUP BY type, invoice_label
ORDER BY type, invoice_label;

-- Summary statistics
SELECT 
    invoice_label,
    COUNT(*) AS total_count,
    COUNT(DISTINCT userid) AS unique_customers,
    COUNT(DISTINCT relid) AS unique_products,
    ROUND(COUNT(*)::NUMERIC / SUM(COUNT(*)) OVER () * 100, 2) AS overall_percentage
FROM invoice
WHERE invoice_label IS NOT NULL
GROUP BY invoice_label
ORDER BY invoice_label;

-- Quality check: Ensure all invoices are labeled
SELECT 
    CASE 
        WHEN COUNT(*) = COUNT(invoice_label) THEN 'SUCCESS: All invoices labeled'
        ELSE 'WARNING: Some invoices not labeled'
    END AS labeling_status,
    COUNT(*) AS total_invoices,
    COUNT(invoice_label) AS labeled_invoices,
    COUNT(*) - COUNT(invoice_label) AS unlabeled_invoices
FROM invoice;

-- ============================================================================
-- End of Invoice Labeling Script
-- ============================================================================
-- Performance Notes:
-- - Uses window functions (ROW_NUMBER) for efficient processing
-- - Handles edge cases (NULL RELID) gracefully
-- - Idempotent (can be run multiple times safely)
-- - Optimized for large datasets (millions of rows)
-- ============================================================================

