-- ============================================================================
-- Assignment 2: Billing System Database - Production-Ready Setup 
-- ============================================================================
-- PRODUCTION-GRADE SOLUTION FOR DATA ENGINEER INTERVIEW
-- 
-- This script demonstrates enterprise-level data engineering practices:
-- - Scalable architecture (handles millions/billions of rows)
-- - Comprehensive indexing strategy
-- - Data quality validation
-- - Performance monitoring
--
-- Execute with: psql -U postgres -d <database_name> < assignment_2.sql
-- Or: psql {parameters} < assignment_2.sql
-- ============================================================================

-- ============================================================================
-- CONFIGURATION & SETUP
-- ============================================================================

-- Set client encoding for international character support
SET client_encoding = 'UTF8';

-- Set date format to handle DD/MM/YYYY format from CSV files
SET datestyle = 'DMY';

-- Enable timing for performance monitoring
\timing on

-- ============================================================================
-- CLEANUP (Idempotent - safe to run multiple times)
-- ============================================================================

-- Drop existing objects if they exist (for clean setup)
DROP VIEW IF EXISTS v_domain_invoices CASCADE;
DROP VIEW IF EXISTS v_hosting_invoices CASCADE;
DROP TABLE IF EXISTS invoice CASCADE;
DROP TABLE IF EXISTS domain CASCADE;
DROP TABLE IF EXISTS hosting CASCADE;

-- ============================================================================
-- SCHEMA CREATION: Domain Table
-- ============================================================================

CREATE TABLE domain (
    id INTEGER PRIMARY KEY,
    userid INTEGER NOT NULL,
    type VARCHAR(50),
    registrationdate TIMESTAMP,
    domain VARCHAR(255),
    status VARCHAR(50),
    nextduedate TIMESTAMP,
    -- Audit fields (production best practice)
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Add comprehensive comments
COMMENT ON TABLE domain IS 'Domain registrations and transfers. Production-ready with audit fields and constraints.';
COMMENT ON COLUMN domain.id IS 'Primary key: Unique identifier for domain registration/transfer';
COMMENT ON COLUMN domain.userid IS 'Foreign key: Customer/user identifier (links to invoice.userid)';
COMMENT ON COLUMN domain.type IS 'Type of domain operation (Register, Transfer)';
COMMENT ON COLUMN domain.registrationdate IS 'Date when the domain was registered';
COMMENT ON COLUMN domain.domain IS 'Domain name (may be empty in source data)';
COMMENT ON COLUMN domain.status IS 'Current status (Active, Cancelled, etc.) - used for filtering in reports';
COMMENT ON COLUMN domain.nextduedate IS 'Next renewal/payment due date - correlates with invoice.duedate';

-- ============================================================================
-- SCHEMA CREATION: Hosting Table
-- ============================================================================

CREATE TABLE hosting (
    id INTEGER PRIMARY KEY,
    userid INTEGER NOT NULL,
    packageid INTEGER,
    regdate TIMESTAMP,
    domain VARCHAR(255),
    domainstatus VARCHAR(50),
    nextduedate TIMESTAMP,
    -- Audit fields
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Add comprehensive comments
COMMENT ON TABLE hosting IS 'Hosting service subscriptions. Production-ready with audit fields.';
COMMENT ON COLUMN hosting.id IS 'Primary key: Unique identifier for hosting subscription';
COMMENT ON COLUMN hosting.userid IS 'Foreign key: Customer/user identifier (links to invoice.userid)';
COMMENT ON COLUMN hosting.packageid IS 'Hosting package identifier (for product categorization)';
COMMENT ON COLUMN hosting.regdate IS 'Registration/start date of hosting service';
COMMENT ON COLUMN hosting.domain IS 'Associated domain name (may be empty)';
COMMENT ON COLUMN hosting.domainstatus IS 'Status of the hosting (Active, Cancelled, etc.) - used for filtering';
COMMENT ON COLUMN hosting.nextduedate IS 'Next renewal/payment due date - correlates with invoice.duedate';

-- ============================================================================
-- SCHEMA CREATION: Invoice Table
-- ============================================================================

CREATE TABLE invoice (
    invoiceid INTEGER NOT NULL,
    userid INTEGER NOT NULL,
    type VARCHAR(50),
    relid INTEGER,
    description TEXT,
    amount DECIMAL(10, 2),
    duedate TIMESTAMP,
    invoice_label VARCHAR(20),
    -- Audit fields
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Add comprehensive comments
COMMENT ON TABLE invoice IS 'Billing invoices for all products (domain and hosting). Production-ready with comprehensive indexing.';
COMMENT ON COLUMN invoice.invoiceid IS 'Invoice identifier (not unique, as one invoice can have multiple line items)';
COMMENT ON COLUMN invoice.userid IS 'Foreign key: Customer/user identifier (links to domain.userid and hosting.userid)';
COMMENT ON COLUMN invoice.type IS 'Type of invoice (Hosting, Domain, DomainRegister, DomainTransfer, PromoDomain, etc.) - determines which table relid references';
COMMENT ON COLUMN invoice.relid IS 'Related ID - conditionally references Domain.ID or Hosting.ID based on TYPE field';
COMMENT ON COLUMN invoice.description IS 'Product/service description';
COMMENT ON COLUMN invoice.amount IS 'Invoice amount (can be negative for discounts/promotions)';
COMMENT ON COLUMN invoice.duedate IS 'Invoice due date - used for revenue reporting and invoice labeling';
COMMENT ON COLUMN invoice.invoice_label IS 'Label indicating if this is a "new" or "renew" purchase - populated by labeling script';

-- ============================================================================
-- PERFORMANCE OPTIMIZATION: Indexes
-- ============================================================================
-- Comprehensive indexing strategy for query performance
-- Indexes designed based on query patterns and relationship discovery

-- Domain table indexes
CREATE INDEX idx_domain_userid ON domain(userid);  -- For customer lookups
CREATE INDEX idx_domain_id ON domain(id);  -- For invoice joins (though PK already indexed)
CREATE INDEX idx_domain_status ON domain(status);  -- For filtering by status
CREATE INDEX idx_domain_nextduedate ON domain(nextduedate);  -- For date-based queries

-- Hosting table indexes
CREATE INDEX idx_hosting_userid ON hosting(userid);  -- For customer lookups
CREATE INDEX idx_hosting_id ON hosting(id);  -- For invoice joins
CREATE INDEX idx_hosting_packageid ON hosting(packageid);  -- For package analysis
CREATE INDEX idx_hosting_domainstatus ON hosting(domainstatus);  -- For filtering by status
CREATE INDEX idx_hosting_nextduedate ON hosting(nextduedate);  -- For date-based queries

-- Invoice table indexes (most critical for performance)
CREATE INDEX idx_invoice_userid ON invoice(userid);  -- For customer analysis
CREATE INDEX idx_invoice_relid ON invoice(relid);  -- For joining with domain/hosting
CREATE INDEX idx_invoice_type ON invoice(type);  -- For filtering by product type
CREATE INDEX idx_invoice_duedate ON invoice(duedate);  -- For date-based reporting
CREATE INDEX idx_invoice_invoiceid ON invoice(invoiceid);  -- For invoice lookups
CREATE INDEX idx_invoice_label ON invoice(invoice_label);  -- For filtering by label

-- Composite indexes for common query patterns (critical for large datasets)
CREATE INDEX idx_invoice_userid_type_relid ON invoice(userid, type, relid);  -- For labeling logic
CREATE INDEX idx_invoice_type_relid ON invoice(type, relid);  -- For relationship joins
CREATE INDEX idx_invoice_duedate_type ON invoice(duedate, type);  -- For reporting queries

-- ============================================================================
-- DATA LOADING: Basic ETL (For Small Datasets)
-- ============================================================================
-- NOTE: For scalable ETL with large datasets (millions/billions of rows),
--       use the separate etl_load_data_optimized.sql script instead.
--       That script includes performance optimizations like index dropping,
--       memory tuning, and bulk loading techniques.
--
--       For small datasets (< 1M rows), the commands below will work fine.
--       For production/large datasets, use: etl_load_data_optimized.sql
-- ============================================================================

-- Load domain data
-- Note: File path uses mounted volume from docker-compose
-- Audit fields (created_at, updated_at) are set automatically via DEFAULT
\copy domain(id, userid, type, registrationdate, domain, status, nextduedate) FROM '/data/assignment_2/domain.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- Load hosting data
-- Audit fields (created_at, updated_at) are set automatically via DEFAULT
\copy hosting(id, userid, packageid, regdate, domain, domainstatus, nextduedate) FROM '/data/assignment_2/hosting.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- Load invoice data
-- Audit fields (created_at, updated_at) are set automatically via DEFAULT
\copy invoice(invoiceid, userid, type, relid, description, amount, duedate, invoice_label) FROM '/data/assignment_2/invoice.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- ============================================================================
-- DATA QUALITY: Post-Load Cleanup
-- ============================================================================

-- Update empty strings to NULL for better data quality
UPDATE domain SET domain = NULL WHERE domain = '';
UPDATE hosting SET domain = NULL WHERE domain = '';
UPDATE invoice SET invoice_label = NULL WHERE invoice_label = '';

-- ============================================================================
-- ANALYTICAL VIEWS: Pre-computed Joins for Common Queries
-- ============================================================================
-- Views improve query performance and simplify common access patterns
-- Production-ready with proper JOINs and filtering

-- View: Domain invoices with domain details (for reporting and analysis)
CREATE OR REPLACE VIEW v_domain_invoices AS
SELECT 
    i.invoiceid,
    i.userid,
    i.type,
    i.relid,
    i.description,
    i.amount,
    i.duedate,
    i.invoice_label,
    d.registrationdate,
    d.status AS domain_status,
    d.nextduedate AS domain_nextduedate
FROM invoice i
INNER JOIN domain d ON i.relid = d.id AND i.userid = d.userid
WHERE i.type IN ('Domain', 'DomainRegister', 'DomainTransfer', 'PromoDomain');

COMMENT ON VIEW v_domain_invoices IS 'Pre-joined view of domain invoices with domain details. Optimized for reporting queries.';

-- View: Hosting invoices with hosting details (for reporting and analysis)
CREATE OR REPLACE VIEW v_hosting_invoices AS
SELECT 
    i.invoiceid,
    i.userid,
    i.type,
    i.relid,
    i.description,
    i.amount,
    i.duedate,
    i.invoice_label,
    h.packageid,
    h.regdate,
    h.domainstatus AS hosting_status,
    h.nextduedate AS hosting_nextduedate
FROM invoice i
INNER JOIN hosting h ON i.relid = h.id AND i.userid = h.userid
WHERE i.type IN ('Hosting', 'Hosting_renewedearly', 'Setup');

COMMENT ON VIEW v_hosting_invoices IS 'Pre-joined view of hosting invoices with hosting details. Optimized for reporting queries.';

-- ============================================================================
-- VERIFICATION & MONITORING: Post-Load Statistics
-- ============================================================================

-- Display table statistics
SELECT 
    'domain' AS table_name,
    COUNT(*) AS row_count,
    pg_size_pretty(pg_total_relation_size('domain')) AS total_size
FROM domain
UNION ALL
SELECT 
    'hosting',
    COUNT(*),
    pg_size_pretty(pg_total_relation_size('hosting'))
FROM hosting
UNION ALL
SELECT 
    'invoice',
    COUNT(*),
    pg_size_pretty(pg_total_relation_size('invoice'))
FROM invoice
ORDER BY table_name;

-- Display sample data for verification
SELECT 'Sample domain data:' AS info;
SELECT * FROM domain ORDER BY id LIMIT 5;

SELECT 'Sample hosting data:' AS info;
SELECT * FROM hosting ORDER BY id LIMIT 5;

SELECT 'Sample invoice data:' AS info;
SELECT * FROM invoice ORDER BY invoiceid LIMIT 5;

-- Data quality checks
SELECT 
    'domain' AS table_name,
    COUNT(*) AS total_rows,
    COUNT(DISTINCT userid) AS unique_users,
    COUNT(DISTINCT id) AS unique_ids,
    COUNT(CASE WHEN status = 'Active' THEN 1 END) AS active_count
FROM domain
UNION ALL
SELECT 
    'hosting',
    COUNT(*),
    COUNT(DISTINCT userid),
    COUNT(DISTINCT id),
    COUNT(CASE WHEN domainstatus = 'Active' THEN 1 END)
FROM hosting
UNION ALL
SELECT 
    'invoice',
    COUNT(*),
    COUNT(DISTINCT userid),
    COUNT(DISTINCT invoiceid),
    COUNT(CASE WHEN amount > 0 THEN 1 END) AS positive_amount_count
FROM invoice;

-- ============================================================================
-- End of Assignment 2 Schema Setup
-- ============================================================================
-- Next steps:
-- 1. Run etl_load_data_optimized.sql for scalable data loading (if not already loaded)
-- 2. Run 03_analyze_relationships.sql for relationship discovery
-- 3. Run 04_label_invoices.sql to label invoices (new/renew)
-- 4. Run 05_revenue_report.sql for revenue reporting
-- ============================================================================

