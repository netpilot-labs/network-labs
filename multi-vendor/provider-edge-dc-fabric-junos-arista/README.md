# Provider edge and DC fabric: a Junos edge, a Junos and Arista EVPN fabric, one customer change rehearsed

A hosting provider's network on real Junos and Arista EOS: a vJunos-router edge (AS 65020) with eBGP to an Arista transit (AS 64500) and an internet test server behind it, and an EVPN-VXLAN fabric behind the edge with a vJunos-switch spine as route reflector, an Arista border leaf and a vJunos-switch leaf (AS 65100). The lab comes in two states around one change, CHG-3107: turn up customer ACME-HOSTING on a subnet stretched across both leaves, announce its /24 to the transit, and tighten the edge's export policy so only the aggregate and customer /24s go out.

![EDGE1 (Juniper vJunos-router, AS 65020) links to TRANSIT (Arista cEOS, AS 64500) over eBGP and to LEAF1-EOS (Arista cEOS border leaf) over eBGP in vrf PUBLIC. INET-SRV (192.0.2.10) sits behind TRANSIT. SPINE1 (Juniper vJunos-switch, route reflector, AS 65100) links to LEAF1-EOS and LEAF2-JNPR (Juniper vJunos-switch) with OSPF and iBGP EVPN. TENANT-A1 (198.18.10.11) and ACME1 (203.0.113.11) sit on LEAF1-EOS, TENANT-A2 (198.18.10.12) and ACME2 (203.0.113.12) on LEAF2-JNPR](topology.png)

| Item | Value |
|---|---|
| Edge to transit | EDGE1 ge-0/0/0 198.51.100.1, TRANSIT Ethernet1/1 198.51.100.0, 198.51.100.0/31, eBGP 65020 to 64500, the transit sends a default route |
| Edge to fabric | EDGE1 ge-0/0/1 198.18.254.0, LEAF1-EOS Ethernet1/4 198.18.254.1 in vrf PUBLIC, 198.18.254.0/31, eBGP 65020 to 65100 |
| Our aggregate | 198.18.0.0/16, an aggregate route on EDGE1 (lo0 198.18.255.1) |
| Underlay | OSPF area 0: SPINE1 10.0.1.0 to LEAF1-EOS 10.0.1.1, SPINE1 10.0.2.0 to LEAF2-JNPR 10.0.2.1, all /31 |
| Overlay | iBGP EVPN in AS 65100, SPINE1 (lo0 10.255.1.1) reflects to LEAF1-EOS (10.255.1.11) and LEAF2-JNPR (10.255.1.12), VXLAN from the loopbacks |
| Existing tenant | TENANT-A, VLAN 10, VNI 10010, 198.18.10.0/24, gateway 198.18.10.1 on LEAF1-EOS: TENANT-A1 .11, TENANT-A2 .12 |
| New customer | ACME-HOSTING, VLAN 20, VNI 10020, 203.0.113.0/24, gateway 203.0.113.1 on LEAF1-EOS: ACME1 .11, ACME2 .12 |
| Internet test server | INET-SRV 192.0.2.10 behind TRANSIT (192.0.2.1) |

## The two states

- `provider-edge-dc-fabric-before.clab.yml` deploys the network before the change. EDGE1 exports with EXPORT-TRANSIT-LEGACY (the aggregate, every connected route and every fabric route), so the transit receives 5 prefixes, 4 of them leaks. The ACME ports are shut and the ACME hosts reach nothing.
- [CHG-3107.md](CHG-3107.md) is the change: the Junos leaf, the Arista leaf, then the Junos edge under `commit confirmed 10`.
- `provider-edge-dc-fabric-after.clab.yml` deploys the network with the change applied, for a look at the end state.

## Run it

```bash
git clone https://github.com/netpilot-labs/network-labs
cd network-labs/multi-vendor/provider-edge-dc-fabric-junos-arista
sudo containerlab deploy -t provider-edge-dc-fabric-before.clab.yml
```

Set your own password where the two Arista configs read `<set-a-password>` before you deploy: a cEOS startup config replaces containerlab's default one, login included. The Junos nodes keep containerlab's default login for their kind (`admin`, `admin@123`).

Every router loads its startup config at deploy, and the five hosts get their addresses and routes from the `exec` lines. The vJunos nodes take about 20 to 45 minutes after deploy before they forward (measured on a 16 vCPU, 64 GB host): poll `show chassis fpc 0` on each one until it reads `Online`, and run the checks after that.

```bash
sudo containerlab destroy -t provider-edge-dc-fabric-before.clab.yml --cleanup
```

## The checks, before and after

| # | Check | Where | Before the change | After the change |
|---|---|---|---|---|
| 1 | Transit BGP session | EDGE1 `show bgp summary` | Established, 0 flaps | Established, 0 flaps |
| 2 | Routes the transit receives from us | TRANSIT `show ip bgp`, EDGE1 `show route advertising-protocol bgp 198.51.100.0` | 5: 198.18.0.0/16, 198.18.10.0/24, 198.18.254.0/31, 198.18.255.1/32, 198.51.100.0/31 | 2: 198.18.0.0/16 and 203.0.113.0/24 |
| 3 | Fabric EVPN sessions | SPINE1 `show bgp summary`, LEAF1-EOS `show bgp evpn summary` | 2 of 2 up on SPINE1 | 2 of 2 up, VNI 10010 and 10020 in both leaves' flood lists |
| 4 | ACME1 (Arista leaf) and ACME2 (Junos leaf) | `docker exec clab-provider-edge-dc-fabric-before-ACME2 ping -c 5 203.0.113.11` | 0 of 5 (not turned up yet) | 5 of 5 both ways |
| 5 | Each host to INET-SRV | `ping -c 5 192.0.2.10` from each host | TENANT-A1 and TENANT-A2 5 of 5, the ACME hosts 0 of 5 | every host 5 of 5 |

On LEAF2-JNPR, `show evpn database` lists the MACs of VNI 10010 and 10020, local and from 10.255.1.11, the Arista leaf. On LEAF1-EOS, `show vxlan flood vtep` lists 10.255.1.12 for both VLANs.

## Tested on

The recorded NetPilot run on 2026-12-10: Juniper vJunos-router 26.2R1.7, vJunos-switch 26.2R1.7, Arista cEOS 4.36.1F and network-multitool (the `latest` tag that day). One prompt built the lab, ran the checks, applied the change and ran the checks again.

- The build caught a Junos and Arista EVPN mismatch on its own before the first check: the Arista leaf held the Junos leaf's EVPN routes as valid and active, yet its flood list stayed empty and TENANT-A2 could not reach its gateway. The Junos switch sends its EVPN routes with the VNI as the Ethernet tag, and the Arista leaf's per-VLAN instance expected tag 0. The fix moved TENANT-A into a VLAN-aware bundle on the Arista leaf, and the change's own Arista lines were written the same way. The `before` configs carry that fix.
- Before the change: checks 1 and 3 passed, the transit received 5 prefixes from the edge, 4 of them leaks, and ACME's /24 was absent.
- During the change, TENANT-A1 and TENANT-A2 each pinged INET-SRV 5 times a second: 0 of 1,217 lost, and 0 BGP flaps on the transit session across all three steps.
- After the change: 5 of 5 checks passed, and the transit received exactly 2 prefixes (5 to 2).
- The verdict: go for the window, with 2 conditions. The transit's prefix filter, IRR route object and ROA must cover ACME's /24, and the aggregate already went out with an AS_SET (`65020 {65100}`) before the change: `set routing-options aggregate route 198.18.0.0/16 brief` drops it.

Changes from the run, for portability: the lab name is `provider-edge-dc-fabric-before` and `-after` (the run's was `hosting-edge-chg3107-01`), the fixed management subnet and addresses are dropped (containerlab picks its default), the startup configs are the lines the run saved for each device without the management and login lines, the Arista passwords are placeholders, and the `after` configs are the `before` configs with CHG-3107 applied. The run deployed its own files: these portability edits were not redeployed as a package.

## Build it from one prompt

[The prompt](https://github.com/netpilot-labs/example-prompts/blob/main/multi-vendor/juniper-provider-change-rehearsal.md) describes this network and the change in plain words, builds the lab in [NetPilot](https://www.netpilot.io), runs the checks before and after the change and says whether it is safe for the window.

## Requirements

- containerlab, a Linux host with Docker and KVM (nested virtualization on if the host is a VM)
- 4 vCPU and 5 GiB of memory per vJunos node: 12 vCPU and 15 GiB for the three, plus room for the two cEOS nodes and the hosts
- Juniper vJunos-router, vJunos-switch and Arista cEOS images, which you bring yourself: the [Juniper](../../juniper/README.md) and [Arista](../../arista/README.md) READMEs say where to get them. network-multitool is a public image.
