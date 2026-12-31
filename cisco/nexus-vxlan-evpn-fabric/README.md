# Cisco Nexus VXLAN EVPN fabric on real NX-OS

One spine and two leaves on Cisco Nexus 9000v (NX-OS 10.3(10)): OSPF as the underlay between the loopbacks, iBGP EVPN in AS 65000 with the spine as route reflector, VLAN 10 on VNI 10010 on both leaves with an anycast gateway at 192.168.10.1, and a Linux host on each leaf. The configs here are the ones an AI agent wrote and deployed from one prompt in a recorded run, with every layer checked on the switches afterwards.

![spine1 (Cisco Nexus 9000v) links to leaf1 and leaf2 (Cisco Nexus 9000v). OSPF underlay and iBGP EVPN with spine1 as route reflector. leaf1 and leaf2 carry VLAN 10 on VNI 10010 with the anycast gateway 192.168.10.1. host1 (Linux, .11) on leaf1, host2 (Linux, .12) on leaf2](topology.png)

## The lab

| Node | Interface | Address |
|---|---|---|
| spine1 | loopback0 (router ID, BGP source) | 10.255.0.1/32 |
| spine1 | Ethernet1/1 (to leaf1) | 10.0.1.0/31 |
| spine1 | Ethernet1/2 (to leaf2) | 10.0.2.0/31 |
| leaf1 | loopback0 / loopback1 (VTEP) | 10.255.0.11/32 / 10.255.1.11/32 |
| leaf1 | Ethernet1/1 (to spine1) | 10.0.1.1/31 |
| leaf2 | loopback0 / loopback1 (VTEP) | 10.255.0.12/32 / 10.255.1.12/32 |
| leaf2 | Ethernet1/1 (to spine1) | 10.0.2.1/31 |
| leaf1, leaf2 | Vlan10 (anycast gateway) | 192.168.10.1/24 |
| host1 | eth1 (on leaf1 Ethernet1/2) | 192.168.10.11/24 |
| host2 | eth1 (on leaf2 Ethernet1/2) | 192.168.10.12/24 |

OSPF process UNDERLAY in area 0, the fabric links point-to-point at MTU 9216. Ingress replication over BGP, no multicast underlay. The leaves also carry VRF TENANT with L3 VNI 50000 on VLAN 500 for the gateway: the agent added it on its own and said so in its answer.

## Run it

```bash
git clone https://github.com/netpilot-labs/network-labs
cd network-labs/cisco/nexus-vxlan-evpn-fabric
sudo containerlab deploy -t nexus-vxlan-evpn-fabric.clab.yml
```

Each Nexus 9000v is a VM inside its container and takes a few minutes to boot. Wait until `docker logs clab-nexus-vxlan-evpn-fabric-leaf1` shows `Startup complete` on all three switches, then give them a minute to settle before the checks.

```bash
sudo containerlab destroy -t nexus-vxlan-evpn-fabric.clab.yml --cleanup
```

## Check it

Check in this order, underlay first, then the overlay, then the data plane:

```
spine1# show ip ospf neighbors           ! 2 neighbors, both FULL
spine1# show bgp l2vpn evpn summary      ! 10.255.0.11 and 10.255.0.12 up, a prefix count on each (it grows as the hosts send traffic)
leaf1#  show nve peers                   ! 10.255.1.12 Up, learn type CP
leaf1#  show nve vni                     ! 10010 L2 Up, 50000 L3 Up
leaf2#  show bgp l2vpn evpn              ! both host MACs as [2] routes
```

```bash
docker exec clab-nexus-vxlan-evpn-fabric-host1 ping -c 3 192.168.10.12
```

NX-OS drops a startup line it cannot apply without an error, so read `show running-config` back on each switch before you trust the fabric. The host MACs show up in EVPN only after the hosts send traffic: ping first, then read the type-2 routes. After host1's ping the spine typically reads 3 prefixes from leaf1 and 2 from leaf2, not 3 each: leaf1 learns host1's IP from its ARP request, while host2 only answers that ARP, so leaf2 advertises host2's MAC route without a MAC+IP route. That is normal NX-OS behaviour, not a broken fabric.

## Tested on

The recorded NetPilot run on 2026-12-13: Cisco Nexus 9000v, NX-OS 10.3(10), and network-multitool (the `latest` tag that day).

- OSPF FULL on both spine links, BGP EVPN 2 of 2 on the route reflector, NVE peer Up (CP) on both leaves
- Each remote host MAC as a type-2 route via the other VTEP, label 10010
- host1 to host2 10 of 10 by the agent and 3 of 3 by hand, 0% loss
- 6 of 6 checks on the first turn, no line fixed by hand

## Get the image

You bring the Nexus 9000v image yourself: it is Cisco's software, under Cisco's license. Download the Nexus 9000v qcow2 for NX-OS 10.3(10) from your Cisco account and build the container with [vrnetlab](https://github.com/srl-labs/vrnetlab) in `vrnetlab/cisco/n9kv`: its README has the steps. The lab uses `vrnetlab/cisco_n9kv:10.3.10.M`. For another tag, change the `image` line under `kinds`. Cisco states about 10 GB of memory for each Nexus 9000v.

## Build it from one prompt

[The prompt](https://github.com/netpilot-labs/example-prompts/blob/main/data-center/cisco-nexus-vxlan-evpn-fabric.md) states this fabric in plain words, builds it in [NetPilot](https://www.netpilot.io/cisco-nexus-lab) on real NX-OS with no server of your own, and proves each layer on the switches.

The [tutorial](https://www.netpilot.io/blog/cisco-nexus-vxlan-evpn-lab) walks through every NX-OS line and show command from the recorded run, and the [video](https://www.youtube.com/watch?v=PAyavaA6fs0) shows the build and the checks.

## License

BSD 3-Clause. The topology and configs are by the NetPilot team. NetPilot is AI for enterprise network engineering: https://www.netpilot.io
