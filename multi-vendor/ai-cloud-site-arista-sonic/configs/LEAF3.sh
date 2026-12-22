#!/bin/bash
# LEAF3: SONiC, rack 3 leaf, customer A, AS 65003. Runs once at deploy.
set -e

# Wait for the last front panel port, then for the switch to settle.
until ip link show Ethernet8 >/dev/null 2>&1; do sleep 1; done
sleep 5

config interface startup Ethernet0
config interface startup Ethernet4
config interface startup Ethernet8
config interface ip add Ethernet0 10.0.1.5/31
config interface ip add Ethernet4 10.0.2.5/31
config loopback add Loopback0
config interface ip add Loopback0 10.255.1.13/32
config vlan add 13
config vlan member add -u 13 Ethernet8
config vlan add 3001
config vxlan add vtep 10.255.1.13
config vxlan evpn_nvo add nvo vtep
config vxlan map add vtep 3001 50001
config vrf add VrfCustA
config interface vrf bind Vlan13 VrfCustA
config interface ip add Vlan13 10.1.3.1/24
config interface vrf bind Vlan3001 VrfCustA
config vrf add_vrf_vni_map VrfCustA 50001

# docker-sonic-vs ships with bgpd stopped and no service for bfdd, so start both.
until supervisorctl status zebra | grep -q RUNNING; do sleep 1; done
supervisorctl start bgpd || true
pgrep -x bfdd >/dev/null || /usr/lib/frr/bfdd -d -A 127.0.0.1
sleep 3

vtysh <<EOF
configure terminal
vrf VrfCustA
vni 50001
exit-vrf
EOF

vtysh <<EOF
configure terminal
router bgp 65003
bgp router-id 10.255.1.13
no bgp ebgp-requires-policy
neighbor 10.0.1.4 remote-as 65000
neighbor 10.0.1.4 description SPINE1
neighbor 10.0.2.4 remote-as 65000
neighbor 10.0.2.4 description SPINE2
address-family ipv4 unicast
network 10.255.1.13/32
maximum-paths 2
exit-address-family
address-family l2vpn evpn
neighbor 10.0.1.4 activate
neighbor 10.0.2.4 activate
advertise-all-vni
exit-address-family
EOF

vtysh <<EOF
configure terminal
router bgp 65003 vrf VrfCustA
bgp router-id 10.255.1.13
no bgp ebgp-requires-policy
address-family ipv4 unicast
redistribute connected
exit-address-family
address-family l2vpn evpn
advertise ipv4 unicast
route-target import 65000:50001
route-target export 65000:50001
exit-address-family
EOF

vtysh <<EOF
configure terminal
router bgp 65003
neighbor 10.0.1.4 bfd strict hold-time 1
neighbor 10.0.2.4 bfd strict hold-time 1
EOF
