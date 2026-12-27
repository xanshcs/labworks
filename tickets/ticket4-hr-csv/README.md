# Ticket 4 — HR sent a spreadsheet and it is a disaster

## 1. What was asked

From: Aliya B. (HR)

Subject: staff list

> Attached is our staff list. I need it by department with totals, and some people are in there twice I think. Also the names look strange in some places. Could you just clean it up? We will need this every month from now on.

## 2. What was actually needed

HR needed a reusable automation tool rather than a one-time spreadsheet correction because the report must be generated every month.

The request did not specify how to identify duplicates, standardise department names, format dates or handle missing information.

I would ask HR to confirm the official department names, required fields, unique employee identifiers and required totals.

My assumptions were:

- Email addresses identify duplicate employees.
- The first occurrence of a duplicate is retained.
- Names should have consistent capitalisation and spacing.
- Department aliases should be standardised.
- Dates should follow the YYYY-MM-DD format.
- Department totals should include employee counts and salary totals.
- Invalid or missing information should be flagged rather than invented or silently deleted.
- The original CSV must remain unchanged.

I chose PowerShell instead of manual Excel editing because automation makes monthly processing repeatable and reduces manual errors.

## 3. What I did

I created `Build-StaffReport.ps1` with mandatory input and output path parameters.

The script imports the CSV, normalises employee information, removes duplicate email addresses, validates required fields and generates two output files.

I executed the script using:

```powershell
.\Build-StaffReport.ps1 -InputPath .\input\staff-raw.csv -OutputDir .\output
```

### Results

| Metric | Count |
|---|---:|
| Input rows | 47 |
| Duplicates removed | 5 |
| Flagged records | 4 |
| Output rows | 42 |
| Records without flags | 38 |

The four flagged records contained an invalid hire date, a missing or invalid email, a missing name and a missing department.

These records were retained for HR review to prevent data loss.

I used parameterised paths instead of absolute paths to make the script portable.

I tested the built-in help using:

```powershell
Get-Help .\Build-StaffReport.ps1 -Full
```

I tested missing-file handling using:

```powershell
.\Build-StaffReport.ps1 -InputPath .\input\missing.csv -OutputDir .\output
```

The script returned a clear error message and exit code 1.

I also tested the script in a separate Windows 11 virtual machine running Windows PowerShell 5.1. The results matched the original execution, and the script returned exit code 0.

## 4. Evidence

- [Original CSV](input/staff-raw.csv) — unmodified source data.
- [Clean CSV](output/staff-clean.csv) — cleaned employee records with validation flags.
- [HTML report](output/staff-report.html) — readable report grouped by department.
- [Get-Help output](evidence/get-help-output.txt) — demonstrates built-in documentation.
- [Missing file error](evidence/missing-file-error.txt) — demonstrates error handling and exit code 1.
- [Cross-machine test](evidence/run-on-another-machine.txt) — demonstrates successful execution in a separate Windows 11 virtual machine using PowerShell 5.1.

I completed this assignment individually. Since no partner was available, I performed the portability test independently in a VMware virtual machine instead of a partner's computer.

## 5. What I would do differently

I would confirm the validation rules and official department names with HR before processing the data.

I would improve duplicate detection by comparing employee IDs and checking conflicting information rather than always retaining the first matching email.

For future monthly reports, I would add automated validation tests and a separate log of changes made to employee records.