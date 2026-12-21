# Ticket 3 — The intern cannot see the shared folder

## 1. What was asked

**From:** Madina S. (Accounts)  
**Subject:** internet not working on the new machines

> The intern cannot open the shared folder and says the internet is broken. I checked on my machine and everything is fine. Both new computers have the problem. It was working on Friday. Please fix today, we have reporting.

## 2. What was actually needed

The request combines two different symptoms: failure to open a shared folder and apparent loss of internet access. A shared folder may be on the local network, so failure to open it does not necessarily mean that the internet is down. Madina's working computer makes a general outage less likely, but does not prove that the two new computers have the same problem.

I needed to identify the fault on each guest separately, restore the original working configuration using the command line, and verify the repair after restarting. I treated network addressing, routing, DNS, web requests and file sharing as independent checks.

I would have asked Madina:

- What is the exact shared-folder path and which machine hosts it?
- What error appears, and do other applications or websites work?
- Which accounts are affected, and did permissions or network settings change since Friday?

Without those answers, I assumed the two lab VMs were the machines in scope and their working configuration was the reference. I used the Linux VM as a candidate for a local file-sharing test, not as a confirmed file server. I did not assume permission to install new services or change access rights.

| Machine | Interface | Working IPv4 | Actual fault |
|---|---|---|---|
| Windows (`lab02-win11`) | Ethernet0 | `192.168.9.130/24` | DHCP disabled, self-assigned link-local address, no default gateway |
| Ubuntu (`lab01`) | ens33 | `192.168.9.129/24` | Incorrect HTTP and HTTPS proxy variables in `/etc/environment` |

Both guests used gateway `192.168.9.2`. The faults were introduced in the lab using AI-assisted randomized setup scripts. The Windows setup reported failure but nevertheless changed the configuration. Fault diagnosis and repair were performed in Bash and CMD, respectively.

## 3. What I did

### 3.1 Linux — diagnosis and repair (Bash)

First I recorded the working baseline with `script`, `ip -br addr`, `ip route`, ping, DNS, HTTP/HTTPS, firewall, proxy and configuration checks. The guest had a valid address and default route, working web requests, and no proxy variables. A search for SMB packages and mounts returned no matches. I saved the baseline separately as `baseline-linux.txt`.

After introducing the simulated fault and rebooting, the interface and routes were still correct. The first external ping returned 100% packet loss and the name lookup hung until interrupted. A repeated ping and DNS test worked, so the first failures were transient; I could not establish their exact cause.

The HTTP and HTTPS requests still produced no headers. I inspected the environment and compared a normal web request with one that bypassed all proxies:

```bash
env | grep -i proxy
cat /etc/environment
curl -sv --max-time 8 http://example.com
curl -sI --noproxy '*' --max-time 8 http://example.com
curl -sI --noproxy '*' --max-time 8 https://example.com
```

Verbose curl output showed an attempt to connect to `10.255.255.1:3128`. The direct requests returned `200 OK` and `HTTP/2 200`. This comparison isolated the cause rather than merely guessing from a failed request.

A search through configuration and startup files located two entries in `/etc/environment`:

```text
http_proxy=http://10.255.255.1:3128
https_proxy=http://10.255.255.1:3128
```

I chose to remove the persistent incorrect configuration instead of bypassing the proxy on every request. I backed up the configuration before editing it.

```bash
sudo cp /etc/environment /etc/environment.bak
sudo sed -i '/proxy=/d' /etc/environment
cat /etc/environment
unset http_proxy https_proxy
curl -sI --max-time 8 http://example.com | head -1
curl -sI --max-time 8 https://example.com | head -1
sudo reboot
```

After reboot, the environment contained no proxy variables, `/etc/environment` contained only PATH, both ordinary web requests returned HTTP 200, and the external IP and domain pings reported zero packet loss. The repair was permanent across reboot, rather than limited to the current shell.

### 3.2 Windows — diagnosis and repair (CMD)

I recorded the working baseline using `ipconfig /all`, `route print -4`, ping, DNS, hosts, WinHTTP proxy and firewall checks. HTTP and HTTPS to example.com worked. A separate HTTPS request to google.com returned no output, leaving that individual test inconclusive.

The fault setup script displayed `FAIL`. Instead of assuming there was no change or running the random script again, I checked the suspected named firewall rule and the actual IP configuration:

```cmd
netsh advfirewall firewall show rule name="Core Networking - Diagnostics"
ipconfig /all
```

No matching firewall rule existed. The IP configuration revealed that DHCP had been disabled, the IPv4 address was `169.254.220.96` with subnet mask `255.255.0.0`, and the default gateway was empty. The DNS server remained `192.168.9.2`. The self-assigned link-local address did not belong to the working `192.168.9.0/24` network.

I restored DHCP because that was the verified working baseline. Assigning a static address would have required selecting an unused address and maintaining the configuration manually; disabling the firewall would not have corrected the observed fault.

In administrator CMD I ran:

```cmd
netsh interface ipv4 set address name="Ethernet0" source=dhcp
netsh interface ipv4 set dnsservers name="Ethernet0" source=dhcp
ipconfig /renew
ipconfig /all
```

The guest obtained `192.168.9.130/24`, default gateway `192.168.9.2`, DHCP server `192.168.9.254`, and DNS server `192.168.9.2`.

```cmd
ping -n 4 192.168.9.2
ping -n 4 8.8.8.8
nslookup google.com
ping -n 4 192.168.9.129
```

Each ping received four replies with zero packet loss. The DNS server returned `142.250.193.46` for the displayed name `google.com.localdomain`; the suffix means a fully qualified query would strengthen this test. After rebooting, I repeated `ipconfig /all` and the two external/inter-VM pings. DHCP was still enabled, the address and gateway were correct, and both pings again had zero loss.

| Check | Before repair | After repair | After reboot |
|---|---|---|---|
| DHCP | No | Yes | Yes |
| IPv4 | 169.254.220.96 | 192.168.9.130 | 192.168.9.130 |
| Mask | 255.255.0.0 | 255.255.255.0 | 255.255.255.0 |
| Default gateway | None | 192.168.9.2 | 192.168.9.2 |
| External ping | Not recorded in fault state | 0% loss | 0% loss |
| Linux VM ping | Not recorded in fault state | 0% loss | 0% loss |

### 3.3 Shared-folder test and result

```cmd
net view \\192.168.9.129
```

Windows reported that the network path was not found. A subsequent Linux `ip -br addr` displayed `ens33 UP 192.168.9.129/24`, so the destination address was correct. The earlier Linux package and mount checks did not establish that an SMB share existed. I did not install Samba or change file-sharing configuration without confirmation of the intended server and share path.

**Result:** Both observed configuration faults were repaired and survived reboot. Linux HTTP/HTTPS and Windows IP connectivity were demonstrated. Windows post-repair HTTP/HTTPS and access to the intended shared folder have not been confirmed. These are separate follow-up checks, not claimed successes.

### 3.4 Shell comparison

Bash was more convenient for this investigation because grep could search several configuration files, pipes could filter long command outputs, and curl's verbose output and proxy bypass option made the Linux fault easy to isolate. CMD was sufficient for the Windows fault because `ipconfig /all` showed DHCP, addressing and gateway together, and `netsh` restored automatic configuration. The advantage of Bash was in finding persistent settings, not in its ability to repair DHCP.

### 3.5 Explanation for Madina

One computer had lost its automatic network settings, while the other was trying to open websites through an incorrect intermediary. I corrected both settings and checked that the changes remained in place after restarting the computers. The network tests now pass, but I still need the correct shared-folder location to confirm that the intern can open it.

## 4. Evidence

- [Windows diagnostic transcript](transcript-windows.md) — baseline, observed fault, repair, dead ends and reboot verification.
- [Linux diagnostic transcript](transcript-linux.md) — working baseline, proxy diagnosis, repair, and reboot verification.
- [Explanation for Madina](explanation.md) — three non-technical sentences.
- [Windows terminal output excerpts](evidence/windows-terminal-excerpts.txt) — actual selected CMD output provided during the investigation, including DHCP before and after repair and successful ping tests.
- [Linux interface screenshot](evidence/linux-interface.webp) — actual screenshot showing ens33 UP at 192.168.9.129/24.
- [Linux terminal output excerpts](evidence/linux-terminal-excerpts.txt) — actual SSH-session routing, HTTP and DNS output supplied during baseline testing.

The following three original evidence files were named during the SCP collection step, but their contents have not been included in this package. They should be copied from the existing local evidence directory before submission:

| File to add | What it should substantiate |
|---|---|
| `evidence/linux-baseline-before-fault.txt` | Original working Linux configuration |
| `evidence/linux-session-raw.txt` | Original diagnostic session, including fault and any recorded repair commands |
| `evidence/linux-environment-before-fix.txt` | Incorrect persistent proxy settings from the backup |

The transcript summaries are based on the reported observations; they are not substitutes for the original Linux terminal logs. No missing log or screenshot has been fabricated.
