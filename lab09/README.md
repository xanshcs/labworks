# Lab 9 — The help-system scavenger hunt

## Q1
**Answer:** Stop-Service; the -Force parameter.
**Path:** `Get-Command *service*` → `Get-Command -Noun Service` → `Get-Help Stop-Service -Examples` → `Get-Help Stop-Service -Parameter *`

## Q2
**Answer:** `Get-Command -Noun Process`
**Path:** `Get-Help Get-Command -Parameter Noun` → `Get-Command -Noun Process`

## Q3
**Answer:** -Recurse goes into subfolders; -Depth limits how many levels.
**Path:** `Get-Help Get-ChildItem -Parameter *Depth*` → `Get-Help Get-ChildItem -Parameter *Recurse*`

## Q4
**Answer:** `Get-ChildItem -Hidden` (or `-Attributes Hidden`). -Force is not enough: it shows hidden files together with normal ones.
**Path:** `Get-Help Get-ChildItem -Parameter Attributes` → `Get-Help Get-ChildItem -Examples` → `Get-Help Get-ChildItem -Parameter Hidden` → `Get-ChildItem -Path $HOME -Hidden`

## Q5
**Answer:** ? → Where-Object, % → ForEach-Object, sort → Sort-Object
**Path:** `Get-Help Get-Alias -Examples` → `Get-Alias -Name ?, %, sort` (dead end: extra aliases h and r appeared, because ? is a wildcard for any single character) → `Get-Help Get-Alias -Parameter Name` → `Get-Alias -Definition Where-Object, ForEach-Object, Sort-Object`

## Q6
**Answer:** Get-Content with -Tail (alias -Last), e.g. `Get-Content <file> -Tail 10`. -TotalCount (-Head) does the opposite.
**Path:** `Get-Command *content*` → `Get-Help Get-Content -Parameter *`

## Q7
**Answer:** about_Comparison_Operators; -ceq is the case-sensitive equality operator (the c prefix makes a comparison case-sensitive).
**Path:** `Get-Help about_*comparison*` → `Get-Help about_*comparison* | Out-String -Stream | Select-String "case"` (dead end: printed the whole topic; the answer was in the "Common features" section)

## Q8
**Answer:** WorkingSet64 (alias WS) is the physical memory the process uses.
**Path:** `Get-Process | Get-Member *memory*` (dead end: no working set in the list) → `Get-Help Get-Process -Parameter *` (dead end: cmdlet parameters, not object properties) → `Get-Process | Get-Member -MemberType AliasProperty` → `Get-Process | Select-Object -First 5 -Property Name, WorkingSet64`

## Q9
**Answer:** `Get-Process | Sort-Object -Property CPU -Descending | Select-Object -First 5 -Property Name, CPU`
**Path:** `Get-Help Sort-Object -Examples` → `Get-Help Select-Object -Examples` → `Get-Process | Get-Member CPU` → the pipeline above

## Q10
**Answer:** Test-Connection with -TcpPort (its help says it tries a TCP connection and returns $true/$false). Also Test-NetConnection with -Port (alias RemotePort), but its help is only partial on my machine.
**Path:** `Get-Command -Verb Test` → `Get-Help Test-NetConnection -Parameter *Port*` → `Get-Help Test-Connection -Parameter *Port*` → `Get-Help Test-NetConnection -Examples` (dead end: help files not found)

## Q11
**Answer:** Import-Csv; the -Delimiter parameter, e.g. `Import-Csv file.csv -Delimiter ';'`. Alternative: -UseCulture.
**Path:** `Get-Command *csv*` → `Get-Help Import-Csv -Examples` → `Get-Help Import-Csv -Parameter *Delim*`

## Q12
**Answer:** MachinePolicy = Undefined, UserPolicy = Undefined, Process = Undefined, CurrentUser = Undefined, LocalMachine = RemoteSigned; effective policy: RemoteSigned. Scopes are explained in about_Execution_Policies.
**Path:** `Get-Command *ExecutionPolicy*` → `Get-Help Get-ExecutionPolicy -Examples` → `Get-Help Get-ExecutionPolicy -Parameter List` → `Get-ExecutionPolicy -List` → `Get-ExecutionPolicy` → `Get-Help about_* | Where-Object Name -like '*execution*'` → `Get-Help about_Execution_Policies`

## Q13
**Answer:** `Get-WinEvent -LogName System -MaxEvents 20`
**Path:** `Get-Command *event*` → `Get-Help Get-WinEvent -Examples` → `Get-Help Get-WinEvent -Parameter *Log*` → `Get-Help Get-WinEvent -Parameter *Max*` → `Get-WinEvent -LogName System -MaxEvents 20`

## Q14
**Answer:** System.DateTime; the AddDays method: `(Get-Date).AddDays(30)`
**Path:** `Get-Date | Get-Member` → `Get-Date | Get-Member -MemberType Method Add*` → `Get-Help Get-Date -Examples` (dead end: formats and properties, nothing about adding days)

## Q15
**Answer:** -WhatIf (alias wi). It is documented in about_CommonParameters, section "Risk management parameters".
**Path:** `Get-Help about_*common*` → `Get-Help about_CommonParameters | Out-String -Stream | Select-String "WhatIf"` (dead end: printed the whole topic) → `Get-Process | Select-Object -First 1 | Stop-Process -WhatIf`



