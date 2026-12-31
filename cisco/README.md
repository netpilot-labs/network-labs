# Cisco labs for containerlab

containerlab labs on real Cisco IOS, using the `cisco_iol` kind (Cisco IOL), and on real NX-OS, using the `cisco_n9kv` kind (Cisco Nexus 9000v). Every config and number here came from a real run.

| Lab | What it builds | Tutorial |
|---|---|---|
| [ccna-ospf-mtu](ccna-ospf-mtu) | The classic CCNA OSPF lab: two Cisco IOL routers in area 0 and a Linux host on each LAN, with one stray MTU to find. Includes the fixed lab as a Packet Tracer `.pkt` | [The same CCNA lab on real Cisco IOS](https://www.netpilot.io/blog/network-simulator-online-free#the-same-ccna-lab-on-real-cisco-ios) |
| [nexus-vxlan-evpn-fabric](nexus-vxlan-evpn-fabric) | A Cisco Nexus VXLAN EVPN fabric on NX-OS: one spine as route reflector, two leaves as VTEPs, VLAN 10 on VNI 10010 with an anycast gateway, a Linux host on each leaf. Its image and memory notes are in its own README | [Cisco Nexus VXLAN EVPN lab on real NX-OS](https://www.netpilot.io/blog/cisco-nexus-vxlan-evpn-lab) |
| [catalyst-to-nexus-core-cutover](catalyst-to-nexus-core-cutover) | An old Cisco core pair with HSRP gateways and a new Nexus pair beside it: the traffic moved over in five steps with pings running, then moved back | [Network cutover plan, rehearsed](https://www.netpilot.io/blog/network-cutover-rehearsal?utm_source=github&utm_medium=organic&utm_campaign=2027-01-cisco-core-replacement) |
| [terraform-nexus-trunk](terraform-nexus-trunk) | Two Nexus 9000v switches with one trunk and a Terraform change that cuts two VLANs while the plan says 0 to destroy, with the fixed change and the checks |  |
| [hub-spoke-ospf](hub-spoke-ospf) | A head office and two branches on three Cisco IOL routers in OSPF area 0, a Linux host on each LAN, with an OSPF area mismatch to plant and find. Includes the handover document an AI agent wrote for it | [Five tasks, one scorecard](https://www.netpilot.io/blog/ai-tools-for-network-engineers#tested-on-a-real-cisco-lab-five-tasks-one-scorecard) |
| [azure-outage-ip-sla](azure-outage-ip-sla) | The Azure outage from a customer's edge: one Cisco IOL router, an office PC and two web servers on one address, with an IP SLA ping check that misses a frozen service and a page check that fails over | [Why your router's ping check never failed over](https://www.netpilot.io/blog/azure-outage-ip-sla-health-check) |
| [azure-outage-dns-timeouts](azure-outage-dns-timeouts) | The Azure DNS outage from a branch: one Cisco IOL router that forwards the office's DNS to one flaky resolver, an office PC that times 20 lookups, and a second resolver with a shorter timeout as the change |  |
| [retn-ban-leave-an-as](retn-ban-leave-an-as) | The RETN ban as a change on your own edge: five Cisco IOL routers, one playing RETN in AS 9002, an AS-path filter that empties the BGP table while the default route still carries the traffic there, then the fix and the rollback | [How to prove an AS is out of your BGP paths](https://www.netpilot.io/blog/retn-ban-as-path-filter-default-route) |

What changes between Cisco Packet Tracer and real Cisco IOS, protocol by protocol: [Packet Tracer vs real Cisco IOS](https://www.netpilot.io/packet-tracer-vs-real-ios).

## Requirements

- containerlab, with Docker on a Linux host
- The Cisco IOL image, which you bring yourself
- About 1 GiB of memory per IOL router

## Get the image

This repository does not include Cisco IOL and never will. It is Cisco's software, under Cisco's license. Get the IOL image through your Cisco account (Cisco Modeling Labs ships it), then build the container image with [vrnetlab](https://github.com/srl-labs/vrnetlab) in `vrnetlab/cisco/iol`, following its README. The labs use `vrnetlab/cisco_iol:17.12.1`. For another release, change the `image` lines in the topology file.

## Run the lab

```bash
git clone https://github.com/netpilot-labs/network-labs
cd network-labs/cisco/ccna-ospf-mtu
sudo containerlab deploy -t ccna-ospf-mtu.clab.yml
```

```bash
sudo containerlab destroy -t ccna-ospf-mtu.clab.yml --cleanup
```

## Build it from one prompt

On NetPilot the same lab builds from one prompt in the browser, with nothing installed on your machine: [open the prompt prefilled](https://www.netpilot.io/blog/network-simulator-online-free#the-same-ccna-lab-on-real-cisco-ios). You upload your Cisco IOL image once.

## License

BSD 3-Clause. The topology and configs are by the NetPilot team. NetPilot is AI for enterprise network engineering: https://www.netpilot.io
