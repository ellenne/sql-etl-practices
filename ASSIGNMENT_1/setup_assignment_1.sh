#!/bin/bash
# Assignment 1 Complete Setup Script (Linux/Mac)
# This script does everything needed to set up Assignment 1

set -e  # Exit on error 

echo "=== Assignment 1 Setup ==="
echo ""

# Get script directory
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

# Step 1: Create Database
echo "Step 1: Creating database..."
docker exec -i billing_postgres psql -U postgres -c "DROP DATABASE IF EXISTS assignment_1_db;" || true
docker exec -i billing_postgres psql -U postgres -c "CREATE DATABASE assignment_1_db;"

# Step 2: Load Schema and Data (assignment_1.sql includes both)
echo ""
echo "Step 2: Loading schema and data..."
docker exec -i billing_postgres psql -U postgres -d assignment_1_db < "$SCRIPT_DIR/assignment_1.sql"

# Step 3: Verify
echo ""
echo "Step 3: Verifying data..."
docker exec billing_postgres psql -U postgres -d assignment_1_db -c "SELECT COUNT(*) AS currency_count FROM currency_d; SELECT COUNT(*) AS conversion_count FROM currency_conversion_f;"

# Step 4: Verify Functions
echo ""
echo "Step 4: Verifying functions..."
docker exec billing_postgres psql -U postgres -d assignment_1_db -c "\df"

echo ""
echo "=== Setup Complete ==="
echo "Assignment 1 is ready to use!"
echo ""
echo "To run examples:"
echo "  docker exec -i billing_postgres psql -U postgres -d assignment_1_db < ASSIGNMENT_1/assignment_1_examples.sql"

