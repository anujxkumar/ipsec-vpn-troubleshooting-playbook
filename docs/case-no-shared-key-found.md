# Case study: "no shared key found" in an IKEv1 Main Mode loop

**Platform:** a strongSwan-based firewall (log lines `ipsec INFO nn[IKE] ...`) initiating to a remote peer. Public IPs below are replaced with documentation addresses: local `198.51.100.10`, remote `203.0.113.20`. Full sanitised excerpt: [`evidence/ike-log-excerpt.log`](../evidence/ike-log-excerpt.log).

## What the log shows (read bottom-up; newest first in the export)
~~~text
initiating Main Mode IKE_SA ...[2697] to 203.0.113.20
sending ... NAT-T (RFC 3947) / FRAGMENTATION / DPD / XAuth vendor ID
sending retransmit 1 of request message ID 0, seq 1
received FRAGMENTATION / DPD / NAT-T (RFC 3947) vendor ID         <- the peer IS answering
no shared key found for '198.51.100.10'[198.51.100.10] - '%any'[203.0.113.20]
IKE_SA ...[2697] state change: CONNECTING => DESTROYING
(same again for IKE_SA [2696] ...)
~~~

## Interpretation
1. **Reachability is fine.** The peer replied with its vendor IDs, so UDP 500 works both ways; this isn't a firewall/ISP block.
2. It's **IKEv1 Main Mode with a pre-shared key**. In Main Mode the PSK is needed to compute keys **before** identities are exchanged, so the local device must pick the key from its own configuration using the addresses/IDs it has.
3. The error is raised by the **local** device: it looked for a secret matching *local ID 198.51.100.10* and *remote ID %any (203.0.113.20)* and found **none**. The remote end never got as far as checking the PSK.
4. Two IKE SAs ([2696], [2697]) doing the same thing points to a retry loop with the same configuration, not a one-off.

## Likely causes, in the order to check
| # | Check | How |
|---|---|---|
| 1 | The PSK field for this tunnel is **empty or wasn't saved** on the local device | Re-enter the PSK, save, re-apply the VPN config |
| 2 | **Local identity** configured as something else (FQDN / user-FQDN / a different IP) while the secret is keyed to the IP | Set local ID = the WAN IP the tunnel actually leaves from, or match the secret to the configured ID |
| 3 | **Multi-WAN / wrong source interface**: the tunnel left from a different public IP than the one in the config | Compare the IP in "no shared key found for 'X'" with the configured local address; pin the tunnel to the right WAN |
| 4 | **Peer ID** on the local side set to a specific value but the peer sends another (common when the remote is a SonicWall using its *Unique Firewall Identifier* or an FQDN) | Align *Local/Peer IKE ID* on both sides (IP ↔ IP is the simplest) |
| 5 | **Version / mode mismatch**: one side IKEv2, the other IKEv1, or Main vs Aggressive | Same on both sides; prefer IKEv2 if both support it |
| 6 | Only after Phase 1 works: proposals, then Phase 2 selectors | See [message-to-cause.md](message-to-cause.md) |

## On the remote SonicWall (if that's the peer)
- **Network → IPSec VPN → Rules and Settings → the policy → General:** *Authentication Method* = IKE using Preshared Secret; *IPsec Primary Gateway* = local public IP; *Shared Secret* re-entered; **Local IKE ID / Peer IKE ID** = IP address on both.
- **Proposals:** Exchange = Main Mode (IKEv1) or IKEv2 to match; Phase 1 DH/Encryption/Auth/Lifetime identical.
- **Monitor → Logs → System Logs** filtered on VPN/IKE for the same timestamp.

## Outcome
The final fix wasn't captured in the material available, so this page stops at the evidence and the ordered checklist. Record the resolution in your own copy of the [parameter sheet](../templates/tunnel-parameter-sheet.md).
