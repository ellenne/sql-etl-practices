#!/bin/bash
# Assignment 2 Complete Setup Script (Linux/Mac) 
# This script does everything needed to set up Assignment 2

set -e  # Exit on error

echo "=== Assignment 2 Setup ==="
echo ""

# Get script directory
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
OUTPUT_DIR="$(dirname "$SCRIPT_DIR")"

# Step 1: Preprocess CSV Data (Transparent ETL preprocessing - handles data quality)
if [ ! -f "$OUTPUT_DIR/team-blue-data-engineer-assignments-original/Assignment_2/invoice_fixed.csv" ]; then
    # Try using Python if available
    if command -v python3 &> /dev/null; then
        python3 -c "
import csv
import sys

input_file = '$OUTPUT_DIR/team-blue-data-engineer-assignments-original/Assignment_2/invoice.csv'
output_file = '$OUTPUT_DIR/team-blue-data-engineer-assignments-original/Assignment_2/invoice_fixed.csv'

try:
    with open(input_file, 'r', encoding='utf-8', errors='ignore') as infile, \
         open(output_file, 'w', encoding='utf-8', newline='') as outfile:
        reader = csv.reader(infile)
        writer = csv.writer(outfile, quoting=csv.QUOTE_MINIMAL)
        
        header = next(reader)
        writer.writerow(header)
        
        row_count = 0
        error_count = 0
        
        for row in reader:
            row_count += 1
            if len(row) == 8:
                writer.writerow(row)
            elif len(row) > 8:
                invoiceid = row[0]
                userid = row[1]
                type_val = row[2]
                relid = row[3]
                description = ','.join(row[4:len(row)-3])
                amount = row[len(row)-3]
                duedate = row[len(row)-2]
                invoice_label = row[len(row)-1] if len(row) > 7 else ''
                writer.writerow([invoiceid, userid, type_val, relid, description, amount, duedate, invoice_label])
                error_count += 1
            else:
                while len(row) < 8:
                    row.append('')
                writer.writerow(row)
                error_count += 1
        
        print(f'Processed {row_count} rows')
        print(f'Fixed {error_count} rows')
except Exception as e:
    print(f'Error: {e}', file=sys.stderr)
    sys.exit(1)
"
        # CSV preprocessing completed successfully
    else
        echo "Error: Python3 required for CSV preprocessing. Please install Python3 or preprocess CSV manually."
        exit 1
    fi
fi

# Step 2: Create Database
echo ""
echo "Step 2: Creating database..."
docker exec -i billing_postgres psql -U postgres -c "DROP DATABASE IF EXISTS assignment_2_db;" || true
docker exec -i billing_postgres psql -U postgres -c "CREATE DATABASE assignment_2_db;"

# Step 3: Load Schema
echo ""
echo "Step 3: Loading schema..."
docker exec -i billing_postgres psql -U postgres -d assignment_2_db < "$SCRIPT_DIR/assignment_2.sql"

# Step 4: Load Data (ETL)
echo ""
echo "Step 4: Loading data (ETL)..."
docker exec -i billing_postgres psql -U postgres -d assignment_2_db < "$SCRIPT_DIR/etl_load_data_optimized.sql"

# Step 5: Verify
echo ""
echo "Step 5: Verifying data..."
docker exec billing_postgres psql -U postgres -d assignment_2_db -c "SELECT 'domain' AS table_name, COUNT(*) AS row_count FROM domain UNION ALL SELECT 'hosting', COUNT(*) FROM hosting UNION ALL SELECT 'invoice', COUNT(*) FROM invoice ORDER BY table_name;"

echo ""
echo "=== Setup Complete ==="
echo "Assignment 2 is ready to use!"

