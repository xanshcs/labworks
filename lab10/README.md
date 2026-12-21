# Lab 10 — The fleet report

**Student:** Khanshaiym  
**Pair:** [Partner's name]  
**Driver first half:** [Name]  
**Machine:** Windows 11 Enterprise LTSC Evaluation VM  
**Date:** 21.12.2026

## What I did

I installed PowerShell 7 and collected live system information using `Get-CimInstance`.

The original staff CSV supplied by the instructor was unavailable, so I created a sample CSV containing the four types of data problems described in the laboratory instructions.

I inspected the input before writing the cleaning logic using `Import-Csv`, `Group-Object`, `Where-Object` and `Sort-Object`.

I created a PowerShell script that collects system information, removes duplicate records, standardizes department names, validates required fields, normalizes dates and flags unrepairable records.

The script combines staff records with the current machine's information and exports the results to CSV and HTML.

### How to run

Open PowerShell 7 in the lab folder and execute:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\scripts\Get-FleetReport.ps1
```

The script uses `$PSScriptRoot` to locate its input and output directories independently of the current working directory.

## Input problems

| Problem | Example | Solution |
|---|---|---|
| Duplicate record | Employee 101 | Removed and counted |
| Inconsistent department | it, Information Technology | Converted to IT |
| Inconsistent department | hr, Human Resources | Converted to HR |
| Inconsistent capitalization | FINANCE | Converted to Finance |
| Missing name | Employee 107 | Flagged |
| Missing department | Employee 108 | Assigned Unknown and flagged |
| Different date format | 15/07/2024 | Converted to 2024-07-15 |
| Invalid date | Employee 110 | Flagged |

## Result

### System information

| Property | Value |
|---|---|
| Hostname | DESKTOP-158NJR3 |
| OS | Windows 11 Enterprise LTSC Evaluation |
| OS version | 10.0.26100 |
| RAM | 6 GB |
| Free disk space | 36.13 GB |
| Uptime | 1 day, 1 hour, 13 minutes |
| Logged-on user | Khanshaiym |

### Data cleaning results

| Metric | Count |
|---|---:|
| Original rows | 12 |
| Duplicates removed | 1 |
| Valid rows | 8 |
| Flagged rows | 3 |
| Total output records | 11 |

The three unrepairable records were retained and marked as Flagged. No invalid records were silently discarded.

### Department grouping

| Department | Records |
|---|---:|
| Finance | 3 |
| HR | 3 |
| IT | 4 |
| Unknown | 1 |

The HTML report displays system information, data quality statistics, employees grouped by department and a separate table of flagged records.

## What did not work the first time

Initially, the Windows VM had PowerShell 5.1 instead of PowerShell 7.

I attempted to install PowerShell 7 using winget, but the command was not recognized. I also attempted to retrieve the installer URL automatically, but the URL was empty.

I solved the problem by downloading the PowerShell MSI installer directly and installing PowerShell 7 inside the Windows VM.

## Evidence

- [Original sample CSV](staff-messy.csv) — input data containing intentional errors.
- [PowerShell script](scripts/Get-FleetReport.ps1) — automated data collection, cleaning and reporting.
- [Clean CSV](output/fleet-clean.csv) — processed staff and system records.
- [HTML report](output/fleet-report.html) — report grouped by department.
