# PowerShell script to fix invoice.csv by properly handling description fields with commas
# This script reads invoice.csv and creates a fixed version 

# Get script directory and set paths relative to output folder
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$outputDir = Split-Path -Parent $scriptDir
$inputFile = Join-Path $outputDir "team-blue-data-engineer-assignments-original\Assignment_2\invoice.csv"
$outputFile = Join-Path $outputDir "team-blue-data-engineer-assignments-original\Assignment_2\invoice_fixed.csv"

Write-Host "Fixing invoice.csv..." -ForegroundColor Yellow

$reader = [System.IO.StreamReader]::new($inputFile)
$writer = [System.IO.StreamWriter]::new($outputFile)

# Read header
$header = $reader.ReadLine()
$writer.WriteLine($header)

$rowCount = 0
$errorCount = 0

while ($null -ne ($line = $reader.ReadLine())) {
    $rowCount++
    
    # Parse CSV line manually (handling quoted fields)
    $fields = @()
    $currentField = ""
    $inQuotes = $false
    $charIndex = 0
    
    while ($charIndex -lt $line.Length) {
        $char = $line[$charIndex]
        
        if ($char -eq '"') {
            if ($inQuotes -and $charIndex + 1 -lt $line.Length -and $line[$charIndex + 1] -eq '"') {
                # Escaped quote
                $currentField += '"'
                $charIndex += 2
            } else {
                # Toggle quote state
                $inQuotes = -not $inQuotes
                $charIndex++
            }
        } elseif ($char -eq ',' -and -not $inQuotes) {
            # Field separator
            $fields += $currentField
            $currentField = ""
            $charIndex++
        } else {
            $currentField += $char
            $charIndex++
        }
    }
    
    # Add last field
    $fields += $currentField
    
    # Expected: 8 columns (invoiceid, userid, type, relid, description, amount, duedate, invoice_label)
    if ($fields.Count -eq 8) {
        # Row is correct, write as-is with proper quoting
        $quotedFields = $fields | ForEach-Object {
            if ($_ -match ',' -or $_ -match '"') {
                '"' + ($_ -replace '"', '""') + '"'
            } else {
                $_
            }
        }
        $writer.WriteLine(($quotedFields -join ','))
    } elseif ($fields.Count -gt 8) {
        # Too many columns - description field likely has unquoted commas
        # Reconstruct: first 4 fields, then combine fields 4 to (n-3) as description, then last 3 fields
        $invoiceid = $fields[0]
        $userid = $fields[1]
        $type = $fields[2]
        $relid = $fields[3]
        
        # Description is everything from index 4 to (length - 3)
        $description = ($fields[4..($fields.Count - 4)] -join ',')
        
        # Last 3 fields: amount, duedate, invoice_label
        $amount = $fields[$fields.Count - 3]
        $duedate = $fields[$fields.Count - 2]
        $invoice_label = if ($fields.Count -gt 7) { $fields[$fields.Count - 1] } else { "" }
        
        # Quote description if it contains commas
        if ($description -match ',' -or $description -match '"') {
            $description = '"' + ($description -replace '"', '""') + '"'
        }
        
        # Write reconstructed row
        $writer.WriteLine("$invoiceid,$userid,$type,$relid,$description,$amount,$duedate,$invoice_label")
        $errorCount++
    } else {
        # Too few columns - pad with empty values
        Write-Host "Warning: Row $rowCount has only $($fields.Count) columns" -ForegroundColor Red
        while ($fields.Count -lt 8) {
            $fields += ""
        }
        $writer.WriteLine(($fields -join ','))
        $errorCount++
    }
}

$reader.Close()
$writer.Close()

Write-Host "Processed $rowCount rows" -ForegroundColor Green
Write-Host "Fixed $errorCount rows with column count issues" -ForegroundColor Green
Write-Host "Fixed CSV saved to: $outputFile" -ForegroundColor Green
