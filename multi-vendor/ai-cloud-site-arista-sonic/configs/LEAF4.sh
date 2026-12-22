#!/bin/bash
# LEAF4: SONiC, rack 4 leaf, customer B, AS 65004. Runs once at deploy.
set -e

# Wait for the last front panel port, then for the switch to settle.
until ip link show Ethernet8 >/dev/null 2>&1; do sleep 1; done
sleep 5

config interface startup Ethernet0
config interface startup Ethernet4
config interface startup Ethernet8
config interface ip add Ethernet0 10.0.1.7/31
config interface ip add Ethernet4 10.0.2.7/31
config loopback add Loopback0
config interface ip add Loopback0 10.255.1.14/32
config vlan add 24
config vlan member add -u 24 Ethernet8
config vlan add 3002
config vxlan add vtep 10.255.1.14
config vxlan evpn_nvo add nvo vtep
config vxlan map add vtep 3002 50002
config vrf add VrfCustB
config interface vrf bind Vlan24 VrfCustB
config interface ip add Vlan24 10.2.4.1/24
config interface vrf bind Vlan3002 VrfCustB
config vrf add_vrf_vni_map VrfCustB 50002

# docker-sonic-vs ships with bgpd stopped and no service for bfdd, so start both.
until supervisorctl status zebra | grep -q RUNNING; do sleep 1; done
supervisorctl start bgpd || true
pgrep -x bfdd >/dev/null || /usr/lib/frr/bfdd -d -A 127.0.0.1
sleep 3

vtysh <<EOF
configure terminal
vrf VrfCustB
vni 50002
exit-vrf
EOF

vtysh <<EOF
configure terminal
router bgp 65004
bgp router-id 10.255.1.14
no bgp ebgp-requires-policy
neighbor 10.0.1.6 remote-as 65000
neighbor 10.0.1.6 description SPINE1
neighbor 10.0.2.6 remote-as 65000
neighbor 10.0.2.6 description SPINE2
address-family ipv4 unicast
network 10.255.1.14/32
maximum-paths 2
exit-address-family
address-family l2vpn evpn
neighbor 10.0.1.6 activate
neighbor 10.0.2.6 activate
advertise-all-vni
exit-address-family
EOF

vtysh <<EOF
configure terminal
router bgp 65004 vrf VrfCustB
bgp router-id 10.255.1.14
no bgp ebgp-requires-policy
address-family ipv4 unicast
redistribute connected
exit-address-family
address-family l2vpn evpn
advertise ipv4 unicast
route-target import 65000:50002
route-target export 65000:50002
exit-address-family
EOF

vtysh <<EOF
configure terminal
router bgp 65004
neighbor 10.0.1.6 bfd strict hold-time 1
neighbor 10.0.2.6 bfd strict hold-time 1
EOF
