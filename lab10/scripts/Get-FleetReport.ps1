#requires -Version 7.0
param(
    [string]$InputPath = (Join-Path $PSScriptRoot "../staff-messy.csv"),
    [string]$OutputDir = (Join-Path $PSScriptRoot "../output")
)
$ErrorActionPreference = "Stop"

# Collect live system information
$os = Get-CimInstance Win32_OperatingSystem
$pc = Get-CimInstance Win32_ComputerSystem
$disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"
$system = [PSCustomObject]@{
    Hostname     = $env:COMPUTERNAME
    OS           = $os.Caption
    OSVersion    = $os.Version
    MemoryGB     = [math]::Round($pc.TotalPhysicalMemory / 1GB, 2)
    FreeDiskGB   = [math]::Round($disk.FreeSpace / 1GB, 2)
    Uptime       = ((Get-Date) - $os.LastBootUpTime).ToString()
    LoggedOnUser = $pc.UserName
}

# Import, clean, validate and join staff data
$staff = @(Import-Csv -LiteralPath $InputPath)
$seen = @{}
$duplicates = 0
$clean = @(foreach ($row in $staff) {
    $id = ([string]$row.EmployeeID).Trim()
    $name = ([string]$row.Name).Trim()
    $department = ([string]$row.Department).Trim()
    $date = ([string]$row.StartDate).Trim()
    $issues = @()
    $key = $row | ConvertTo-Json -Compress
    if ($seen.ContainsKey($key)) {
        $duplicates++
        continue
    }
    $seen[$key] = $true
    switch ($department.ToLowerInvariant()) {
        "it" { $department = "IT" }
        "information technology" { $department = "IT" }
        "hr" { $department = "HR" }
        "human resources" { $department = "HR" }
        "finance" { $department = "Finance" }
        "" {
            $department = "Unknown"
            $issues += "Missing department"
        }
        default { $issues += "Unknown department" }
    }
    if (-not $id) { $issues += "Missing employee ID" }
    if (-not $name) { $issues += "Missing name" }
    $parsedDate = [datetime]::MinValue
    $validDate = [datetime]::TryParseExact(
        $date,
        [string[]]@("yyyy-MM-dd", "dd/MM/yyyy"),
        [cultureinfo]::InvariantCulture,
        [System.Globalization.DateTimeStyles]::None,
        [ref]$parsedDate
    )
    if ($validDate) {
        $date = $parsedDate.ToString("yyyy-MM-dd")
    }
    else { $issues += "Invalid or missing date" }
    $status = if ($issues.Count -eq 0) { "Valid" } else { "Flagged" }
    [PSCustomObject]@{
        EmployeeID   = $id
        Name         = $name
        Department   = $department
        StartDate    = $date
        Status       = $status
        Issues       = $issues -join "; "
        Hostname     = $system.Hostname
        OS           = $system.OS
        OSVersion    = $system.OSVersion
        MemoryGB     = $system.MemoryGB
        FreeDiskGB   = $system.FreeDiskGB
        Uptime       = $system.Uptime
        LoggedOnUser = $system.LoggedOnUser
    }
})

# Sort, filter and group
$clean = @($clean | Sort-Object Department, Name)
$valid = @($clean | Where-Object Status -eq "Valid")
$flagged = @($clean | Where-Object Status -eq "Flagged")
$groups = $clean | Group-Object Department
New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
$csvPath = Join-Path $OutputDir "fleet-clean.csv"
$clean | Export-Csv -LiteralPath $csvPath -NoTypeInformation -Encoding utf8

# Generate grouped HTML report
$style = @"
<style>
body { font-family: Arial, sans-serif; margin: 40px; background: #f4f6f9; color: #243447; }
h1, h2 { color: #17365d; }
table { border-collapse: collapse; width: 100%; background: white; margin-bottom: 25px; }
th { background: #17365d; color: white; }
td, th { border: 1px solid #ccc; padding: 10px; text-align: left; }
tr:nth-child(even) { background: #eef2f7; }
</style>
"@
$body = @(
    "<h1>Fleet Report</h1>"
    "<p>Generated: $(Get-Date)</p>"
    "<h2>System Information</h2>"
    ($system | ConvertTo-Html -Fragment -As List)
    "<h2>Data Quality Summary</h2>"
    "<p>Original rows: $($staff.Count)</p>"
    "<p>Duplicates removed: $duplicates</p>"
    "<p>Valid rows: $($valid.Count)</p>"
    "<p>Flagged rows: $($flagged.Count)</p>"
    "<h2>Staff by Department</h2>"
)
foreach ($group in $groups) {
    $heading = [System.Net.WebUtility]::HtmlEncode($group.Name)
    $body += "<h2>$heading ($($group.Count) records)</h2>"
    $body += $group.Group |
        Select-Object EmployeeID, Name, Department, StartDate, Status, Issues |
        ConvertTo-Html -Fragment
}
$body += "<h2>Flagged Records</h2>"
$body += $flagged |
    Select-Object EmployeeID, Name, Department, Issues |
    ConvertTo-Html -Fragment
$htmlPath = Join-Path $OutputDir "fleet-report.html"
ConvertTo-Html -Title "Fleet Report" -Head $style -Body ($body -join "`n") |
    Set-Content -LiteralPath $htmlPath -Encoding utf8
Write-Host "Fleet report generated successfully!" -ForegroundColor Green
Write-Host "Original rows: $($staff.Count)"
Write-Host "Duplicates removed: $duplicates"
Write-Host "Valid rows: $($valid.Count)"
Write-Host "Flagged rows: $($flagged.Count)"
Write-Host "Exported rows: $($clean.Count)"
Write-Host "CSV: $csvPath"
Write-Host "HTML: $htmlPath"
