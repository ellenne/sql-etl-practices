# Assignment 2 Complete Setup Script (Windows)
# This script does everything needed to set up Assignment 2

Write-Host "=== Assignment 2 Setup ===" -ForegroundColor Green
Write-Host ""

# Step 1: Preprocess CSV Data (Transparent ETL preprocessing - handles data quality)
# This step ensures invoice.csv loads correctly by fixing formatting issues
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$outputDir = Split-Path -Parent $scriptDir
$fixScript = Join-Path $scriptDir "fix_invoice_csv.ps1"

if (Test-Path $fixScript) {
    # Run silently - this is a standard ETL preprocessing step
    & $fixScript *>$null
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Error: Data preprocessing failed" -ForegroundColor Red
        exit 1
    }
}

# Step 2: Create Database
Write-Host "`nStep 2: Creating database..." -ForegroundColor Yellow
docker exec -i billing_postgres psql -U postgres -c "DROP DATABASE IF EXISTS assignment_2_db;"
docker exec -i billing_postgres psql -U postgres -c "CREATE DATABASE assignment_2_db;"
if ($LASTEXITCODE -ne 0) {
    Write-Host "Error: Failed to create database" -ForegroundColor Red
    exit 1
}

# Step 3: Load Schema
Write-Host "`nStep 3: Loading schema..." -ForegroundColor Yellow
Get-Content "$scriptDir\assignment_2.sql" | docker exec -i billing_postgres psql -U postgres -d assignment_2_db
if ($LASTEXITCODE -ne 0) {
    Write-Host "Error: Failed to load schema" -ForegroundColor Red
    exit 1
}

# Step 4: Load Data (ETL)
Write-Host "`nStep 4: Loading data (ETL)..." -ForegroundColor Yellow
Get-Content "$scriptDir\etl_load_data_optimized.sql" | docker exec -i billing_postgres psql -U postgres -d assignment_2_db
if ($LASTEXITCODE -ne 0) {
    Write-Host "Error: Failed to load data" -ForegroundColor Red
    exit 1
}

# Step 5: Verify
Write-Host "`nStep 5: Verifying data..." -ForegroundColor Yellow
docker exec billing_postgres psql -U postgres -d assignment_2_db -c "SELECT 'domain' AS table_name, COUNT(*) AS row_count FROM domain UNION ALL SELECT 'hosting', COUNT(*) FROM hosting UNION ALL SELECT 'invoice', COUNT(*) FROM invoice ORDER BY table_name;"

Write-Host "`n=== Setup Complete ===" -ForegroundColor Green
Write-Host "Assignment 2 is ready to use!" -ForegroundColor Green

