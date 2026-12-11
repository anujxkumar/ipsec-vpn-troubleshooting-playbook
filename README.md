# Site-to-site IPsec troubleshooting playbook

> **Use this when:** a site-to-site tunnel won't come up, flaps, or is "up" but passes no traffic, and you need to go from **log message → cause → fix** quickly on either end.
> **Platforms:** strongSwan-based firewalls/routers (log format `[IKE] ...`), SonicWall, FortiGate, Palo Alto, Azure VPN Gateway, AWS VPN  ·  **Risk:** Low (diagnosis); changes on live tunnels need a window
>
> **Try it:** [Interactive simulation: Azure hub-and-spoke network](https://anujxkumar.github.io/azure.html): build a site-to-site VPN and the routing behind it in a safe, modelled console.

> [!NOTE]
> **In plain words:** A VPN tunnel between two sites is like a phone call that both ends must agree to set up, in two stages. When it fails, the logs usually say exactly why, but in very cryptic words. This playbook translates common log messages into the cause and the fix, for FortiGate, Palo Alto, SonicWall, Azure and AWS.
>
> **Who it helps:** Anyone on call for site-to-site VPNs.  
> **What you end up with:** Faster fixes: from log line to cause to fix in minutes.  
> **Real-world size:** Diagnosing is low risk. Changes on live tunnels need a maintenance window.

**At a glance**

```mermaid
flowchart LR
  A["Tunnel down or<br/>no traffic"] --> B{"Phase 1 up?"}
  B -- no --> C["Check IKE version,<br/>PSK, proposals, peer IP"]
  B -- yes --> D{"Phase 2 up?"}
  D -- no --> E["Check selectors,<br/>PFS, lifetimes"]
  D -- yes --> F{"Traffic passes?"}
  F -- no --> G["Check routes,<br/>policies, NAT"]
  F -- yes --> H["Healthy"]
```

## See it in action

[![Troubleshooting challenge: Network Watcher, effective routes and VPN troubleshoot](https://anujxkumar.github.io/assets/shot-network-challenge.jpg)](https://anujxkumar.github.io/challenge-network.html)

*Troubleshooting challenge: Network Watcher, effective routes and VPN troubleshoot. The simulation uses a fictional company (Contoso) and runs in your browser. [Try it yourself](https://anujxkumar.github.io/challenge-network.html) (free, no sign-up).*

## Contents
- [Repository contents](#repository-contents)
- [Overview](#overview-what-a-site-to-site-tunnel-is-in-plain-words)
- [1. The order that saves time](#1-the-order-that-saves-time)
- [2. Discovery](#2-discovery)
- [3. Common fixes (by symptom)](#3-common-fixes-by-symptom)
- [4. Commands per platform](#4-commands-per-platform)
- [5. Validation](#5-validation)
- [6. Rollback](#6-rollback)
- [7. Lessons learned](#7-lessons-learned)
- [References](#references)

## Repository contents
| Path | What it is |
|---|---|
| [`docs/case-no-shared-key-found.md`](docs/case-no-shared-key-found.md) | Case study: IKEv1 Main Mode loop ending in "no shared key found" (sanitised log included) |
| [`docs/message-to-cause.md`](docs/message-to-cause.md) | Lookup table: common IKE/IPsec log messages on each platform and what they mean |
| [`docs/vendor-commands.md`](docs/vendor-commands.md) | Show/debug commands per platform (SonicWall, FortiGate, Palo Alto, strongSwan, Azure, AWS) |
| [`templates/tunnel-parameter-sheet.md`](templates/tunnel-parameter-sheet.md) | Both-sides parameter sheet to fill **before** touching config |
| [`scripts/Find-IkeErrors.ps1`](scripts/Find-IkeErrors.ps1) | Scan an exported log for known failure messages and print the likely cause and next check |
| [`evidence/ike-log-excerpt.log`](evidence/ike-log-excerpt.log) | The sanitised log from the case study |

---

## Overview: what a site-to-site tunnel is, in plain words
A site-to-site VPN joins two networks (two offices, or an office and Azure or AWS) across the internet, with everything inside encrypted. The two firewalls set it up in stages, and each stage has to match on both ends:

| Stage | What happens | Everyday comparison |
|---|---|---|
| **Phase 1 (IKE)** | The two firewalls find each other, prove who they are (a shared key or a certificate) and agree how to talk securely | Two people meet and check each other's ID |
| **Phase 2 (IPsec)** | They agree which networks may use the tunnel and how to encrypt that traffic | They agree what they'll hand over, and in which locked box |
| **Traffic** | Routes, firewall rules and NAT must actually send the right traffic into the tunnel | The parcels still have to be handed over |

Most failures are a **mismatch between the two ends**: a different key, different settings, or different lists of networks. This playbook helps you find which one, starting from the error message in the log.

**In scope:** diagnosing policy-based and route-based IKEv1 and IKEv2 tunnels on the platforms listed above. **Out of scope:** designing a new VPN (see [azure-s2s-vpn-gateway](https://github.com/anujxkumar/azure-s2s-vpn-gateway) and [paloalto-fortigate-aws-s2s-vpn](https://github.com/anujxkumar/paloalto-fortigate-aws-s2s-vpn)) and remote-access (client) VPNs.

## 1. The order that saves time
1. **Same attempt, both ends.** Get logs from both peers for the same minute. One side's log alone usually blames the wrong thing.
2. **Phase 1 before Phase 2.** Don't touch selectors/proxy IDs until IKE SA is established.
3. **Reachability:** UDP 500 and 4500 both ways, NAT in the path (NAT-T), the right **public IP** (multi-WAN!).
4. **Identity + key:** IKE version, Main vs Aggressive, local/peer IDs (IP / FQDN / user-FQDN), PSK.
5. **Proposals:** encryption, integrity/PRF, DH group, lifetime. Exact match on policy-based peers; on many devices lifetimes may differ but keep them equal anyway.
6. **Phase 2:** selectors (local/remote subnets), PFS group, lifetime.
7. **Traffic:** routes (or policy), firewall rules, NAT exemption, MTU/MSS.

## 2. Discovery
Fill [`templates/tunnel-parameter-sheet.md`](templates/tunnel-parameter-sheet.md) from **both** configs (screenshots or exports), not from memory or an old email.

## 3. Common fixes (by symptom)
| Symptom | Usual cause |
|---|---|
| Retransmits, no reply | UDP 500/4500 blocked, wrong peer IP, peer not configured, ISP CPE in the way |
| `no shared key found` / `AUTHENTICATION_FAILED` / *PSK mismatch* | PSK differs **or** the IDs used to look up the key don't match the config (see case study) |
| `NO_PROPOSAL_CHOSEN` | Phase 1 or 2 proposal mismatch (often DH group or PFS) |
| `TS_UNACCEPTABLE` / proxy-ID mismatch | Phase 2 subnets differ, or one side uses 0.0.0.0/0 (route-based) and the other doesn't |
| Up, but no traffic one way | Missing route, firewall policy, NAT not exempted, asymmetric routing |
| Drops every N minutes | Lifetime/rekey mismatch, DPD settings, two tunnels claiming the same subnets |

## 4. Commands per platform
Collect from **both** peers for the same attempt. Same list as [`docs/vendor-commands.md`](docs/vendor-commands.md); the log-message lookup table is in [`docs/message-to-cause.md`](docs/message-to-cause.md).

### strongSwan-based devices
~~~sh
ipsec statusall            # legacy stroke
swanctl --list-sas         # vici
swanctl --log              # live log
~~~

### SonicWall (SonicOS 7)
- GUI: **Monitor → Logs → System Logs** (filter category VPN), **Network → IPSec VPN → Rules and Settings** (status), **Monitor → VPN Sessions / Tunnels**.
- CLI:
~~~text
show vpn tunnels ipsec
show vpn policy "<name>"
~~~

### FortiGate
~~~text
diagnose vpn ike log-filter dst-addr4 203.0.113.20
diagnose debug application ike -1
diagnose debug enable
# reproduce, then
diagnose debug disable
get vpn ipsec tunnel summary
diagnose vpn tunnel list name <phase1-name>
~~~

### Palo Alto
~~~text
show vpn ike-sa gateway <gw>
show vpn ipsec-sa tunnel <tunnel>
test vpn ike-sa gateway <gw>
test vpn ipsec-sa tunnel <tunnel>
less mp-log ikemgr.log
show counter global filter delta yes | match ipsec
~~~

### Azure VPN Gateway
~~~powershell
Get-AzVirtualNetworkGatewayConnection -Name <conn> -ResourceGroupName <rg> | Select ConnectionStatus, IngressBytesTransferred, EgressBytesTransferred
# Portal: VPN gateway → Diagnose and solve problems / VPN troubleshoot (writes IKE logs to a storage account)
~~~

### AWS Site-to-Site VPN
~~~sh
aws ec2 describe-vpn-connections --vpn-connection-ids vpn-xxxx --query "VpnConnections[0].VgwTelemetry"
~~~

### Packet capture (any Linux/BSD-based box)
~~~sh
tcpdump -ni <wan> 'udp port 500 or udp port 4500 or esp' and host 203.0.113.20
~~~

### Scan an exported log for known failures
[`Find-IkeErrors.ps1`](scripts/Find-IkeErrors.ps1) prints each known failure message with the likely cause and the next check. Try it on the case-study log first:
```powershell
.\scripts\Find-IkeErrors.ps1 -Path .\evidence\ike-log-excerpt.log
Get-Content .\firewall-export.log | .\scripts\Find-IkeErrors.ps1      # or pipe lines in
```

### Worked example
[`docs/case-no-shared-key-found.md`](docs/case-no-shared-key-found.md) walks through an IKEv1 Main Mode loop ending in *no shared key found*: what the log shows (read bottom-up), the interpretation, likely causes in the order to check, and what to look at on the remote SonicWall. The sanitised log is [`evidence/ike-log-excerpt.log`](evidence/ike-log-excerpt.log).

## 5. Validation
- IKE SA and both child SAs up on both sides; packet counters increasing both directions.
- Ping and an application test from each side; MTU test (`ping -f -l 1372` on Windows).
- Rekey survives (wait one Phase 2 lifetime, or force a rekey).

## 6. Rollback
Keep the pre-change config export from both peers. If a change makes it worse, restore and re-collect logs before the next attempt.

## 7. Lessons learned
1. Read the **first** error, not the last. Most logs scroll a dozen secondary messages after the real one.
2. "no shared key" is about **lookup** as much as the key itself: the device couldn't find a key for that pair of identities.
3. Never paste PSKs in logs, tickets or chat. Compare them by retyping on both sides or by length + first/last character with the other admin on a call.

---

## Symptoms and error messages this guide helps with

If you searched for one of these, you're in the right place:

- **IPsec log: "no shared key found"**: Pre-shared key or peer identity mismatch.
- **`NO_PROPOSAL_CHOSEN`**: Encryption, integrity or DH group don't match between peers.
- **`TS_UNACCEPTABLE`**: Traffic selectors / proxy IDs (local and remote subnets) don't match.
- **`AUTH_FAILED`**: Authentication failed: PSK, certificate or IKE ID.
- **IKE retransmits with no response**: UDP 500/4500 blocked or wrong peer IP.

## References
**Fortinet**
- [IPsec related diagnose commands](https://docs.fortinet.com/document/fortigate/7.6.5/administration-guide/44240)

**Palo Alto Networks**
- [Troubleshoot your IPSec VPN tunnel connection](https://docs.paloaltonetworks.com/content/techdocs/en_US/network-security/ipsec-vpn/administration/troubleshooting/test-vpn-connectivity.html)
- [Proxy ID for IPSec VPN](https://docs.paloaltonetworks.com/network-security/ipsec-vpn/administration/get-started-with-ipsec-vpn-site-to-site/site-to-site-vpn-overview/proxy-id-for-ipsec-vpn)

**Microsoft Azure**
- [Troubleshoot VPN Gateway with diagnostic logs](https://learn.microsoft.com/troubleshoot/azure/vpn-gateway/troubleshoot-vpn-with-azure-diagnostics)
- [Network Watcher VPN troubleshoot](https://learn.microsoft.com/azure/network-watcher/vpn-troubleshoot-overview)
- [About VPN devices and IPsec/IKE parameters](https://learn.microsoft.com/azure/vpn-gateway/vpn-gateway-about-vpn-devices)

**AWS**
- [Troubleshoot Site-to-Site VPN with BGP](https://docs.aws.amazon.com/vpn/latest/s2svpn/Generic_Troubleshooting.html)
- [Troubleshoot Site-to-Site VPN without BGP](https://docs.aws.amazon.com/vpn/latest/s2svpn/Generic_Troubleshooting_noBGP.html)
- [Site-to-Site VPN logs](https://docs.aws.amazon.com/vpn/latest/s2svpn/monitoring-logs.html)
