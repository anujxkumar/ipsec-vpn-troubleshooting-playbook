# Show / debug commands

## strongSwan-based devices
~~~sh
ipsec statusall            # legacy stroke
swanctl --list-sas         # vici
swanctl --log              # live log
~~~

## SonicWall (SonicOS 7)
- GUI: **Monitor → Logs → System Logs** (filter category VPN), **Network → IPSec VPN → Rules and Settings** (status), **Monitor → VPN Sessions / Tunnels**.
- CLI:
~~~text
show vpn tunnels ipsec
show vpn policy "<name>"
~~~

## FortiGate
~~~text
diagnose vpn ike log-filter dst-addr4 203.0.113.20
diagnose debug application ike -1
diagnose debug enable
# reproduce, then
diagnose debug disable
get vpn ipsec tunnel summary
diagnose vpn tunnel list name <phase1-name>
~~~

## Palo Alto
~~~text
show vpn ike-sa gateway <gw>
show vpn ipsec-sa tunnel <tunnel>
test vpn ike-sa gateway <gw>
test vpn ipsec-sa tunnel <tunnel>
less mp-log ikemgr.log
show counter global filter delta yes | match ipsec
~~~

## Azure VPN Gateway
~~~powershell
Get-AzVirtualNetworkGatewayConnection -Name <conn> -ResourceGroupName <rg> | Select ConnectionStatus, IngressBytesTransferred, EgressBytesTransferred
# Portal: VPN gateway → Diagnose and solve problems / VPN troubleshoot (writes IKE logs to a storage account)
~~~

## AWS Site-to-Site VPN
~~~sh
aws ec2 describe-vpn-connections --vpn-connection-ids vpn-xxxx --query "VpnConnections[0].VgwTelemetry"
~~~

## Packet capture (any Linux/BSD-based box)
~~~sh
tcpdump -ni <wan> 'udp port 500 or udp port 4500 or esp' and host 203.0.113.20
~~~
