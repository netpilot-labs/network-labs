# Learning track: network engineering on real devices

The topics engineers search for most, in order, each as a lesson on real network operating systems: a lab you deploy in containerlab, the video that walks through it, the image it needs and how to run it. Every lab below was deployed and checked on a real run. A lesson marked "coming" has its lab and video in the works. Watch this page or the [NetPilot YouTube channel](https://www.youtube.com/@NetPilotio) for it.

Studying for the CCNA in Cisco Packet Tracer? The free course is in [ccna-packet-tracer-labs](https://github.com/netpilot-labs/ccna-packet-tracer-labs).

## Before you start

**Images.** Each lesson says which image it needs:

- **Free, public:** free for anyone. Nokia SR Linux, FRR and MikroTik RouterOS (CHR) pull on deploy. SONiC (community VS) is a free download you load into Docker once: [Get the image](../sonic/README.md#get-the-image).
- **Bring your own:** the vendor's software under the vendor's license, never included here. Cisco IOS (IOL), NX-OS and IOS XR, Juniper vJunos and cRPD, Arista cEOS, Fortinet FortiGate. Each vendor's README says where to get the image and how to build it: [Cisco](../cisco), [Juniper](../juniper), [Arista](../arista), [Fortinet](../fortinet).

Where a lesson needs a vendor image, it names a lab on free images that covers the same idea when one exists.

**Run it yourself.** You need containerlab and Docker on a Linux host. Some images also need KVM. From a lesson's lab folder:

```bash
git clone https://github.com/netpilot-labs/network-labs
cd network-labs/<vendor>/<lab>
sudo containerlab deploy -t <lab>.clab.yml
sudo containerlab destroy -t <lab>.clab.yml --cleanup   # when you are done
```

**Run it in NetPilot.** No Linux host? Each lab links the prompt that builds the same lab in the browser in [NetPilot](https://www.netpilot.io). The free plan includes a live lab with Nokia SR Linux, FRR and Linux hosts, and Cisco IOL once you upload your own image. [Pricing](https://www.netpilot.io/pricing) lists what each plan runs.

## The lessons

| # | Lesson | Lab | Image | Video |
|---|---|---|---|---|
| 1 | [OSPF: neighbors up, and the one setting that breaks them](#1-ospf-neighbors-up-and-the-one-setting-that-breaks-them) | [ccna-ospf-mtu](../cisco/ccna-ospf-mtu) | bring your own (free option) | [watch](https://www.youtube.com/watch?v=OgvgcCUHu8g) |
| 2 | [BGP: eBGP between three autonomous systems](#2-bgp-ebgp-between-three-autonomous-systems) | [ebgp-three-as-arista-nokia-frr](../multi-vendor/ebgp-three-as-arista-nokia-frr) | bring your own (free option) | [watch](https://www.youtube.com/watch?v=KepXpc5MMjM) |
| 3 | [BGP: two ISPs and a failover you time](#3-bgp-two-isps-and-a-failover-you-time) | [dual-isp-bgp-edge-cisco-juniper](../multi-vendor/dual-isp-bgp-edge-cisco-juniper) | bring your own | [watch](https://www.youtube.com/watch?v=8GpKEN1sfLU) |
| 4 | [VLANs and a redundant gateway](#4-vlans-and-a-redundant-gateway) | [mlag-pair](../arista/mlag-pair) | bring your own | coming |
| 5 | [NAT and firewall policy](#5-nat-and-firewall-policy) | [fortigate-zones-policy-nat](../fortinet/fortigate-zones-policy-nat) | bring your own (free option) | [watch](https://www.youtube.com/watch?v=NTI95FHN6xo) |
| 6 | [IPv6: addressing, OSPFv3 and BGP over IPv6](#6-ipv6-addressing-ospfv3-and-bgp-over-ipv6) | [ipv6-dual-stack-filter-srl-frr](../multi-vendor/ipv6-dual-stack-filter-srl-frr) | free, public | [watch](https://www.youtube.com/watch?v=cfccQehxuDw) |
| 7 | [Troubleshooting: find and fix real faults](#7-troubleshooting-find-and-fix-real-faults) | [course-lab-planted-faults-cisco-arista](../multi-vendor/course-lab-planted-faults-cisco-arista) | bring your own | [watch](https://www.youtube.com/watch?v=uZ4NeeqMeuk) |
| 8 | [Packet captures: read OSPF and BGP in Wireshark](#8-packet-captures-read-ospf-and-bgp-in-wireshark) | coming | | coming |
| 9 | [Data center: EVPN-VXLAN on a spine and leaves](#9-data-center-evpn-vxlan-on-a-spine-and-leaves) | [evpn-l2vni](../sonic/evpn-l2vni) | free, public | coming |

### 1. OSPF: neighbors up, and the one setting that breaks them

- **Lab:** [cisco/ccna-ospf-mtu](../cisco/ccna-ospf-mtu): two Cisco IOS routers in OSPF area 0 and a host on each LAN, with one stray MTU that keeps the neighbors from reaching Full.
- **Video:** [Packet Tracer vs Real Cisco IOS: Your CCNA Lab Online, No Install](https://www.youtube.com/watch?v=OgvgcCUHu8g)
- **Image:** Cisco IOL, bring your own. On free images: [mikrotik/chr-two-routers](../mikrotik/chr-two-routers), two RouterOS routers with OSPF over one link.
- **Run it:** `cd cisco/ccna-ospf-mtu && sudo containerlab deploy -t ccna-ospf-mtu.clab.yml`, or [the prompt](https://github.com/netpilot-labs/example-prompts/blob/main/troubleshooting/cisco-ios-ospf-mtu-mismatch.md) in NetPilot.
- **Next:** [cisco/hub-spoke-ospf](../cisco/hub-spoke-ospf) (a head office, two branches and an area mismatch) and [multi-vendor/ospf-three-vendor-cisco-arista-junos](../multi-vendor/ospf-three-vendor-cisco-arista-junos) (Cisco, Arista and Juniper in one area).

### 2. BGP: eBGP between three autonomous systems

- **Lab:** [multi-vendor/ebgp-three-as-arista-nokia-frr](../multi-vendor/ebgp-three-as-arista-nokia-frr): an Arista, a Nokia and an FRR router, each in its own AS, with loopback reachability end to end.
- **Video:** [BGP Neighbor Stuck in Active? 3 Faults on Arista, Nokia and FRR](https://www.youtube.com/watch?v=KepXpc5MMjM), the same three systems with both sessions down
- **Image:** Arista cEOS, bring your own. Nokia SR Linux and FRR, free, public. On free images only: [sonic/bgp-leaf-spine](../sonic/bgp-leaf-spine), two spines and two leaves with eBGP and ECMP.
- **Run it:** `cd multi-vendor/ebgp-three-as-arista-nokia-frr && sudo containerlab deploy -t ebgp-three-as.clab.yml`, or [the prompt](https://github.com/netpilot-labs/example-prompts/blob/main/routing/bgp-ebgp-three-as.md) in NetPilot.
- **Next:** [arista/two-switches](../arista/two-switches) (eBGP between two cEOS switches) and [multi-vendor/bgp-neighbor-three-faults](../multi-vendor/bgp-neighbor-three-faults): the same three systems with both sessions down, three faults to find and the answers folded (Arista cEOS, bring your own, or a version on free images), the lab in the video.

### 3. BGP: two ISPs and a failover you time

- **Lab:** [multi-vendor/dual-isp-bgp-edge-cisco-juniper](../multi-vendor/dual-isp-bgp-edge-cisco-juniper): an enterprise edge with a Cisco router to ISP A, a Juniper router to ISP B, iBGP and an Arista core, and a silent ISP A failure timed with and without BFD.
- **Video:** [BGP Failover Tested Before the Build: Cisco, Juniper, Two ISPs](https://www.youtube.com/watch?v=8GpKEN1sfLU)
- **Image:** Cisco IOL, Juniper vJunos and Arista cEOS, bring your own. FRR for the ISPs, free, public.
- **Run it:** `cd multi-vendor/dual-isp-bgp-edge-cisco-juniper && sudo containerlab deploy -t dual-isp-bgp-edge.clab.yml`, or [the prompt](https://github.com/netpilot-labs/example-prompts/blob/main/multi-vendor/dual-isp-bgp-edge-failover-test.md) in NetPilot.

### 4. VLANs and a redundant gateway

- **Lab:** [arista/mlag-pair](../arista/mlag-pair): two Arista switches in one MLAG domain with gateways on VLANs 10 and 20, a host on an LACP bond and a third switch on an MLAG port channel.
- **Video:** coming
- **Image:** Arista cEOS, bring your own.
- **Run it:** `cd arista/mlag-pair && sudo containerlab deploy -t mlag-pair.clab.yml`, or [the prompt](https://github.com/netpilot-labs/example-prompts/blob/main/data-center/arista-mlag-varp-pair.md) in NetPilot.
- **Next:** [multi-vendor/cisco-to-arista-distribution-swap](../multi-vendor/cisco-to-arista-distribution-swap) (a Cisco campus pair with HSRP on two VLANs, moved to Arista). A VLAN and trunk lab on Cisco switches is coming.

### 5. NAT and firewall policy

- **Lab:** [fortinet/fortigate-zones-policy-nat](../fortinet/fortigate-zones-policy-nat): one FortiGate between an inside and an outside zone, source NAT out, nothing in, and a deny above the allow that blocks ping while web traffic works.
- **Video:** [FortiGate Lab in Minutes: Build Zones, NAT and a Firewall Policy, No EVE-NG](https://www.youtube.com/watch?v=NTI95FHN6xo)
- **Image:** Fortinet FortiGate, bring your own. On free images: [mikrotik/mtcna-practice](../mikrotik/mtcna-practice), a RouterOS gateway with DHCP, NAT and a firewall to build.
- **Run it:** `cd fortinet/fortigate-zones-policy-nat && sudo containerlab deploy -t fortigate-zones-policy-nat.clab.yml`, or [the prompt](https://github.com/netpilot-labs/example-prompts/blob/main/security/fortigate-zones-policy-nat.md) in NetPilot.
- **Next:** [mikrotik/dual-wan-pcc](../mikrotik/dual-wan-pcc) (two WAN links, load balancing and failover, free images).

### 6. IPv6: addressing, OSPFv3 and BGP over IPv6

- **Lab:** [multi-vendor/ipv6-dual-stack-filter-srl-frr](../multi-vendor/ipv6-dual-stack-filter-srl-frr): a Nokia SR Linux and an FRR router with a host behind each, IPv4 and IPv6 on every link, OSPFv2 and OSPFv3 in area 0, and one silent fault: IPv4 works end to end and IPv6 does not, with the answer key folded.
- **Video:** [IPv6 Neighbor Discovery Blocked: Why Ping Fails on Nokia SR Linux](https://www.youtube.com/watch?v=cfccQehxuDw)
- **Image:** Nokia SR Linux and FRR, free, public.
- **Run it:** `cd multi-vendor/ipv6-dual-stack-filter-srl-frr && sudo containerlab deploy -t ipv6-dual-stack-filter.clab.yml`, or [the prompt](https://github.com/netpilot-labs/example-prompts/blob/main/troubleshooting/ipv6-fails-ipv4-works-acl-neighbor-discovery.md) in NetPilot.
- **Next:** [multi-vendor/course-lab-planted-faults-cisco-arista](../multi-vendor/course-lab-planted-faults-cisco-arista) runs OSPFv3 and eBGP over IPv6 beside IPv4, with seven IPv6 checks (Cisco IOL and Arista cEOS, bring your own).

### 7. Troubleshooting: find and fix real faults

- **Lab:** [multi-vendor/course-lab-planted-faults-cisco-arista](../multi-vendor/course-lab-planted-faults-cisco-arista): OSPF inside, eBGP to a provider, three faults easy to hard, each in its own file you paste into the clean lab, 14 checks and the answer key.
- **Video:** [The Blueprint Changed: Rebuild and Re-Test a Cisco and Arista Course Lab in Minutes](https://www.youtube.com/watch?v=uZ4NeeqMeuk)
- **Image:** Cisco IOL and Arista cEOS, bring your own.
- **Run it:** `cd multi-vendor/course-lab-planted-faults-cisco-arista && sudo containerlab deploy -t ccnp-tshoot-ospf-ebgp-01.clab.yml`, or [the prompt](https://github.com/netpilot-labs/example-prompts/blob/main/troubleshooting/course-lab-planted-faults-cisco-arista.md) in NetPilot.
- **Next, one fault each:** [multi-vendor/bgp-next-hop-branch-fault](../multi-vendor/bgp-next-hop-branch-fault) (every BGP session up, half the office cut off), [cisco/interview-ospf-bgp-troubleshooting](../cisco/interview-ospf-bgp-troubleshooting) (three faults for an interview), [cisco/azure-outage-ip-sla](../cisco/azure-outage-ip-sla) (a health check that stays up while the service is down) and [multi-vendor/router-swap-control-plane-flood](../multi-vendor/router-swap-control-plane-flood) (a new router that floods the old core).

### 8. Packet captures: read OSPF and BGP in Wireshark

- **Lab:** coming
- **Video:** coming

### 9. Data center: EVPN-VXLAN on a spine and leaves

- **Lab:** [sonic/evpn-l2vni](../sonic/evpn-l2vni): one spine, two leaves and two hosts with VLAN 100 stretched over VNI 10100.
- **Video:** coming
- **Image:** SONiC (community VS), free, public.
- **Run it:** `cd sonic/evpn-l2vni && sudo containerlab deploy -t evpn-l2vni.clab.yml`, or [the prompt](https://github.com/netpilot-labs/example-prompts/blob/main/data-center/sonic-evpn-vxlan-l2vni.md) in NetPilot.
- **Next, on vendor images:** [juniper/evpn-vxlan-spine-leaf](../juniper/evpn-vxlan-spine-leaf) (Juniper), [cisco/nexus-vxlan-evpn-fabric](../cisco/nexus-vxlan-evpn-fabric) (Cisco NX-OS) and [multi-vendor/evpn-vxlan-arista-nokia-cisco-edge](../multi-vendor/evpn-vxlan-arista-nokia-cisco-edge) (Arista, Nokia and Cisco, [watch](https://www.youtube.com/watch?v=IyGWNQsMI28)).

## Business tasks

Rehearsing a migration, testing a change or validating a design? The same labs, sorted by the job, are in [Find a lab by task](../README.md#find-a-lab-by-task).
