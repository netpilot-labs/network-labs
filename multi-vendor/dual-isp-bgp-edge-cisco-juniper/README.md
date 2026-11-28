# Dual-ISP BGP edge: a Cisco and a Juniper edge, failover timed with and without BFD

An enterprise internet edge on four network operating systems: a Cisco IOL edge router with eBGP to ISP A, a Juniper vJunos edge router with eBGP to ISP B, iBGP between the two edges and an Arista cEOS core, all in AS 65010. ISP A, ISP B and a router standing in for the internet run FRR, with a server behind it. ISP A is the primary path both ways: local preference 200 on routes from ISP A, our prefix prepended three times toward ISP B. BFD (300 ms × 3) runs on both ISP sessions, and `drill.sh` fails ISP A the way circuits usually fail: the link stays up and nothing passes.

![PC1 links to CORE (Arista cEOS, AS 65010). CORE links to EDGE-CSCO (Cisco IOL) and EDGE-JNPR (Juniper vJunos), which run iBGP to each other. EDGE-CSCO links to ISPA (FRR, AS 64500) over the ISP A circuit, EDGE-JNPR to ISPB (FRR, AS 64510) over the ISP B circuit. ISPA and ISPB both link to INET (FRR, AS 64999), and SRV sits behind INET](topology.png)

| Item | Value |
|---|---|
| ISP A circuit | EDGE-CSCO Ethernet0/1 100.64.1.2, ISPA eth1 100.64.1.1, 100.64.1.0/30 |
| ISP B circuit | EDGE-JNPR ge-0/0/0 100.64.2.2, ISPB eth1 100.64.2.1, 100.64.2.0/30 |
| ISPs to the internet | ISPA 100.64.11.2 to INET 100.64.11.1, ISPB 100.64.12.2 to INET 100.64.12.1 |
| Inside | EDGE-CSCO to CORE 10.0.1.0/30, EDGE-JNPR to CORE 10.0.2.0/30, EDGE-CSCO to EDGE-JNPR 10.0.12.0/30, OSPF area 0 |
| Loopbacks | EDGE-CSCO 10.255.0.1, EDGE-JNPR 10.255.0.2, CORE 10.255.0.3 (iBGP full mesh, next-hop-self on the edges) |
| Our prefix | 192.0.2.0/24, PC1 192.0.2.10 behind CORE |
| The server | SRV 198.51.100.10 behind INET, which announces 198.51.100.0/24 to both ISPs |
| Policy | local preference 200 on routes from ISP A (EDGE-CSCO), 100 from ISP B (EDGE-JNPR), and 192.0.2.0/24 prepended 65010 × 3 toward ISP B |
| Timers | BGP keepalive 60 s, hold 180 s, BFD 300 ms × 3 on both ISP sessions, `no bfd echo` on the Cisco ISP A port |

## Run it

```bash
sudo containerlab deploy -t dual-isp-bgp-edge.clab.yml
```

Every router loads its startup config at deploy, and the two hosts get their addresses and routes from the `exec` lines. vJunos is a VM inside its container and takes several minutes before it forwards: the ISP B session comes up once it has booted.

## Check it

```bash
# both ISP sessions, BFD and the path to the server
docker exec clab-dual-isp-bgp-edge-ISPA vtysh -c 'show bgp summary' -c 'show bfd peers brief'
docker exec clab-dual-isp-bgp-edge-ISPB vtysh -c 'show bgp summary' -c 'show bfd peers brief'
docker exec clab-dual-isp-bgp-edge-CORE Cli -c 'show ip route 198.51.100.0/24'
docker exec clab-dual-isp-bgp-edge-PC1 traceroute -n 198.51.100.10
```

On EDGE-CSCO (over SSH): `show ip bgp summary`, `show bfd neighbors`, `show ip route 198.51.100.0`. On EDGE-JNPR: `show bgp summary`, `show bfd session`, `show route 198.51.100.0/24`. The traceroute's third hop is 100.64.1.1, ISP A.

## The failure test

```bash
./drill.sh run1
```

It starts a ping from PC1 to SRV five times a second, sets 100% loss on both ends of the ISP A circuit with `containerlab tools netem` (the links stay up), waits for the replies to come back over ISP B and prints the longest gap. Restore ISP A afterwards:

```bash
sudo containerlab tools netem set -n clab-dual-isp-bgp-edge-EDGE-CSCO -i eth1 --loss 0
sudo containerlab tools netem set -n clab-dual-isp-bgp-edge-ISPA -i eth1 --loss 0
```

To see the outage without BFD, remove `fall-over bfd` on EDGE-CSCO, `bfd-liveness-detection` from group ISP-B on EDGE-JNPR and the `bfd` neighbor lines on ISPA and ISPB, then run the drill again. The routers keep the sessions up until the hold timer expires, because no interface ever goes down.

Two details that stop this lab when it is built by hand. Cisco IOL turns BFD echo mode on by default, and against an FRR peer that slowed the control packets: ISP A would have taken 3 s to notice the failure instead of 0.9 s, so the ISP A port carries `no bfd echo`. Juniper cRPD cannot run BGP without a licence, so the Juniper edge is vJunos.

Set your own password where the Arista config reads `<set-a-password>` before you deploy: a cEOS startup config replaces containerlab's default one, login included. The Cisco and Juniper nodes keep containerlab's default login for their kind. You bring the Cisco IOL, Juniper vJunos and Arista cEOS images yourself: the [Cisco](../../cisco/README.md), [Juniper](../../juniper/README.md) and [Arista](../../arista/README.md) READMEs say where to get them. FRR (`ghcr.io/netpilot-labs/frr`) and the network-multitool hosts are public images.

## Tested on

The recorded NetPilot run on 2026-11-28: Cisco IOL 17.12.1, Juniper vJunos router 26.2R1.7, Arista cEOS 4.36.1F, FRR 10.7.1 and network-multitool (the `latest` tag that day).

- Both eBGP sessions and the iBGP mesh Established, and PC1's traceroute to SRV left through ISP A
- The silent ISP A failure with default timers: PC1 lost the server for 174.08 s (836 of 989 probes at 5 a second). Outbound recovered when EDGE-CSCO's 180 s hold timer expired, inbound about 1.8 s later on ISPA's. Failback lost 0 of 141 probes
- BFD 300 ms × 3 on both ISP sessions, added live without resetting a BGP session, Cisco BFD echo turned off on the ISP A port
- The same failure with BFD: 1.24 s (5 of 695 probes). ISPA dropped the session 0.78 s after the cut, EDGE-CSCO 0.91 s after, the first reply over ISP B came 0.5 s later. Failback lost 0 of 177

Changes from the run, for portability: the lab is renamed from `inet-edge-dualisp-01` to `dual-isp-bgp-edge`, the fixed management subnet and addresses are dropped (containerlab picks its default), the startup-config paths point at `configs/` (file names kept as the run deployed them), the lab password in the Arista config is replaced by a placeholder, and `drill.sh` writes to `./runs/` and prints the longest gap. The run deployed the original files: these portability edits were not redeployed as a package.

## Build it from one prompt

[The prompt](https://github.com/netpilot-labs/example-prompts/blob/main/multi-vendor/dual-isp-bgp-edge-failover-test.md) states this design in plain words, builds it in [NetPilot](https://www.netpilot.io), checks both ISP sessions on each router and times the failover before and after BFD.

## Tutorial

[Test BGP failover with two ISPs before you build it](https://www.netpilot.io/blog/dual-isp-bgp-failover-design-test) · [watch](https://www.youtube.com/watch?v=8GpKEN1sfLU)
