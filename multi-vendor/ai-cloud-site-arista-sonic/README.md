# GPU cloud site: Arista and SONiC leaves on SONiC spines, two customers, one hung spine

The network of a new GPU site, built before the switches arrive: two SONiC spines, Arista EOS leaves in racks 1 and 2, SONiC leaves in racks 3 and 4, eBGP between them, EVPN-VXLAN on top and a VRF per customer. BFD runs on every leaf-to-spine session, so a spine that hangs with its ports still up costs each customer about 2 seconds at most.

![SPINE1 and SPINE2 (SONiC, AS 65000) each link to LEAF1 and LEAF2 (Arista cEOS, AS 65001 and 65002) and LEAF3 and LEAF4 (SONiC, AS 65003 and 65004). GPU-A1 (customer A) sits on LEAF1, GPU-B2 (customer B) on LEAF2, GPU-A3 (customer A) on LEAF3, GPU-B4 (customer B) on LEAF4](topology.png)

| Item | Value |
|---|---|
| Spines | SPINE1 10.255.0.1, SPINE2 10.255.0.2, SONiC, AS 65000 |
| LEAF1, LEAF2 | Arista cEOS, AS 65001 and 65002, VTEPs 10.255.1.11 and 10.255.1.12 |
| LEAF3, LEAF4 | SONiC, AS 65003 and 65004, VTEPs 10.255.1.13 and 10.255.1.14 |
| Links | /31s from 10.0.1.0 on SPINE1 and from 10.0.2.0 on SPINE2, in leaf order |
| Customer A | VRF VrfCustA, VNI 50001, route target 65000:50001: GPU-A1 10.1.1.10 on LEAF1, GPU-A3 10.1.3.10 on LEAF3 |
| Customer B | VRF VrfCustB, VNI 50002, route target 65000:50002: GPU-B2 10.2.2.10 on LEAF2, GPU-B4 10.2.4.10 on LEAF4 |
| Failure detection | BFD on all 8 sessions: 300 ms by 3 on Arista, `bfd strict hold-time 1` on SONiC |

## Run it

```bash
git clone https://github.com/netpilot-labs/network-labs
cd network-labs/multi-vendor/ai-cloud-site-arista-sonic
sudo containerlab deploy -t ai-cloud-site-arista-sonic.clab.yml
```

Every switch configures itself at deploy. The sessions were up about a minute after the command on a 16 vCPU host.

```bash
sudo containerlab destroy -t ai-cloud-site-arista-sonic.clab.yml --cleanup
```

## The checks

| # | Check | Command | Expected |
|---|---|---|---|
| 1 | EVPN sessions | `docker exec clab-ai-cloud-site-SPINE1 vtysh -c 'show bgp l2vpn evpn summary'` | 4 leaves up, the same on SPINE2 |
| 2 | BFD | `docker exec clab-ai-cloud-site-SPINE1 vtysh -c 'show bfd peers brief'` | 4 peers up |
| 3 | Customer A, Arista rack to SONiC rack | `docker exec clab-ai-cloud-site-GPU-A1 ping -c 5 10.1.3.10` | 5 of 5 |
| 4 | Customer B, Arista rack to SONiC rack | `docker exec clab-ai-cloud-site-GPU-B2 ping -c 5 10.2.4.10` | 5 of 5 |
| 5 | Customer A to customer B | `docker exec clab-ai-cloud-site-GPU-A1 ping -c 5 -W 1 10.2.2.10` | 0 of 5 |

## Hang a spine

Start a ping for each customer, then freeze a spine. Its ports stay up on the leaves.

```bash
docker exec clab-ai-cloud-site-GPU-A1 ping -D -i 0.2 10.1.3.10
docker exec clab-ai-cloud-site-GPU-B2 ping -D -i 0.2 10.2.4.10
docker pause clab-ai-cloud-site-SPINE2
```

Read the gap in the sequence numbers before you wake the spine with `docker unpause`. The frozen container holds a few packets and releases them late, so ping's own summary can read 0% loss. Each customer's traffic hashes to one spine per direction: if a ping shows no gap, it was on SPINE1, so hang that one instead.

To see what BFD is worth, take it off and hang the spine again:

- LEAF1 and LEAF2: `no neighbor <spine address> bfd` under `router bgp`, for both spines
- SONiC switches, in `vtysh`: `no neighbor <address> bfd` under `router bgp`, for every neighbor

| SPINE2 hung, same paths | Without BFD | With BFD |
|---|---|---|
| Customer B offline | 173.06 s | 0.82 s |
| Customer A offline | 10.40 s | 2.07 s |

## Tested on

The table above is the recorded NetPilot run of 2026-12-22: Arista cEOS 4.36.1F, `docker-sonic-vs` from the 202511 branch (FRR 10.4.1). This folder was then deployed on its own with containerlab 0.83.0 on the same images: every check passed, and with either spine hung the longest gap was 2.08 seconds.

Changes from the run, for portability: the lab name, containerlab's default management network, and the SONiC configs as scripts that also start `bgpd` and `bfdd`, which the public image leaves off.

Saving from FRR (`write`) keeps `bfd` and drops `strict hold-time 1`, so keep the scripts as the source.

## Build it from one prompt

[The prompt](https://github.com/netpilot-labs/example-prompts/blob/main/data-center/ai-cloud-site-arista-sonic.md) describes the site in plain words, builds it in [NetPilot](https://www.netpilot.io), runs the checks and times the hang. The full run is in [We tested a GPU site's network before the switches arrived](https://www.netpilot.io/blog/ai-data-center-network-design-test) · [watch the run](https://www.youtube.com/watch?v=Wr0Y3nEdoGE).

## Requirements

- containerlab and a Linux host with Docker. No KVM needed.
- The SONiC image: the [SONiC README](../../sonic/README.md) says where to get it.
- The Arista cEOS image, which you bring yourself: the [Arista README](../../arista/README.md) says where to get it.
- network-multitool is a public image.
