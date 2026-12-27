\# Lab 11–12: User Onboarding Automation



\## Objective

Automate system administration and user onboarding tasks using Bash on Ubuntu and PowerShell on Windows 11.



\## Environment

\- VMware Workstation

\- Ubuntu (lab01)

\- Windows 11 (lab02-win11)



\## Features

\- Interactive menu and command-line interface

\- Disk usage information

\- User information

\- Username validation

\- Local user creation

\- Duplicate user detection

\- Password change at first login configuration

\- Scheduled task execution



\## Linux Usage



```bash

./scripts/tool.sh

./scripts/tool.sh disk

./scripts/tool.sh users

./scripts/tool.sh check dabenova

sudo ./scripts/tool.sh newuser dabenova

```



\## Windows Usage



Run PowerShell as Administrator.



```powershell

Set-ExecutionPolicy Bypass -Scope Process

.\\scripts\\tool.ps1

.\\scripts\\tool.ps1 disk

.\\scripts\\tool.ps1 users

.\\scripts\\tool.ps1 check dabenova

.\\scripts\\tool.ps1 newuser dabenova

```



\## Exit Codes

\- 0 — Successful execution

\- 2 — Invalid arguments

\- 3 — User already exists



\## Scheduling

\- Linux: Cron

\- Windows: Task Scheduler



Both scheduling mechanisms were tested successfully.



\## Evidence

\- `session-linux.txt` — Linux session

\- `session-windows.txt` — Windows session

\- `shellcheck.txt` — Bash script validation

\- `scheduled.txt` — Cron execution evidence

\- `scheduled-windows.txt` — Task Scheduler evidence

\- `disk-windows.log` — Windows disk usage log



\## Results

The scripts were tested on both operating systems. User creation, duplicate detection, disk reporting and scheduled execution were demonstrated.

