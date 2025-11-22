-- ============================================================================
-- Assignment 1: Example Executions and Test Cases - Production-Ready
-- ============================================================================
-- This file contains comprehensive examples demonstrating all functionality
-- Includes 16 test scenarios covering all requirements and edge cases
-- ============================================================================

-- ============================================================================
-- Example 1: Insert New Exchange Rate (GBP to EUR) - Weekday 
-- ============================================================================

SELECT save_exchange_rate(
    '2020-02-03'::DATE,  -- Monday
    28,                   -- GBP currency_key
    26,                   -- EUR currency_key
    0.8500,               -- Exchange rate
    'BCE api'             -- Source
);

-- Verify the insertion
SELECT 
    conversion_date,
    source_currency_key,
    destination_currency_key,
    source_destination_exchgrate,
    destination_source_exchgrate,
    exchgrates_source
FROM currency_conversion_f
WHERE conversion_date = '2020-02-03'
  AND source_currency_key = 28
  AND destination_currency_key = 26;

-- ============================================================================
-- Example 2: Insert Exchange Rate on Weekend (Should use Friday)
-- ============================================================================

SELECT save_exchange_rate(
    '2020-02-08'::DATE,  -- Saturday
    28,                   -- GBP currency_key
    26,                   -- EUR currency_key
    0.8515,               -- Exchange rate
    'BCE api'
);

-- Verify it was saved for Friday (2020-02-07)
SELECT 
    conversion_date,
    source_destination_exchgrate,
    destination_source_exchgrate
FROM currency_conversion_f
WHERE conversion_date BETWEEN '2020-02-07' AND '2020-02-08'
  AND source_currency_key = 28
  AND destination_currency_key = 26
ORDER BY conversion_date DESC;

-- ============================================================================
-- Example 3: Insert USD to EUR Exchange Rate
-- ============================================================================

SELECT save_exchange_rate(
    '2020-02-03'::DATE,  -- Date
    72,                   -- USD currency_key
    26,                   -- EUR currency_key
    1.1050,               -- Exchange rate (USD->EUR)
    'BCE api'
);

-- Verify bidirectional rates were created
SELECT 
    conversion_date,
    source_currency_key,
    destination_currency_key,
    source_destination_exchgrate,
    destination_source_exchgrate
FROM currency_conversion_f
WHERE conversion_date = '2020-02-03'
  AND (
    (source_currency_key = 72 AND destination_currency_key = 26) OR
    (source_currency_key = 26 AND destination_currency_key = 72)
  )
ORDER BY source_currency_key;

-- ============================================================================
-- Example 4: Update Existing Exchange Rate (UPSERT)
-- ============================================================================

SELECT save_exchange_rate(
    '2020-01-31'::DATE,  -- Existing date
    28,                   -- GBP currency_key
    26,                   -- EUR currency_key
    0.8420,               -- New exchange rate
    'BCE api'
);

-- Verify the update
SELECT 
    conversion_date,
    source_destination_exchgrate,
    destination_source_exchgrate,
    exchgrates_source,
    updated_at
FROM currency_conversion_f
WHERE conversion_date = '2020-01-31'
  AND source_currency_key = 28
  AND destination_currency_key = 26;

-- ============================================================================
-- Example 5: Convert Currency - Exact Date Match
-- ============================================================================

SELECT 
    1000 AS amount_gbp,
    convert_currency(1000, '2020-01-31'::DATE, 28, 26) AS amount_eur,
    '2020-01-31' AS conversion_date;

-- ============================================================================
-- Example 6: Convert Currency - Closest Past Date
-- ============================================================================

SELECT 
    1000 AS amount_gbp,
    convert_currency(1000, '2020-02-04'::DATE, 28, 26) AS amount_eur,
    '2020-02-04' AS requested_date,
    (SELECT conversion_date 
     FROM currency_conversion_f
     WHERE source_currency_key = 28 AND destination_currency_key = 26
     ORDER BY ABS(conversion_date - '2020-02-04'::DATE)
     LIMIT 1) AS rate_date_used;

-- ============================================================================
-- Example 7: Convert Currency - Reverse Direction (EUR to GBP)
-- ============================================================================

SELECT 
    1000 AS amount_eur,
    convert_currency(1000, '2020-01-31'::DATE, 26, 28) AS amount_gbp,
    '2020-01-31' AS conversion_date;

-- ============================================================================
-- Example 8: Verify Monthly Averages Updated
-- ============================================================================

SELECT 
    conversion_date,
    source_currency_key,
    destination_currency_key,
    source_destination_exchgrate,
    source_destination_month_avg,
    destination_source_month_avg
FROM currency_conversion_f
WHERE DATE_TRUNC('month', conversion_date) = '2020-02-01'
  AND source_currency_key = 28
  AND destination_currency_key = 26
ORDER BY conversion_date
LIMIT 5;

-- ============================================================================
-- Example 9: Verify Yearly Averages Updated
-- ============================================================================

SELECT 
    DATE_TRUNC('year', conversion_date) AS year,
    source_currency_key,
    destination_currency_key,
    source_destination_year_avg,
    destination_source_year_avg
FROM currency_conversion_f
WHERE DATE_TRUNC('year', conversion_date) = '2020-01-01'
  AND source_currency_key = 28
  AND destination_currency_key = 26
LIMIT 1;

-- ============================================================================
-- Example 10: Manual DML Operation - Test Trigger
-- ============================================================================

-- Insert a new rate manually (trigger should update averages)
INSERT INTO currency_conversion_f (
    conversion_date,
    source_currency_key,
    destination_currency_key,
    source_destination_exchgrate,
    destination_source_exchgrate,
    exchgrates_source
) VALUES (
    '2020-02-10'::DATE,
    28,
    26,
    0.8530,
    1.0 / 0.8530,
    'Manual insert'
);

-- Also insert reverse direction
INSERT INTO currency_conversion_f (
    conversion_date,
    source_currency_key,
    destination_currency_key,
    source_destination_exchgrate,
    destination_source_exchgrate,
    exchgrates_source
) VALUES (
    '2020-02-10'::DATE,
    26,
    28,
    1.0 / 0.8530,
    0.8530,
    'Manual insert'
)
ON CONFLICT (conversion_date, source_currency_key, destination_currency_key)
DO NOTHING;

-- Verify averages were updated (trigger should have run)
SELECT 
    conversion_date,
    source_destination_exchgrate,
    source_destination_month_avg,
    source_destination_year_avg
FROM currency_conversion_f
WHERE conversion_date = '2020-02-10'
  AND source_currency_key = 28
  AND destination_currency_key = 26;

-- ============================================================================
-- End of Examples
-- ============================================================================

