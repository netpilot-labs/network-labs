<p align="center">
  <a href="https://www.netpilot.io">
    <img src="https://www.netpilot.io/netpilot-logo.svg" alt="NetPilot" width="240" />
  </a>
</p>

# Network labs for containerlab

Tested network labs you can copy and deploy: the containerlab topology, the device configs, and what the lab was tested on. Cisco IOS and NX-OS, Juniper vJunos, Arista cEOS, Fortinet FortiGate, Nokia SR Linux, FRR, SONiC and MikroTik RouterOS, from CCNA practice to EVPN-VXLAN fabrics and router hardening. Every lab here was deployed and checked on a real run.

Need a lab for a change, a design review, a certification or a customer demo? Find it below, clone the repo and run one command. Each lab also links to the prompt that builds it in [NetPilot](https://www.netpilot.io), where an AI agent builds the same lab in the browser with nothing to install. All the prompts are in [example-prompts](https://github.com/netpilot-labs/example-prompts).

## Find a lab by task

- **Rehearse a network migration before the cutover:** [cisco-to-arista-distribution-swap](multi-vendor/cisco-to-arista-distribution-swap) · [router-swap-control-plane-flood](multi-vendor/router-swap-control-plane-flood)
- **Test a network change before production:** [provider-edge-dc-fabric-junos-arista](multi-vendor/provider-edge-dc-fabric-junos-arista) · [provider-core-xr-nexus-chg-4412](multi-vendor/provider-core-xr-nexus-chg-4412)
- **Validate a network design before you build it:** [evpn-vxlan-arista-nokia-cisco-edge](multi-vendor/evpn-vxlan-arista-nokia-cisco-edge) · [dual-isp-bgp-edge-cisco-juniper](multi-vendor/dual-isp-bgp-edge-cisco-juniper) · [srv6-core-xrd-vjunos-srlinux](multi-vendor/srv6-core-xrd-vjunos-srlinux)
- **Get hands on a vendor's data center fabric:** [nexus-vxlan-evpn-fabric](cisco/nexus-vxlan-evpn-fabric) (Cisco NX-OS) · [evpn-vxlan-spine-leaf](juniper/evpn-vxlan-spine-leaf) (Juniper)
- **Reproduce and fix a fault, or run a troubleshooting interview or course:** [ccna-ospf-mtu](cisco/ccna-ospf-mtu) · [hub-spoke-ospf](cisco/hub-spoke-ospf) · [interview-ospf-bgp-troubleshooting](cisco/interview-ospf-bgp-troubleshooting) · [course-lab-planted-faults-cisco-arista](multi-vendor/course-lab-planted-faults-cisco-arista) · [bgp-next-hop-branch-fault](multi-vendor/bgp-next-hop-branch-fault) · [azure-outage-ip-sla](cisco/azure-outage-ip-sla)
- **Practise for a certification:** [ccna-ospf-mtu](cisco/ccna-ospf-mtu) (CCNA) · [jncia-practice](juniper/jncia-practice) (JNCIA-Junos) · [mtcna-practice](mikrotik/mtcna-practice) (MTCNA)
- **No Linux host?** Each lab's prompt builds the same lab in the browser in [NetPilot](https://www.netpilot.io): a cloud alternative to running GNS3, EVE-NG or containerlab yourself.

## The labs

| Lab | Vendor | What it builds | Cert | Image | Tested on | Prompt | Tutorial |
|---|---|---|---|---|---|---|---|
| [ccna-ospf-mtu](cisco/ccna-ospf-mtu) | Cisco IOS | Two IOL routers in OSPF area 0 and a host on each LAN, one stray MTU to find. Includes the fixed lab as a Packet Tracer `.pkt` | CCNA | bring your own | IOL 17.12.1 | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/troubleshooting/cisco-ios-ospf-mtu-mismatch.md) | [read](https://www.netpilot.io/blog/network-simulator-online-free#the-same-ccna-lab-on-real-cisco-ios) · [watch](https://www.youtube.com/watch?v=OgvgcCUHu8g) |
| [hub-spoke-ospf](cisco/hub-spoke-ospf) | Cisco IOS | A head office and two branches in OSPF area 0, an area mismatch to plant and find, and the handover document an agent wrote |  | bring your own | IOL 17.12.1 | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/troubleshooting/ai-five-jobs-cisco-ios.md) | [read](https://www.netpilot.io/blog/ai-tools-for-network-engineers#tested-on-a-real-cisco-lab-five-tasks-one-scorecard) · [watch](https://www.youtube.com/watch?v=H2xePvVEauA) |
| [interview-ospf-bgp-troubleshooting](cisco/interview-ospf-bgp-troubleshooting) | Cisco IOS | A network engineer interview lab: four IOL routers and two hosts, a branch with a primary and a backup BGP circuit, three OSPF and BGP faults easy to hard, and the answer key |  | bring your own | IOL 17.12.1 | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/troubleshooting/network-engineer-interview-lab.md) |  |
| [azure-outage-ip-sla](cisco/azure-outage-ip-sla) | Cisco IOS | The Azure outage from a customer's edge: an IP SLA ping check that stays up while the service behind it is frozen, the page check that fails over, and the failover timed |  | bring your own | IOL 17.12.1 | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/change-validation/azure-outage-health-check.md) | [read](https://www.netpilot.io/blog/azure-outage-ip-sla-health-check) |
| [nexus-vxlan-evpn-fabric](cisco/nexus-vxlan-evpn-fabric) | Cisco NX-OS | A spine and two leaves on Nexus 9000v: OSPF underlay, iBGP EVPN with the spine as route reflector, VLAN 10 on VNI 10010 with an anycast gateway, each layer checked on the CLI | | bring your own | Nexus 9000v 10.3(10) | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/data-center/cisco-nexus-vxlan-evpn-fabric.md) || [read](https://www.netpilot.io/blog/cisco-nexus-vxlan-evpn-lab) |
| [jncia-practice](juniper/jncia-practice) | Juniper vJunos | Two vJunos-routers and two hosts, seven exercises mapped to the JN0-106 objectives | JNCIA-Junos | bring your own | vJunos 26.2R1.7, containerlab 0.77.0 | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/routing/juniper-vjunos-ospf-two-routers.md) | [read](https://www.netpilot.io/blog/jncia-practice-lab) |
| [evpn-vxlan-spine-leaf](juniper/evpn-vxlan-spine-leaf) | Juniper vJunos | A spine and two leaves: OSPF underlay, BGP EVPN overlay, VLAN 10 on VNI 10010 | | bring your own | vJunos 26.2R1.7, containerlab 0.77.0 | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/data-center/juniper-evpn-vxlan-vjunos.md) | [read](https://www.netpilot.io/blog/juniper-evpn-vxlan-lab) |
| [ebgp-three-as-arista-nokia-frr](multi-vendor/ebgp-three-as-arista-nokia-frr) | Arista cEOS, Nokia SR Linux, FRR | Three routers in three autonomous systems with eBGP and loopback reachability end to end | | bring your own (cEOS), free, public (SR Linux, FRR) | cEOS 4.36.1F, SR Linux 25.10.1, FRR 10.7.1, containerlab 0.83.0 | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/routing/bgp-ebgp-three-as.md#from-claude) | [read](https://www.netpilot.io/blog/netpilot-in-claude#multi-vendor-ebgp-from-one-prompt) |
| [ospf-three-vendor-cisco-arista-junos](multi-vendor/ospf-three-vendor-cisco-arista-junos) | Cisco IOL, Arista cEOS, Juniper cRPD | Three routers from three vendors in OSPF area 0 with loopback reachability end to end | | bring your own | IOL 17.12.1, cEOS 4.36.1F, cRPD 23.2R1.13 | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/multi-vendor/all-vendors-ospf-area-0.md#from-chatgpt) | [read](https://www.netpilot.io/blog/chatgpt-multi-vendor-network-lab) · [watch](https://www.youtube.com/watch?v=RSbXFoUDr98) |
| [evpn-vxlan-arista-nokia-cisco-edge](multi-vendor/evpn-vxlan-arista-nokia-cisco-edge) | Arista cEOS, Nokia SR Linux, Cisco IOL | Two spines, an Arista border leaf and a Nokia leaf: eBGP underlay with BFD, BGP EVPN overlay, a stretched VLAN, a routed VRF and a Cisco WAN edge sending the default route, tested with a spine down | | bring your own (cEOS, IOL), free, public (SR Linux) | cEOS 4.36.1F, SR Linux 25.10.1, IOL 17.12.1, containerlab 0.77.0 | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/multi-vendor/evpn-vxlan-fabric-design-check.md) | [read](https://www.netpilot.io/blog/validate-evpn-vxlan-fabric-design) · [watch](https://www.youtube.com/watch?v=IyGWNQsMI28) |
| [dual-isp-bgp-edge-cisco-juniper](multi-vendor/dual-isp-bgp-edge-cisco-juniper) | Cisco IOL, Juniper vJunos, Arista cEOS, FRR | An enterprise internet edge with two ISPs: a Cisco edge to ISP A, a Juniper edge to ISP B, iBGP and an Arista core, ISP A primary both ways, and a silent ISP A failure timed with and without BFD | | bring your own (IOL, vJunos, cEOS), free, public (FRR) | IOL 17.12.1, vJunos 26.2R1.7, cEOS 4.36.1F, FRR 10.7.1 | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/multi-vendor/dual-isp-bgp-edge-failover-test.md) | [read](https://www.netpilot.io/blog/dual-isp-bgp-failover-design-test) · [watch](https://www.youtube.com/watch?v=8GpKEN1sfLU) |
| [provider-edge-dc-fabric-junos-arista](multi-vendor/provider-edge-dc-fabric-junos-arista) | Juniper vJunos, Arista cEOS | A hosting provider's Junos edge with eBGP to an Arista transit and a Junos and Arista EVPN-VXLAN fabric, before and after a customer turn-up that tightens the edge export: the same five checks on both, 5 prefixes to the transit down to 2 | | bring your own | vJunos 26.2R1.7, cEOS 4.36.1F | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/multi-vendor/juniper-provider-change-rehearsal.md) |  |
| [provider-core-xr-nexus-chg-4412](multi-vendor/provider-core-xr-nexus-chg-4412) | Cisco XRd, Cisco Nexus 9000v | A regional provider's IOS XR core and Nexus DC edge from their running configs, before and after a change that drains a core link, moves the Nexus's preferred uplink and tightens the policy toward the DC: the same six checks on both, 0 of 1,500 pings lost during the change | | bring your own | XRd 26.2.1, Nexus 9000v 10.3(10)M | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/multi-vendor/ios-xr-nexus-change-rehearsal.md) |  |
| [cisco-to-arista-distribution-swap](multi-vendor/cisco-to-arista-distribution-swap) | Cisco IOL, Arista cEOS | A Cisco campus distribution pair with HSRP, OSPF and a web-blocking access list, then the same pair on Arista with the configs translated: the same six checks and a timed failure on both, and a verdict before the order | | bring your own (IOL, cEOS) | IOL 17.12.1, cEOS 4.36.1F | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/change-validation/vendor-migration-cisco-to-arista.md) | [read](https://www.netpilot.io/blog/cisco-to-arista-migration-lab) · [watch](https://www.youtube.com/watch?v=0S3L_3ZcMG8) |
| [router-swap-control-plane-flood](multi-vendor/router-swap-control-plane-flood) | Cisco IOL, Juniper cRPD | A legacy Cisco OSPF core and a new Juniper router that floods it with TCP 179 connection attempts, the FAA ground stop failure recreated: before and during numbers, the source named by counters, an inbound filter and CoPP on the Cisco side | | bring your own (IOL, cRPD) | IOL 17.12.1, cRPD 23.2R1.13 | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/change-validation/router-swap-flood-rehearsal.md) | [read](https://www.netpilot.io/blog/faa-ground-stop-router-swap-lab) |
| [srv6-core-xrd-vjunos-srlinux](multi-vendor/srv6-core-xrd-vjunos-srlinux) | Cisco XRd, Juniper vJunos, Nokia SR Linux | A service-provider core: Cisco and Juniper PEs with SRv6 micro-SID locators, an L3VPN over SRv6 between two sites, Nokia SR Linux as the IPv6 transit core, and the primary core link failed with a ping running | | bring your own (XRd, vJunos), free, public (SR Linux) | XRd 26.2.1, vJunos 26.2R1.7, SR Linux 25.10.1 | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/multi-vendor/srv6-core-design-check.md) | [read](https://www.netpilot.io/blog/srv6-core-design-before-you-build) · [watch](https://www.youtube.com/watch?v=DK4G5aHJ-54) |
| [course-lab-planted-faults-cisco-arista](multi-vendor/course-lab-planted-faults-cisco-arista) | Cisco IOL, Arista cEOS | A troubleshooting course lab: OSPF inside, eBGP to a provider, IPv4 and IPv6, three planted faults easy to hard as separate fault and fix files, 14 checks and the answer key | | bring your own (IOL, cEOS) | IOL 17.12.1, cEOS 4.36.1F | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/troubleshooting/course-lab-planted-faults-cisco-arista.md) | [read](https://www.netpilot.io/blog/troubleshooting-course-labs-planted-faults) · [watch](https://www.youtube.com/watch?v=uZ4NeeqMeuk) |
| [bgp-next-hop-branch-fault](multi-vendor/bgp-next-hop-branch-fault) | Cisco IOL, Arista cEOS | A branch cutover with every BGP session up and half the office cut off: two Cisco routers at HQ, an Arista router at the branch, three hosts, the configs in their broken state and the one-line fix |  | bring your own (IOL, cEOS) | IOL 17.12.1, cEOS 4.36.1F | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/troubleshooting/reproduce-fault-from-configs.md) | [read](https://www.netpilot.io/blog/bgp-troubleshooting-reproduce-the-fault) |
| [fortigate-zones-policy-nat](fortinet/fortigate-zones-policy-nat) | Fortinet FortiGate | One FortiGate between an inside and an outside zone, a PC and a web server: source NAT out, nothing in, and a deny above the allow that blocks ping while web traffic works | | bring your own | FortiOS 7.0.9 | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/security/fortigate-zones-policy-nat.md) | [read](https://www.netpilot.io/blog/firewall-lab-palo-alto-fortinet) · [watch](https://www.youtube.com/watch?v=NTI95FHN6xo) |
| [two-switches](arista/two-switches) | Arista cEOS | Two cEOS switches and two hosts with eBGP, configured at deploy | | bring your own | cEOS 4.36.1F, containerlab 0.77.0 and 0.82.0 | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/routing/arista-ceos-ebgp-two-switches.md) | [read](https://www.netpilot.io/blog/arista-ceos-containerlab) |
| [mlag-pair](arista/mlag-pair) | Arista cEOS | An MLAG pair with VARP, a host on an LACP bond and a third switch on an MLAG port channel | | bring your own | cEOS 4.36.1F, containerlab 0.77.0 and 0.82.0 | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/data-center/arista-mlag-varp-pair.md) | [read](https://www.netpilot.io/blog/arista-mlag-lab) |
| [two-switches](sonic/two-switches) | SONiC | Two SONiC switches on one link, configured by hand | | free, public | sonic-vs 202511, containerlab 0.77.0 and 0.82.0 | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/routing/sonic-ebgp-two-switches.md) | [read](https://www.netpilot.io/blog/sonic-containerlab) |
| [bgp-leaf-spine](sonic/bgp-leaf-spine) | SONiC | Two spines, two leaves and two hosts with eBGP and ECMP, configured at deploy | | free, public | sonic-vs 202511, containerlab 0.77.0 and 0.82.0 | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/data-center/sonic-bgp-leaf-spine-ecmp.md) | [read](https://www.netpilot.io/blog/sonic-frr-bgp) |
| [evpn-l2vni](sonic/evpn-l2vni) | SONiC | One spine, two leaves and two hosts with VLAN 100 stretched over VNI 10100, configured at deploy | | free, public | sonic-vs 202511, containerlab 0.77.0 and 0.82.0 | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/data-center/sonic-evpn-vxlan-l2vni.md) | [read](https://www.netpilot.io/solutions/learn-vxlan-evpn-sonic) |
| [chr-two-routers](mikrotik/chr-two-routers) | MikroTik RouterOS | Two CHR routers with OSPF over one link | | free, public | RouterOS 7.24.5, containerlab 0.82.0 | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/routing/mikrotik-chr-ospf-two-routers.md) | [read](https://www.netpilot.io/blog/mikrotik-chr-containerlab) |
| [mtcna-practice](mikrotik/mtcna-practice) | MikroTik RouterOS | Gateway, ISP, web server and two PCs for DHCP, bridging, NAT, firewall, queues and PPPoE | MTCNA | free, public | RouterOS 7.24.5, containerlab 0.82.0 | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/routing/mikrotik-routeros-practice-lab.md) | [read](https://www.netpilot.io/blog/mtcna-practice-lab) |
| [dual-wan-pcc](mikrotik/dual-wan-pcc) | MikroTik RouterOS | Dual WAN PCC load balancing with failover on RouterOS 7 | | free, public | RouterOS 7.24.5, containerlab 0.82.0 | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/routing/mikrotik-dual-wan-pcc-failover.md) | [read](https://www.netpilot.io/blog/mikrotik-load-balancing-pcc) |
| [mikrotrick-hardening](mikrotik/mikrotrick-hardening) | MikroTik RouterOS | An exposed edge router, the audit after MikroTrick, and a firewall that keeps management on the LAN | | free, public | RouterOS 7.24.5, NetPilot mikrotik_chr kind | [prompt](https://github.com/netpilot-labs/example-prompts/blob/main/security/mikrotik-firewall-hardening-mikrotrick.md) | [read](https://www.netpilot.io/blog/mikrotik-firewall-hardening) |

Each vendor folder has its own README with how to get the image, the memory each node needs, and what to know about that image: [Cisco](cisco), [Juniper](juniper), [Arista](arista), [Fortinet](fortinet), [SONiC](sonic), [MikroTik](mikrotik).

## Run a lab

You need containerlab and Docker on a Linux host. Some images also need KVM, which the vendor README says.

```bash
git clone https://github.com/netpilot-labs/network-labs
cd network-labs/sonic/bgp-leaf-spine
sudo containerlab deploy -t bgp-leaf-spine.clab.yml
```

Remove it when you are done:

```bash
sudo containerlab destroy -t bgp-leaf-spine.clab.yml --cleanup
```

"Bring your own" images are the vendor's software under the vendor's license, and this repository never includes them. The vendor README says where to get each one and how to build it.

## Tools

- [mikrotik/chr-launcher](mikrotik/chr-launcher): runs the official `mikrotik/chr` image unmodified in containerlab with one launcher script. It became the native `mikrotik_chr` kind, which shipped in containerlab v0.82.0.

## containerlab test data

The test harnesses and results behind our containerlab contributions, so you can rerun them:

- [benchmarks/containerlab/mikrotik-chr-kind-matrix](benchmarks/containerlab/mikrotik-chr-kind-matrix): the test matrix for the `mikrotik_chr` kind (244 checks on amd64 and arm64, with and without KVM, across three RouterOS releases), plus the scripts for the follow-up PRs on interface count, neighbor discovery and the management VRF.
- [benchmarks/containerlab/mikrotik-ros-save-compare](benchmarks/containerlab/mikrotik-ros-save-compare): `containerlab save` on `mikrotik_ros` nodes, `main` against the shared SSH export.

## Contribute

Found a lab that no longer deploys on a newer image, or want a scenario added? Open an issue with the lab and what you ran. A new lab is a folder under its vendor with the topology, the configs and a README that says what it was tested on.

## License

BSD 3-Clause. The topologies, configs and scripts are by the NetPilot team. Vendor images are not included. NetPilot is not affiliated with or endorsed by Cisco, Juniper, Arista, the SONiC project, MikroTik or the containerlab project. All trademarks belong to their owners.

NetPilot is AI for network engineers: https://www.netpilot.io
