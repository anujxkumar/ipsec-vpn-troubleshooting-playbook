# Site-to-site IPsec troubleshooting playbook

> **Use this when:** a site-to-site tunnel won't come up, flaps, or is "up" but passes no traffic, and you need to go from **log message → cause → fix** quickly on either end.
> **Platforms:** strongSwan-based firewalls/routers (log format `[IKE] ...`), SonicWall, FortiGate, Palo Alto, Azure VPN Gateway, AWS VPN  ·  **Risk:** Low (diagnosis); changes on live tunnels need a window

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

## 4. Validation
- IKE SA and both child SAs up on both sides; packet counters increasing both directions.
- Ping and an application test from each side; MTU test (`ping -f -l 1372` on Windows).
- Rekey survives (wait one Phase 2 lifetime, or force a rekey).

## 5. Rollback
Keep the pre-change config export from both peers. If a change makes it worse, restore and re-collect logs before the next attempt.

## 6. Lessons learned
1. Read the **first** error, not the last. Most logs scroll a dozen secondary messages after the real one.
2. "no shared key" is about **lookup** as much as the key itself: the device couldn't find a key for that pair of identities.
3. Never paste PSKs in logs, tickets or chat. Compare them by retyping on both sides or by length + first/last character with the other admin on a call.
