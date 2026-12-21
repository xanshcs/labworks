# Ticket 3 — Linux diagnostic transcript (Bash)

VM: Ubuntu lab01, interface ens33. This transcript is reconstructed from the recorded command history and reported results; selected commands are grouped where they formed the same check. Results are summaries unless quoted. The baseline is not fault-state evidence.

## 1. Working baseline

| Command | Expected | Got | Concluded |
|---|---|---|---|
| `script ~/transcript-raw.txt` | Begin terminal recording | Recording command supplied; original log not attached | Record diagnostics as they happen. |
| `ip -br link`, `ip -br addr` | ens33 UP and private IPv4 | UP, 192.168.9.129/24 | Interface and address look correct. |
| `ip route` | Default via gateway and local route | default via 192.168.9.2 and 192.168.9.0/24 | Expected IPv4 routes present. |
| `ping -c 3 192.168.9.2` | Gateway replies | 3/3, 0% loss, ~0.5 ms | Gateway reachable. |
| `ping -c 3 8.8.8.8` | External IP replies | 3/3, 0% loss, ~138 ms | External ICMP connectivity works. |
| `resolvectl status 2>&1 \| head -20`; `cat /etc/resolv.conf` | Local DNS configuration | DNS 192.168.9.2; stub 127.0.0.53 | DNS configuration looks reasonable. |
| `getent hosts google.com`; `ping -c 2 google.com` | Name resolves and ping replies | 172.217.26.46, 0% loss | Name resolution and domain ping work. |
| `cat /etc/hosts` | Normal local entries | Only localhost and machine-name entries reported | No unexpected hosts override observed. |
| `sudo ufw status verbose`; `sudo iptables -S` | No unexpected blocks | UFW inactive, ACCEPT policies reported | No blocking policy identified by these checks. |
| `env \| grep -i proxy`; proxy file checks | No configured proxy | No proxy reported | Baseline has no proxy fault. |
| `cat /etc/fstab`; `mount \| grep -i -E "cifs\|smb\|nfs"` | Look for mapped network storage | No matching entries or mounts reported | No mounted network share identified. |
| `ss -tulpn` | Expected listening services | DNS stub and SSH reported | No SMB listener identified in baseline. |
| `sudo cat /etc/netplan/*.yaml` | DHCP configuration | dhcp4: true, original config | Network settings consistent with baseline. |
| `curl -sI http://example.com \| head -1`; `curl -sI https://example.com \| head -1` | Successful HTTP headers | 200 OK; HTTP/2 200 | HTTP and HTTPS work. |
| `timedatect` | Time status | command not found | Dead end: typo, corrected below. |
| `timedatectl` | Read system time | 20 December 2026, UTC | Time information obtained; not proof of synchronization. |
| `dpkg -l \| grep -E "cifs-utils\|smbclient\|samba"` | Identify SMB packages | Empty output | None of the named packages listed; no confirmed SMB setup. |
| `exit`; `mv ~/transcript-raw.txt ~/baseline-linux.txt`; `script ~/transcript-raw.txt` | Save baseline separately and start new recording | Commands supplied, raw file not attached | Keep baseline and subsequent investigation distinct. |
| Repeated interface, gateway, external ping, DNS, hosts, HTTPS, proxy, firewall and Netplan checks | Same working baseline | ens33 UP, valid IP; pings work, HTTPS 200, proxy absent, settings unchanged | Reconfirmed initial working state. |
| `ip route`; `curl -sI --max-time 8 http://example.com \| head -1`; `getent hosts google.com` (SSH session) | Routes, HTTP and DNS work | DHCP default via 192.168.9.2; HTTP/1.1 200 OK; IPv6 Google addresses returned | Further baseline verification. |

## 2. Fault setup and diagnosis

The lab fault was introduced using an AI-generated randomized Bash script. The resulting observed fault was the HTTP/HTTPS proxy configuration. The provided history lists both inline and file-based versions, with `scp` of lin.b64, execution via `sudo bash -c "$(base64 -d /tmp/lin.b64)"` and reboot; the exact output and number of successful invocations were not supplied. The following checks were recorded after fault setup.

| Command | Expected | Got | Concluded |
|---|---|---|---|
| `ip -br link`; `ip -br addr`; `ip route` | UP, 192.168.9.129/24; default via 192.168.9.2 | As expected | Basic address and route configuration unchanged. |
| `ping -c 2 -W 3 192.168.9.2` | Gateway replies | 0% loss | Gateway reachable. |
| `ping -c 2 -W 3 8.8.8.8` | External IP replies | 100% loss | Unexpected result; repeat before concluding routing fault. |
| `resolvectl status`; `getent hosts google.com`; `ping -c 2 -W 3 google.com` | DNS and domain ping work | Lookup hung; interrupted with Ctrl+C | Dead end: initial lookup inconclusive; retest. |
| `cat /etc/hosts` | No unexpected overrides | No separate fault-state output supplied | No conclusion from this row alone. |
| `curl -sI --max-time 8 http://example.com \| head -1`; same for HTTPS | HTTP 200 | No headers | Web requests failed; silent output alone cannot identify cause. |
| `env \| grep -i proxy`; `cat /etc/environment` | No proxy, PATH only | Proxy at 10.255.255.1:3128 | Unexpected proxy configuration is a strong lead. |
| `sudo ufw status verbose`; `sudo iptables -S` | Baseline policies | Inactive, ACCEPT | No blocking policy identified in these checks. |
| `sudo sh -c 'cat /etc/netplan/*.yaml'` | Original DHCP | Unchanged | No Netplan modification observed. |
| `ping -c 2 -W 3 8.8.8.8`; `timeout 8 getent hosts google.com \| head -2`; `ping -c 2 -W 3 google.com` | External replies and name resolution | 0% loss; name resolved | First failures were transient; startup timing suspected but not proved. |
| `curl -sv --max-time 8 http://example.com 2>&1 \| grep -i -E "proxy\|trying\|connected\|HTTP/" \| head` | Show connection path | Uses proxy env variable http_proxy; Trying 10.255.255.1:3128... | curl attempts to use proxy, not direct connection. |
| `curl -sI --noproxy '*' --max-time 8 http://example.com \| head -1`; same for HTTPS | HTTP headers if proxy is the problem | 200 OK; HTTP/2 200 | Direct connection succeeds: proxy isolated as cause. |
| `grep -rIs -i proxy /etc/environment /etc/profile /etc/profile.d /etc/bash.bashrc ~/.bashrc ~/.profile /etc/apt/apt.conf.d` | Locate persistent proxy setting | Two lines in /etc/environment; no other matches reported | Persistent fault source located. |

## 3. Repair and verification

| Command | Expected | Got | Concluded |
|---|---|---|---|
| `sudo cp /etc/environment /etc/environment.bak` | Backup created | No errors reported | Original configuration preserved for review. |
| `sudo sed -i '/proxy=/d' /etc/environment`; `cat /etc/environment` | Only PATH remains | PATH only | Incorrect persistent proxy entries removed. |
| `unset http_proxy https_proxy` | Clear variables for current shell | No errors reported | Existing session no longer inherits old settings. |
| `curl -sI --max-time 8 http://example.com \| head -1`; same for HTTPS | HTTP 200 without bypass | 200 OK; HTTP/2 200 | Web access restored in current session. |
| `sudo reboot` | Restart and test persistent repair | Restart performed | Need to verify settings again. |
| `env \| grep -i proxy`; `cat /etc/environment` | No proxy, PATH only | Empty proxy output; PATH only | Proxy absent after reboot. |
| `curl -sI --max-time 8 http://example.com \| head -1`; same for HTTPS | HTTP 200 | 200 OK; HTTP/2 200 | Ordinary web access works after reboot. |
| `ping -c 2 -W 3 8.8.8.8`; `ping -c 2 -W 3 google.com` | Replies | 0% loss | External IP and domain reachability work. |
| `ip -br addr` (later shared-folder check) | ens33 UP, 192.168.9.129/24 | ens33 UP, 192.168.9.129/24 | Correct destination address confirmed; not proof of SMB access. |
