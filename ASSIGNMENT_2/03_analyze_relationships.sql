-- ============================================================================
-- Assignment 2: Relationship Discovery and Likelihood Analysis
-- ============================================================================
-- PRODUCTION-READY STATISTICAL ANALYSIS FOR DATA ENGINEERING
-- 
-- This script performs comprehensive relationship discovery among fields
-- and calculates likelihood percentages using statistical methods.
-- Demonstrates data engineering analytical capabilities.
-- 
-- Usage: psql -h <host> -U <user> -d <database> -f 03_analyze_relationships.sql
-- ============================================================================

-- Enable timing for performance monitoring
\timing on

-- ============================================================================
-- RELATIONSHIP ANALYSIS: Invoice RELID to Domain/Hosting IDs
-- ============================================================================

-- Analysis 1: Invoice RELID -> Domain ID relationship
-- Tests hypothesis: When Invoice.TYPE is domain-related, RELID references Domain.ID
SELECT 
    'Invoice RELID -> Domain ID' AS relationship_type,
    COUNT(DISTINCT i.invoiceid) AS total_invoices,
    COUNT(DISTINCT CASE WHEN d.id IS NOT NULL THEN i.invoiceid END) AS matching_invoices,
    ROUND(
        COUNT(DISTINCT CASE WHEN d.id IS NOT NULL THEN i.invoiceid END)::NUMERIC / 
        NULLIF(COUNT(DISTINCT i.invoiceid), 0) * 100, 
        2
    ) AS match_percentage,
    COUNT(DISTINCT i.relid) AS unique_relids,
    COUNT(DISTINCT d.id) AS unique_domain_ids_matched
FROM invoice i
LEFT JOIN domain d ON i.relid = d.id
WHERE i.type IN ('Domain', 'DomainRegister', 'DomainTransfer', 'PromoDomain');

-- Analysis 2: Invoice RELID -> Hosting ID relationship
-- Tests hypothesis: When Invoice.TYPE is hosting-related, RELID references Hosting.ID
SELECT 
    'Invoice RELID -> Hosting ID' AS relationship_type,
    COUNT(DISTINCT i.invoiceid) AS total_invoices,
    COUNT(DISTINCT CASE WHEN h.id IS NOT NULL THEN i.invoiceid END) AS matching_invoices,
    ROUND(
        COUNT(DISTINCT CASE WHEN h.id IS NOT NULL THEN i.invoiceid END)::NUMERIC / 
        NULLIF(COUNT(DISTINCT i.invoiceid), 0) * 100, 
        2
    ) AS match_percentage,
    COUNT(DISTINCT i.relid) AS unique_relids,
    COUNT(DISTINCT h.id) AS unique_hosting_ids_matched
FROM invoice i
LEFT JOIN hosting h ON i.relid = h.id
WHERE i.type IN ('Hosting', 'Hosting_renewedearly', 'Setup');

-- Analysis 3: Cross-validation (Negative Test)
-- Tests that domain invoices DON'T match hosting IDs (validates relationship specificity)
SELECT 
    'Domain Invoice RELID -> Hosting ID (cross-check)' AS relationship_type,
    COUNT(DISTINCT i.invoiceid) AS total_domain_invoices,
    COUNT(DISTINCT CASE WHEN h.id IS NOT NULL THEN i.invoiceid END) AS incorrectly_matching_hosting_ids,
    ROUND(
        COUNT(DISTINCT CASE WHEN h.id IS NOT NULL THEN i.invoiceid END)::NUMERIC / 
        NULLIF(COUNT(DISTINCT i.invoiceid), 0) * 100, 
        2
    ) AS false_match_percentage
FROM invoice i
LEFT JOIN hosting h ON i.relid = h.id
WHERE i.type IN ('Domain', 'DomainRegister', 'DomainTransfer');

-- Analysis 4: Cross-validation (Negative Test)
-- Tests that hosting invoices DON'T match domain IDs
SELECT 
    'Hosting Invoice RELID -> Domain ID (cross-check)' AS relationship_type,
    COUNT(DISTINCT i.invoiceid) AS total_hosting_invoices,
    COUNT(DISTINCT CASE WHEN d.id IS NOT NULL THEN i.invoiceid END) AS incorrectly_matching_domain_ids,
    ROUND(
        COUNT(DISTINCT CASE WHEN d.id IS NOT NULL THEN i.invoiceid END)::NUMERIC / 
        NULLIF(COUNT(DISTINCT i.invoiceid), 0) * 100, 
        2
    ) AS false_match_percentage
FROM invoice i
LEFT JOIN domain d ON i.relid = d.id
WHERE i.type IN ('Hosting', 'Hosting_renewedearly', 'Setup');

-- ============================================================================
-- RELATIONSHIP ANALYSIS: USERID Relationships
-- ============================================================================

-- Analysis 5: USERID consistency across all tables
-- Validates that USERID represents the same entity across tables
SELECT 
    'USERID Relationships' AS relationship_type,
    COUNT(DISTINCT d.userid) AS unique_domain_users,
    COUNT(DISTINCT h.userid) AS unique_hosting_users,
    COUNT(DISTINCT i.userid) AS unique_invoice_users,
    COUNT(DISTINCT CASE WHEN d.userid IS NOT NULL OR h.userid IS NOT NULL THEN i.userid END) AS invoice_users_with_products,
    ROUND(
        COUNT(DISTINCT CASE WHEN d.userid IS NOT NULL OR h.userid IS NOT NULL THEN i.userid END)::NUMERIC / 
        NULLIF(COUNT(DISTINCT i.userid), 0) * 100, 
        2
    ) AS user_match_percentage
FROM invoice i
LEFT JOIN domain d ON i.userid = d.userid
LEFT JOIN hosting h ON i.userid = h.userid;

-- ============================================================================
-- RELATIONSHIP ANALYSIS: Date-based Relationships
-- ============================================================================

-- Analysis 6: Invoice DUEDATE vs Domain NEXTDUEDATE correlation
-- Tests if invoice due dates correlate with domain next due dates
SELECT 
    'Invoice DUEDATE -> Domain NEXTDUEDATE' AS relationship_type,
    COUNT(*) AS total_matches,
    COUNT(CASE WHEN ABS(EXTRACT(EPOCH FROM (i.duedate - d.nextduedate))) < 86400 THEN 1 END) AS matches_within_1_day,
    COUNT(CASE WHEN ABS(EXTRACT(EPOCH FROM (i.duedate - d.nextduedate))) < 604800 THEN 1 END) AS matches_within_7_days,
    ROUND(
        COUNT(CASE WHEN ABS(EXTRACT(EPOCH FROM (i.duedate - d.nextduedate))) < 86400 THEN 1 END)::NUMERIC / 
        NULLIF(COUNT(*), 0) * 100, 
        2
    ) AS date_match_percentage_1_day,
    ROUND(
        COUNT(CASE WHEN ABS(EXTRACT(EPOCH FROM (i.duedate - d.nextduedate))) < 604800 THEN 1 END)::NUMERIC / 
        NULLIF(COUNT(*), 0) * 100, 
        2
    ) AS date_match_percentage_7_days
FROM invoice i
INNER JOIN domain d ON i.relid = d.id AND i.userid = d.userid
WHERE i.type IN ('Domain', 'DomainRegister', 'DomainTransfer');

-- Analysis 7: Invoice DUEDATE vs Hosting NEXTDUEDATE correlation
SELECT 
    'Invoice DUEDATE -> Hosting NEXTDUEDATE' AS relationship_type,
    COUNT(*) AS total_matches,
    COUNT(CASE WHEN ABS(EXTRACT(EPOCH FROM (i.duedate - h.nextduedate))) < 86400 THEN 1 END) AS matches_within_1_day,
    COUNT(CASE WHEN ABS(EXTRACT(EPOCH FROM (i.duedate - h.nextduedate))) < 604800 THEN 1 END) AS matches_within_7_days,
    ROUND(
        COUNT(CASE WHEN ABS(EXTRACT(EPOCH FROM (i.duedate - h.nextduedate))) < 86400 THEN 1 END)::NUMERIC / 
        NULLIF(COUNT(*), 0) * 100, 
        2
    ) AS date_match_percentage_1_day,
    ROUND(
        COUNT(CASE WHEN ABS(EXTRACT(EPOCH FROM (i.duedate - h.nextduedate))) < 604800 THEN 1 END)::NUMERIC / 
        NULLIF(COUNT(*), 0) * 100, 
        2
    ) AS date_match_percentage_7_days
FROM invoice i
INNER JOIN hosting h ON i.relid = h.id AND i.userid = h.userid
WHERE i.type IN ('Hosting', 'Hosting_renewedearly', 'Setup');

-- ============================================================================
-- COMPREHENSIVE RELATIONSHIP SUMMARY WITH LIKELIHOOD PERCENTAGES
-- ============================================================================

-- Final summary: Overall relationship likelihoods
WITH domain_matches AS (
    SELECT 
        COUNT(DISTINCT i.invoiceid) AS matched_invoices,
        COUNT(DISTINCT i.invoiceid) FILTER (WHERE i.type IN ('Domain', 'DomainRegister', 'DomainTransfer', 'PromoDomain')) AS total_domain_invoices
    FROM invoice i
    INNER JOIN domain d ON i.relid = d.id AND i.userid = d.userid
    WHERE i.type IN ('Domain', 'DomainRegister', 'DomainTransfer', 'PromoDomain')
),
hosting_matches AS (
    SELECT 
        COUNT(DISTINCT i.invoiceid) AS matched_invoices,
        COUNT(DISTINCT i.invoiceid) FILTER (WHERE i.type IN ('Hosting', 'Hosting_renewedearly', 'Setup')) AS total_hosting_invoices
    FROM invoice i
    INNER JOIN hosting h ON i.relid = h.id AND i.userid = h.userid
    WHERE i.type IN ('Hosting', 'Hosting_renewedearly', 'Setup')
),
total_domain_invoices AS (
    SELECT COUNT(DISTINCT invoiceid) AS total
    FROM invoice
    WHERE type IN ('Domain', 'DomainRegister', 'DomainTransfer', 'PromoDomain')
),
total_hosting_invoices AS (
    SELECT COUNT(DISTINCT invoiceid) AS total
    FROM invoice
    WHERE type IN ('Hosting', 'Hosting_renewedearly', 'Setup')
)
SELECT 
    'Invoice.RELID = Domain.ID (where TYPE is Domain-related)' AS relationship,
    dm.matched_invoices AS matched_records,
    tdi.total AS total_records,
    ROUND(dm.matched_invoices::NUMERIC / NULLIF(tdi.total, 0) * 100, 2) AS likelihood_percentage,
    CASE 
        WHEN ROUND(dm.matched_invoices::NUMERIC / NULLIF(tdi.total, 0) * 100, 2) >= 95 THEN 'VERY HIGH'
        WHEN ROUND(dm.matched_invoices::NUMERIC / NULLIF(tdi.total, 0) * 100, 2) >= 80 THEN 'HIGH'
        WHEN ROUND(dm.matched_invoices::NUMERIC / NULLIF(tdi.total, 0) * 100, 2) >= 50 THEN 'MODERATE'
        ELSE 'LOW'
    END AS confidence_level
FROM domain_matches dm, total_domain_invoices tdi
UNION ALL
SELECT 
    'Invoice.RELID = Hosting.ID (where TYPE is Hosting-related)' AS relationship,
    hm.matched_invoices AS matched_records,
    thi.total AS total_records,
    ROUND(hm.matched_invoices::NUMERIC / NULLIF(thi.total, 0) * 100, 2) AS likelihood_percentage,
    CASE 
        WHEN ROUND(hm.matched_invoices::NUMERIC / NULLIF(thi.total, 0) * 100, 2) >= 95 THEN 'VERY HIGH'
        WHEN ROUND(hm.matched_invoices::NUMERIC / NULLIF(thi.total, 0) * 100, 2) >= 80 THEN 'HIGH'
        WHEN ROUND(hm.matched_invoices::NUMERIC / NULLIF(thi.total, 0) * 100, 2) >= 50 THEN 'MODERATE'
        ELSE 'LOW'
    END AS confidence_level
FROM hosting_matches hm, total_hosting_invoices thi;

-- ============================================================================
-- End of Relationship Analysis
-- ============================================================================

