# Lab 7 — CLI dojo

**Environment:** Windows 11 guest VM (VMware), `cmd.exe` only, no graphical tools (the only window clicked was the UAC consent box in challenge 18).
**Start of the timer:** 7:10:13. The Time column is the time elapsed from the start (mm:ss), taken from the clock in the cmd prompt (`prompt [$T] $P$G`).
**Solved:** 20 of 20.

## Setup

```
mkdir C:\dojo\logs
for /l %i in (1,1,30) do @echo INFO user%i login ok >> C:\dojo\logs\app.log
for /l %i in (1,1,7) do @echo ERROR disk quota exceeded for user%i >> C:\dojo\logs\app.log
for /l %i in (1,1,4) do @echo WARN slow response for user%i >> C:\dojo\logs\app.log
(echo 72 zarina& echo 95 aidos& echo 61 bekzat& echo 88 dana& echo 79 timur) > C:\dojo\scores.txt
```

## Results

| # | Challenge | Command | Time |
|---|-----------|---------|------|
| 1 | Print the full path of the current directory | `cd` | 01:16 |
| 2 | Show the computer name and the logged-in account | `hostname & whoami` | 06:21 |
| 3 | Create `C:\dojo\logs\old` and `C:\dojo\backup` with one command | `mkdir C:\dojo\logs\old C:\dojo\backup` | 10:22 |
| 4 | Create `notes.txt` with "dojo started" and the current time | `(echo dojo started& time /t) > C:\dojo\notes.txt` | 13:56 |
| 5 | Full path of the program that runs for `ping` | `where ping` | 15:59 |
| 6 | IPv4, default gateway, DNS servers only | `ipconfig /all \| findstr /c:"IPv4" /c:"Default Gateway" /c:"DNS Servers"` | 17:35 |
| 7 | Save running processes to `procs.txt`, print its line count | `tasklist > C:\dojo\procs.txt & find /c /v "" C:\dojo\procs.txt` | __:__ |
| 8 | Start Notepad, find its PID, end it by PID | `start notepad`, `tasklist /fi "imagename eq notepad.exe"`, `taskkill /pid 1588` | __:__ |
| 9 | Print only the ERROR lines of `app.log` | `findstr "ERROR" C:\dojo\logs\app.log` | 37:27 |
| 10 | Count the lines of `app.log` that are not INFO | `findstr /v /b "INFO" C:\dojo\logs\app.log \| find /c /v ""` | 51:49 |
| 11 | Copy `app.log` to `backup`, show both sizes with one `dir` | `copy C:\dojo\logs\app.log C:\dojo\backup`, `dir C:\dojo\logs\app.log C:\dojo\backup\app.log` | 54:18 |
| 12 | Run `dir C:\nothing-here` with empty screen, error in `errors.txt` | `dir C:\nothing-here > nul 2> C:\dojo\errors.txt` | __:__ |
| 13 | Ping the gateway once, print `gateway OK` / `gateway DOWN` | `ping -n 1 192.168.9.2 \| find "TTL=" > nul && echo gateway OK \|\| echo gateway DOWN` | 63:41 |
| 14 | Lines of `app.log` with `user1`, case-insensitive, with line numbers | `findstr /i /n "user1" C:\dojo\logs\app.log` | __:__ |
| 15 | Print `scores.txt` from highest to lowest | `sort /r C:\dojo\scores.txt` | __:__ |
| 16 | Processes using more than 50 MB of memory | `tasklist /fi "memusage gt 51200"` | __:__ |
| 17 | Process listening on TCP port 135, by name | `netstat -ano \| findstr ":135 " \| findstr LISTENING`, then `tasklist /fi "pid eq <PID>"` | __:__ |
| 18 | Make `dojo.test` resolve to 127.0.0.1, prove it, undo it, prove that | `echo 127.0.0.1 dojo.test >> C:\Windows\System32\drivers\etc\hosts`, `ping -n 1 dojo.test`; undo: `findstr /v /c:"dojo.test" C:\Windows\System32\drivers\etc\hosts > C:\dojo\hosts.new`, `copy /y C:\dojo\hosts.new C:\Windows\System32\drivers\etc\hosts`, `ping -n 1 dojo.test` | __:__ |
| 19 | List every file (not directory) under `C:\dojo` with path and size in bytes | `for /r C:\dojo %f in (*) do @echo %f %~zf` | __:__ |
| 20 | Mirror `logs` to `backup\logs` with a log file, 4 runs, explain exit codes | `robocopy C:\dojo\logs C:\dojo\backup\logs /MIR /LOG+:C:\dojo\robocopy.log /TEE /NJH /NJS /NDL /NP`, then `echo exit code: %errorlevel%` | __:__ |

## Explanations

**Challenge 12 — streams.** `> nul` hides the normal output (stdout) of `dir`, and `2>` redirects the error message (stderr, stream 2) to `errors.txt`. The screen stays empty, the file contains `File Not Found`.

**Challenge 13 — result.** The check uses `find "TTL="`, which succeeds only when the gateway really answers. The gateway `192.168.9.2` did not reply to ping, so the output is `gateway DOWN`. This is common for the NAT gateway in VMware.

**Challenge 14 — why more than one line matches.** `findstr` searches for a substring, not a whole word. `user1` therefore also matches `user10` … `user19`. It also appears in all three record types: INFO (`user1 login ok`), ERROR (`disk quota exceeded for user1`) and WARN (`slow response for user1`). In total there are 13 matching lines: 1, 10–19, 31 and 38.

**Challenge 18 — hosts file.** Name resolution checks the `hosts` file first, so adding the line `127.0.0.1 dojo.test` makes `ping dojo.test` answer from 127.0.0.1. This needs an elevated prompt because `hosts` is a protected system file. For the undo, the file was rewritten without the `dojo.test` line and `ipconfig /flushdns` cleared the resolver cache; after that `ping dojo.test` fails with "could not find host", which proves the change is gone.

**Challenge 20 — robocopy exit codes.** The four runs returned `1, 1, 2, 0`:

| Run | What happened | Exit code | Meaning |
|-----|---------------|-----------|---------|
| 1 | First mirror of `logs` | 1 | files were copied successfully (`app.log`) |
| 2 | Added `extra.log` to the source | 1 | one new file was copied |
| 3 | Deleted `extra.log` from the source | 2 | an extra file existed in the destination only; `/MIR` removed it, nothing was copied |
| 4 | No changes | 0 | source and destination already match, nothing to do |

The exit code is read with a separate `echo %errorlevel%` line right after each run, because on the same line `cmd` would expand the old value.

## Notes on the evidence

- `evidence/output-all-challenges.txt` was built with `>>` and a header `===== #NN =====` before every challenge.
- Challenge 2: the file also contains one extra `whoami` line from an earlier attempt; the correct two lines follow it.
- Challenge 3: the `mkdir` command was run twice, so the second run added an "already exists" error to the file.
- Challenge 8: a mistyped command opened a second Notepad (PID 2744). It was ended too, under the header `#08b`.
- Challenge 12 was redone because the first attempt still printed the `dir` header on the screen. The redo has the header `#12 (redo)`.
- Screenshots of the terminal for every solved challenge are in `evidence/screenshots/` (`ch01.png` … `ch20.png`).
