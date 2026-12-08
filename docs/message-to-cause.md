# Log message → likely cause

| Message (platform) | Phase | Likely cause | Next check |
|---|---|---|---|
| `sending retransmit N of request message ID 0` (strongSwan) / *Retransmitting IKE request* | 1 | No reply: UDP 500/4500 blocked, wrong peer IP, peer has no matching gateway | Packet capture on both WANs; peer IP; ISP router |
| `no shared key found for A - B` (strongSwan) | 1 | Local device has no PSK for that local/remote ID pair | [Case study](case-no-shared-key-found.md) |
| `AUTHENTICATION_FAILED` (IKEv2) | 1 | PSK mismatch, or ID mismatch | Re-enter PSK both sides; IDs |
| *IKE Responder: Received Main Mode Request (Phase 1) / Peer IKE ID mismatch* (SonicWall) | 1 | Peer IKE ID doesn't match the policy | Local/Peer IKE ID settings |
| *probable pre-shared key mismatch* (FortiGate `diagnose debug app ike -1`) | 1 | PSK | Re-enter |
| `NO_PROPOSAL_CHOSEN` (any) | 1 or 2 | Encryption/integrity/DH (P1) or PFS/encryption (P2) differ | Compare proposals line by line |
| *IKE phase-1 negotiation is failed ... no suitable proposal* (Palo Alto system log) | 1 | Crypto profile mismatch | IKE crypto profile |
| `TS_UNACCEPTABLE` / *proxy ID mismatch* / *quick mode selector mismatch* | 2 | Phase 2 subnets differ | Selectors on both sides; route-based vs policy-based |
| `INVALID_KE_PAYLOAD` | 1/2 | DH group differs (PFS) | DH group |
| `INVALID_SPI` after a while | 2 | One side rekeyed/cleared SAs; DPD off | Clear SAs both sides; enable DPD |
| Tunnel up, `pkts encaps` rises but `decaps` stays 0 | data | Return traffic not reaching the tunnel on the far side | Far-side route, policy, NAT exemption |
| Tunnel up, nothing encaps | data | Local traffic not entering the tunnel | Local route/policy, NAT before IPsec |
| Azure `Connection status: Not connected`, *IkeNegotiationFailed* in diagnostics | 1/2 | Usually policy/PSK; Azure default IKEv2 | Gateway diagnostics; custom IPsec policy |
| AWS *Tunnel status DOWN, IPSEC IS DOWN* | 1/2 | Proposals/DH/PFS, or no traffic to start the tunnel | AWS tunnel options; send traffic / DPD action |
