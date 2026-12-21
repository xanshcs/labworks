# Ticket 3 — Windows diagnostic transcript (CMD)

VM: lab02-win11, hostname DESKTOP-158NJR3, interface Ethernet0. This table separates working-baseline observations from the actual fault and repair. Related commands are grouped; quoted output is used where available.

## 1. Working baseline

| Command | Expected | Got | Concluded |
|---|---|---|---|
| `ipconfig /all` | Valid 192.168.9.x address, gateway, DNS | 192.168.9.130, DHCP enabled, gateway and DNS 192.168.9.2 | Correct baseline addressing. |
| `route print -4` | Default route via gateway | 0.0.0.0 via 192.168.9.2, metric 25 | Expected default route present. |
| `ping -n 2 192.168.9.2` | Gateway replies | 0% loss, <1 ms | Gateway reachable. |
| `ping -n 2 8.8.8.8` | External IP replies | 0% loss, ~113 ms | External ICMP connectivity works. |
| `nslookup google.com`; `ping -n 2 google.com` | Name resolves, replies | 142.250.193.46; replies | DNS and domain ping work. |
| `type C:\Windows\System32\drivers\etc\hosts` | No unexpected mappings | Comments only reported | No hosts override observed. |
| `netsh winhttp show proxy` | No WinHTTP proxy | Direct access | No WinHTTP proxy configured; other proxy mechanisms not ruled out. |
| `netsh advfirewall show allprofiles state` | Firewall enabled | ON in all profiles | Normal firewall state; not evidence of specific blocks. |
| `ping -n 2 192.168.9.129` | Linux VM replies | 0% loss | Connectivity between VMs works. |

## 2. Repeated baseline and inconclusive checks

These checks were performed before the Windows fault-injection attempt that returned FAIL. They are not evidence of the later fault.

| Command | Expected | Got | Concluded |
|---|---|---|---|
| `ipconfig /all` (repeated); `route print -4` | Baseline address and route | 192.168.9.130; DHCP; gateway/DNS 192.168.9.2; metric 25 | Baseline settings still correct. |
| `ping -n 2 192.168.9.2`; `ping -n 2 8.8.8.8` | Replies | 0% loss | Gateway and external IP reachable. |
| `nslookup google.com`; `ping -n 2 google.com` | Name resolves, replies | 142.251.1.100; replies | Name resolution worked during baseline. |
| `type C:\Windows\System32\drivers\etc\hosts`; `netsh winhttp show proxy` | No unexpected override or WinHTTP proxy | Comments only; Direct access | No fault found by these checks. |
| `curl.exe -sI --max-time 8 http://example.com`; same for HTTPS | HTTP 200 | 200 OK on both | HTTP/HTTPS worked on example.com. |
| `ping -n 2 192.168.9.129` | Linux replies | 0% loss | Linux guest reachable. |
| `reg query "HKLM\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\FirewallRules" \| findstr /i "Action=Block"` | Check registry for block strings | Empty output | No matching string found; not proof of absence of all effective firewall blocks. |
| `nslookup example.com 192.168.9.2` | Direct DNS response | 104.20.23.154 | DNS server responded. |
| `curl.exe -sI --max-time 8 http://google.com` | HTTP server response | 301 Moved Permanently | HTTP reached Google and received redirect. |
| `curl.exe -sI --max-time 8 https://google.com` | HTTPS server response | No output | Dead end: inconclusive silent request; do not infer HTTPS blocked everywhere. |

Follow-up commands for HTTPS to www.google.com and example.com with exit codes and for enabled outbound firewall rules were provided, but no corresponding results were supplied. They are not counted as verified tests.

## 3. Fault setup and diagnosis

A randomized PowerShell setup script was invoked from CMD in the lab to introduce a fault. Its first long version was reportedly cut off during VM-console paste. The later version returned FAIL. Because failure could occur after a partial change, I did not repeat the random script. I diagnosed the actual state in administrator CMD.

| Command | Expected | Got | Concluded |
|---|---|---|---|
| Randomized lab fault setup, invoked from CMD (setup only) | Script reports OK if fault introduced | FAIL | Setup did not confirm success; configuration might still have changed. |
| `netsh advfirewall firewall show rule name="Core Networking - Diagnostics"` | Check for suspected specific rule | No rules match | Dead end: named rule absent; look at actual network settings. |
| `ipconfig /all` | DHCP enabled, 192.168.9.x and gateway 192.168.9.2 | DHCP No; autoconfiguration IPv4 169.254.220.96; mask 255.255.0.0; gateway blank; DNS 192.168.9.2 | DHCP disabled, self-assigned link-local address and missing default gateway identified. |

## 4. Repair and immediate verification

| Command | Expected | Got | Concluded |
|---|---|---|---|
| `netsh interface ipv4 set address name="Ethernet0" source=dhcp` | Restore automatic IPv4 configuration | No error output | DHCP addressing requested. |
| `netsh interface ipv4 set dnsservers name="Ethernet0" source=dhcp` | Restore automatic DNS configuration | No error output | DNS settings restored to automatic source. |
| `ipconfig /renew` | Obtain valid DHCP lease | IPv4 192.168.9.130; 255.255.255.0; gateway 192.168.9.2 | DHCP lease obtained. |
| `ipconfig /all` | DHCP enabled, valid configuration | DHCP Yes; 192.168.9.130/24; gateway/DNS 192.168.9.2; DHCP server 192.168.9.254 | Working configuration restored. |
| `ping -n 4 192.168.9.2` | Gateway replies | 4/4, 0% loss, <1 ms | Gateway reachable. |
| `ping -n 4 8.8.8.8` | External IP replies | 4/4, 0% loss, avg 138 ms | External ICMP connectivity restored. |
| `nslookup google.com` | DNS response | Server UnKnown, 192.168.9.2; name google.com.localdomain; IP 142.250.193.46 | DNS server answered, though suffix should be eliminated in a follow-up fully qualified query. |
| `ping -n 4 192.168.9.129` | Linux VM replies | 4/4, 0% loss, avg 1 ms | Inter-VM connectivity works. |

## 5. Post-reboot verification and additional checks

| Command | Expected | Got | Concluded |
|---|---|---|---|
| `ipconfig /all` (after reboot) | DHCP and correct settings retained | DHCP Yes, 192.168.9.130/24, gateway/DNS 192.168.9.2 | Configuration survived reboot. |
| `ping -n 4 8.8.8.8` | External replies after reboot | 4/4, 0% loss, avg 121 ms | External IP reachability persisted. |
| `ping -n 4 192.168.9.129` | Linux replies after reboot | 4/4, 0% loss, max 1 ms | Inter-VM connectivity persisted. |
| `net view \\192.168.9.129` | List shared folders if host offers SMB | Network path was not found (reported) | Share discovery unsuccessful; ping does not prove file-share access. |
| `ip -br addr` (accidentally in Windows CMD) | Intended to check Linux interface | 'ip' is not recognized as an internal or external command, operable program or batch file. | Dead end: Linux command launched in the wrong shell; reran on Linux. |
