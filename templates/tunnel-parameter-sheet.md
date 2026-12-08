# Tunnel parameter sheet (fill from both configs)

| Parameter | Side A | Side B | Match? |
|---|---|---|---|
| Device / firmware | | | |
| Public IP used (actual egress) | | | |
| Behind NAT? | | | |
| IKE version / mode (Main/Aggressive) | | | ☐ |
| Local ID type + value | | | ☐ (A local = B peer) |
| Peer ID type + value | | | ☐ (A peer = B local) |
| PSK length / first-last char (not the key) | | | ☐ |
| P1 encryption | | | ☐ |
| P1 integrity / PRF | | | ☐ |
| P1 DH group | | | ☐ |
| P1 lifetime | | | ☐ |
| DPD | | | |
| P2 protocol | ESP | ESP | ☐ |
| P2 encryption / integrity | | | ☐ |
| P2 PFS group | | | ☐ |
| P2 lifetime | | | ☐ |
| Local subnets (selectors) | | | ☐ (A local = B remote) |
| Remote subnets | | | ☐ |
| Route- or policy-based | | | |
| NAT exemption / no-NAT rule | | | |
| Firewall rules both directions | | | |

Resolution / notes:
