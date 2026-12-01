# Troubleshooting course lab on Cisco and Arista: three planted faults, each proved

A course lab for a troubleshooting class: two Cisco IOL and two Arista cEOS routers, two Linux hosts, OSPF inside and eBGP to a provider, IPv4 and IPv6. Three faults, easy to hard, each in its own file you paste into the clean lab, and each one proved on the routers: healthy, broken the way a student sees it, fixed, healthy again.

![PC1 (Linux host) on R1 (Cisco IOL). R1 links to R2 (Arista cEOS), R2 to EDGE (Cisco IOL, AS 65010), EDGE to ISP (Arista cEOS, AS 64500) over eBGP, and ISP to INET (Linux host, "the internet"). OSPF area 0 on R1, R2 and EDGE. Faults F1 and F3 are on R2, fault F2 on EDGE.](topology.png)

## The lab

| Node | Interface | IPv4 | IPv6 |
|---|---|---|---|
| PC1 | eth1 | 10.10.10.10/24 | SLAAC in 2001:db8:10:10::/64 |
| R1 | Ethernet0/1 (LAN), 0/2 (to R2) | 10.10.10.1/24, 10.0.12.1/30 | 2001:db8:10:10::1/64, 2001:db8:0:12::1/64 |
| R2 | Ethernet1/1 (to R1), 1/2 (to EDGE) | 10.0.12.2/30, 10.0.23.1/30 | 2001:db8:0:12::2/64, 2001:db8:0:23::1/64 |
| EDGE | Ethernet0/1 (to R2), 0/2 (to ISP) | 10.0.23.2/30, 198.51.100.2/30 | 2001:db8:0:23::2/64, 2001:db8:5100::2/64 |
| ISP | Ethernet1/1 (to EDGE), 1/2 (to INET) | 198.51.100.1/30, 203.0.113.1/24 | 2001:db8:5100::1/64, 2001:db8:203::1/64 |
| INET | eth1 | 203.0.113.10/24 | SLAAC in 2001:db8:203::/64 |

OSPFv2 and OSPFv3 run in area 0 on R1, R2 and EDGE, with both transit links point-to-point. EDGE (AS 65010) peers with ISP (AS 64500) over IPv4 and IPv6. The ISP sends a default route on each session, EDGE puts it into OSPF and advertises only the LAN. Loopbacks are 10.255.0.1 to 10.255.0.3. Documentation and private address space only.

## Deploy it

```bash
git clone https://github.com/netpilot-labs/network-labs
cd network-labs/multi-vendor/course-lab-planted-faults-cisco-arista
sudo containerlab deploy -t ccnp-tshoot-ospf-ebgp-01.clab.yml
```

Cisco IOL and Arista cEOS are bring your own images: the [Cisco](../../cisco) and [Arista](../../arista) READMEs say how to get and build each one. The two cEOS configs carry containerlab's default admin login (admin, admin): set your own before you share the lab.

A healthy lab passes all 14 checks in [checks/checks.txt](checks/checks.txt): C1 to C7 for IPv4, C8 to C14 for IPv6. [checks/hostchecks.sh](checks/hostchecks.sh) runs the two host pings, C7 and C14.

## The faults

| # | Level | Device | Files | What the student sees |
|---|---|---|---|---|
| F1 | easy | R2 (Arista) | [fault](faults/F1-easy-fault.txt), [fix](faults/F1-easy-fix.txt) | R1 has no OSPF neighbor and `% Network not in table` for the default route |
| F2 | medium | EDGE (Cisco) | [fault](faults/F2-medium-fault.txt), [fix](faults/F2-medium-fix.txt) | The BGP session is still Established, with `Total number of prefixes 0` advertised |
| F3 | hard | R2 (Arista) | [fault](faults/F3-hard-fault.txt), [fix](faults/F3-hard-fix.txt) | Every OSPF neighbor is `FULL`, yet EDGE has no OSPF routes |

Every fault file changes IPv4 only. With the lab on IPv4 and IPv6, all seven IPv6 checks passed in every fault phase, so each fault adds a clue of its own: IPv4 to the internet is broken, IPv6 works.

## Run a class with it

1. Deploy the clean lab and run the checks: 14 PASS.
2. Paste one fault file into the named device's CLI. For F3, give it about 60 seconds before the students start.
3. Give the students the symptom: PC1 cannot reach 203.0.113.10.
4. Reset with the matching fix file, or redeploy. Faults are never saved to the startup configs.

[ANSWER-KEY.md](ANSWER-KEY.md) holds each fault's symptom, the commands that find it, the reference fix and the proof record: seven phases, all 14 checks in each, as the agent wrote it on the recorded run.

## How it was built

On a recorded run, one prompt built this lab on IPv4, planted the three faults, proved each one and saved the package in about 18 minutes. A second prompt added IPv6 and OSPFv3 and proved all three faults again in about 13 minutes. Across both proof passes the eBGP session never reset.

## Build it from one prompt

[The prompt](https://github.com/netpilot-labs/example-prompts/blob/main/troubleshooting/course-lab-planted-faults-cisco-arista.md) builds this lab in [NetPilot](https://www.netpilot.io/for-training-providers) on real Cisco and Arista images, plants the three faults, proves each one and saves the topology, configs, fault files, checks and answer key. A second prompt adds IPv6 and proves every fault again.

## Tutorial

[Troubleshooting Course Labs: 3 Planted Faults, Each Proved](https://www.netpilot.io/blog/troubleshooting-course-labs-planted-faults) · [watch](https://www.youtube.com/watch?v=uZ4NeeqMeuk)
