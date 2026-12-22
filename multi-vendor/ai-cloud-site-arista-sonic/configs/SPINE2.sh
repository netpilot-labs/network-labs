#!/bin/bash
# SPINE2: SONiC, spine, AS 65000. Runs once at deploy.
set -e

# Wait for the last front panel port, then for the switch to settle.
until ip link show Ethernet12 >/dev/null 2>&1; do sleep 1; done
sleep 5

config interface startup Ethernet0
config interface startup Ethernet4
config interface startup Ethernet8
config interface startup Ethernet12
config interface ip add Ethernet0 10.0.2.0/31
config interface ip add Ethernet4 10.0.2.2/31
config interface ip add Ethernet8 10.0.2.4/31
config interface ip add Ethernet12 10.0.2.6/31
config loopback add Loopback0
config interface ip add Loopback0 10.255.0.2/32

# docker-sonic-vs ships with bgpd stopped and no service for bfdd, so start both.
until supervisorctl status zebra | grep -q RUNNING; do sleep 1; done
supervisorctl start bgpd || true
pgrep -x bfdd >/dev/null || /usr/lib/frr/bfdd -d -A 127.0.0.1
sleep 3

vtysh <<EOF
configure terminal
router bgp 65000
bgp router-id 10.255.0.2
no bgp ebgp-requires-policy
neighbor 10.0.2.1 remote-as 65001
neighbor 10.0.2.1 description LEAF1
neighbor 10.0.2.3 remote-as 65002
neighbor 10.0.2.3 description LEAF2
neighbor 10.0.2.5 remote-as 65003
neighbor 10.0.2.5 description LEAF3
neighbor 10.0.2.7 remote-as 65004
neighbor 10.0.2.7 description LEAF4
address-family ipv4 unicast
network 10.255.0.2/32
exit-address-family
address-family l2vpn evpn
neighbor 10.0.2.1 activate
neighbor 10.0.2.1 attribute-unchanged next-hop
neighbor 10.0.2.3 activate
neighbor 10.0.2.3 attribute-unchanged next-hop
neighbor 10.0.2.5 activate
neighbor 10.0.2.5 attribute-unchanged next-hop
neighbor 10.0.2.7 activate
neighbor 10.0.2.7 attribute-unchanged next-hop
exit-address-family
EOF

vtysh <<EOF
configure terminal
router bgp 65000
neighbor 10.0.2.1 bfd strict hold-time 1
neighbor 10.0.2.3 bfd strict hold-time 1
neighbor 10.0.2.5 bfd strict hold-time 1
neighbor 10.0.2.7 bfd strict hold-time 1
EOF
