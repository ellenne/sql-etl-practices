# Assignment 1 Complete Setup Script
# This script does everything needed to set up Assignment 1

Write-Host "=== Assignment 1 Setup ===" -ForegroundColor Green
Write-Host "" 

# Step 1: Create Database
Write-Host "Step 1: Creating database..." -ForegroundColor Yellow
docker exec -i billing_postgres psql -U postgres -c "DROP DATABASE IF EXISTS assignment_1_db;" 2>$null
docker exec -i billing_postgres psql -U postgres -c "CREATE DATABASE assignment_1_db;"
if ($LASTEXITCODE -ne 0) {
    Write-Host "Error: Failed to create database" -ForegroundColor Red
    exit 1
}

# Step 2: Load Schema and Data (assignment_1.sql includes both)
Write-Host "`nStep 2: Loading schema and data..." -ForegroundColor Yellow
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
Get-Content "$scriptDir\assignment_1.sql" | docker exec -i billing_postgres psql -U postgres -d assignment_1_db
if ($LASTEXITCODE -ne 0) {
    Write-Host "Error: Failed to load schema and data" -ForegroundColor Red
    exit 1
}

# Step 3: Verify
Write-Host "`nStep 3: Verifying data..." -ForegroundColor Yellow
docker exec billing_postgres psql -U postgres -d assignment_1_db -c "SELECT COUNT(*) AS currency_count FROM currency_d; SELECT COUNT(*) AS conversion_count FROM currency_conversion_f;"

# Step 4: Verify Functions
Write-Host "`nStep 4: Verifying functions..." -ForegroundColor Yellow
docker exec billing_postgres psql -U postgres -d assignment_1_db -c "\df"

Write-Host "`n=== Setup Complete ===" -ForegroundColor Green
Write-Host "Assignment 1 is ready to use!" -ForegroundColor Green
Write-Host "`nTo run examples:" -ForegroundColor Cyan
Write-Host "  Get-Content ASSIGNMENT_1/assignment_1_examples.sql | docker exec -i billing_postgres psql -U postgres -d assignment_1_db" -ForegroundColor White

