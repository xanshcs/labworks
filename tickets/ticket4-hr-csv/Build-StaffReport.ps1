
<#
.SYNOPSIS
    Cleans the HR staff export and builds a report by department.

.DESCRIPTION
    Removes duplicates by email, normalises names, departments
    and dates, and flags records with invalid or missing fields.

.PARAMETER InputPath
    Path to the source CSV.

.PARAMETER OutputDir
    Directory for the cleaned CSV and HTML report.

.EXAMPLE
    .\Build-StaffReport.ps1 -InputPath .\input\staff-raw.csv -OutputDir .\output
#>

param(
    [Parameter(Mandatory)][string]$InputPath,
    [Parameter(Mandatory)][string]$OutputDir
)

if (-not (Test-Path -LiteralPath $InputPath -PathType Leaf)) {
    Write-Error "Input file not found: $InputPath"
    exit 1
}

$rows = @(Import-Csv -LiteralPath $InputPath -Encoding UTF8)
$seen = @{}
$duplicates = 0
$flagged = 0

$culture = [System.Globalization.CultureInfo]::InvariantCulture
$formats = [string[]]@('yyyy-MM-dd', 'dd.MM.yyyy', 'M/d/yyyy')

$departments = @{
    'it' = 'IT'
    'i.t.' = 'IT'
    'information technology' = 'IT'
    'hr' = 'HR'
    'human resources' = 'HR'
    'fin' = 'Finance'
    'finance' = 'Finance'
    'sales' = 'Sales'
    'ops' = 'Operations'
    'operations' = 'Operations'
}

$clean = @(foreach ($row in $rows) {

    $email = ([string]$row.Email).Trim().ToLowerInvariant()

    if ($email -and $seen.ContainsKey($email)) {
        $duplicates++
        continue
    }

    if ($email) {
        $seen[$email] = $true
    }

    $issues = @()

    $name = ([string]$row.FullName).Trim() -replace '\s+', ' '
    $name = $culture.TextInfo.ToTitleCase($name.ToLowerInvariant())

    $dept = ([string]$row.Department).Trim().ToLowerInvariant()

    if ($departments.ContainsKey($dept)) {
        $dept = $departments[$dept]
    } else {
        $issues += 'Missing or unknown department'
        if (-not $dept) {
            $dept = 'Unknown'
        }
    }

    $date = ([string]$row.HireDate).Trim()

    try {
        $date = [datetime]::ParseExact(
            $date, $formats, $culture,
            [System.Globalization.DateTimeStyles]::None
        ).ToString('yyyy-MM-dd')
    } catch {
        $issues += 'Invalid hire date'
    }

    if (-not $name) {
        $issues += 'Missing name'
    }

    if ($email -notmatch '^[^@\s]+@[^@\s]+\.[^@\s]+$') {
        $issues += 'Missing or invalid email'
    }

    if (-not $row.EmployeeID) {
        $issues += 'Missing employee ID'
    }

    if (-not $row.Position) {
        $issues += 'Missing position'
    }

    if ($row.Salary -notmatch '^\d+$') {
        $issues += 'Invalid salary'
    }

    $status = 'OK'

    if ($issues.Count -gt 0) {
        $status = 'FLAGGED'
        $flagged++
    }

    [PSCustomObject]@{
        EmployeeID = $row.EmployeeID
        FullName   = $name
        Email      = $email
        Department = $dept
        Position   = $row.Position
        HireDate   = $date
        Salary     = $row.Salary
        Status     = $status
        Issues     = ($issues -join '; ')
    }
})

$clean = @($clean | Sort-Object Department, FullName)

New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null

$clean | Export-Csv `
    -LiteralPath (Join-Path $OutputDir 'staff-clean.csv') `
    -NoTypeInformation -Encoding UTF8

$groups = $clean | Group-Object Department

$summary = foreach ($group in $groups) {
    [PSCustomObject]@{
        Department = $group.Name
        Employees = $group.Count
        TotalSalary = ($group.Group |
            Measure-Object -Property Salary -Sum).Sum
        Flagged = @($group.Group |
            Where-Object Status -eq 'FLAGGED').Count
    }
}

$body = "<h1>HR Staff Report</h1>"
$body += "<p>Rows in: $($rows.Count)</p>"
$body += "<p>Duplicates removed: $duplicates</p>"
$body += "<p>Rows flagged: $flagged</p>"
$body += "<p>Rows out: $($clean.Count)</p>"
$body += "<h2>Department Summary (KZT)</h2>"
$body += ($summary | ConvertTo-Html -Fragment | Out-String)

foreach ($group in $groups) {
    $body += "<h2>$($group.Name) - $($group.Count) employees</h2>"
    $body += ($group.Group |
        ConvertTo-Html -Fragment | Out-String)
}

$style = @'
<style>
body { font-family: Arial, sans-serif; margin: 30px; color: #222; }
h1, h2 { color: #174a70; }
table { border-collapse: collapse; width: 100%; margin-bottom: 25px; }
th { background: #174a70; color: white; }
td, th { border: 1px solid #ccc; padding: 8px; text-align: left; }
tr:nth-child(even) { background: #f2f5f8; }
</style>
'@

ConvertTo-Html -Title 'HR Staff Report' -Head $style -Body $body |
    Set-Content -LiteralPath (Join-Path $OutputDir 'staff-report.html') -Encoding UTF8

Write-Host "Rows in: $($rows.Count)"
Write-Host "Duplicates removed: $duplicates"
Write-Host "Rows flagged as unrepairable: $flagged"
Write-Host "Rows out: $($clean.Count)"
Write-Host "Report saved to: $OutputDir"

exit 0
