# Instructor answer key: ccnp-tshoot-ospf-ebgp-01, dual-stack (v2)

**Instructor only.** Dual-stack build, proven 2026-11-30 on ContainerLab with Cisco IOL 17.12.1 and Arista cEOS-lab 4.36.1F. It replaces the IPv4-only v1 key the first prompt wrote. The second prompt added IPv6 and proved every fault again. Written by the agent on the recorded run.

## 1. Topology and addressing

Same chain as v1, with IPv6, OSPFv3 and an IPv6 eBGP session added.

```
PC1   v4 10.10.10.10/24              v6 SLAAC in 2001:db8:10:10::/64
 | Et0/1 10.10.10.1 / 2001:db8:10:10::1   (OSPFv2+v3 passive, sends RA)
R1   Cisco IOL   lo0 10.255.0.1 / 2001:db8:ffff::1
 | Et0/2 10.0.12.1/30 / 2001:db8:0:12::1/64   p2p (v2 and v3)
 | Et1/1 10.0.12.2/30 / 2001:db8:0:12::2/64
R2   Arista cEOS lo0 10.255.0.2 / 2001:db8:ffff::2
 | Et1/2 10.0.23.1/30 / 2001:db8:0:23::1/64   p2p (v2 and v3)
 | Et0/1 10.0.23.2/30 / 2001:db8:0:23::2/64
EDGE Cisco IOL   lo0 10.255.0.3 / 2001:db8:ffff::3   AS 65010
 | Et0/2 198.51.100.2/30 / 2001:db8:5100::2/64   two eBGP sessions (v4 + v6)
 | Et1/1 198.51.100.1/30 / 2001:db8:5100::1/64
ISP  Arista cEOS lo0 192.0.2.1 / 2001:db8:192::1   AS 64500, default-originate in both AFs
 | Et1/2 203.0.113.1/24 / 2001:db8:203::1/64   (sends RA)
INET  v4 203.0.113.10/24             v6 SLAAC in 2001:db8:203::/64
```

**OSPF**
- OSPFv2 and OSPFv3 both run as process 1, area 0, on R1, R2 and EDGE.
- Router IDs equal the IPv4 loopbacks.
- Both transit links are point-to-point in both protocols.

**Default routes**
- The ISP sends EDGE a default route over each eBGP session: `default-originate` for IPv4 and under `address-family ipv6`.
- EDGE puts both defaults into OSPF as E2 (`default-information originate` under `router ospf 1` and `ipv6 router ospf 1`).

**What EDGE advertises**
- IPv4: only 10.10.10.0/24 (prefix-list TO-ISP).
- IPv6: only 2001:db8:10:10::/64 (TO-ISP-V6).
- The IPv6 neighbor is deactivated in the IPv4 address family on both ends, so each session carries one address family.

**Hosts**
- Each host takes its IPv6 address by SLAAC (EUI-64) and its IPv6 default route from the router's RA.
- The design tool accepts only IPv4, so host IPv6 is set by RA rather than written into startup.
- The host exec only enables IPv6 and RA on eth1.
- In this deployment PC1 = `2001:db8:10:10:a8c1:abff:fe0b:b93f` and INET = `2001:db8:203:0:a8c1:abff:fe5f:f023`. Whether these stay the same across redeploys was not tested, so read them live.

## 2. Package (this folder)

| Path | What it is |
|---|---|
| `ccnp-tshoot-ospf-ebgp-01.clab.yml` | containerlab topology as deployed (dual-stack host exec) |
| `configs/R1.txt.partial`, `R2`, `EDGE`, `ISP` | Clean dual-stack startup configs. The two cEOS configs carry containerlab's default admin login: set your own |
| `faults/F1-easy-*.txt`, `F2-medium-*.txt`, `F3-hard-*.txt` | The three fault files and reference fixes. **Commands unchanged from v1**, and each header notes the dual-stack effect |
| `checks/checks.txt` | Checks C1 to C14 with pass conditions |
| `checks/hostchecks.sh` | Runs C7 and C14 from the containerlab host |

**How to use it**
- Start from the clean lab and paste one fault file into the named device's CLI.
- To reset, paste the matching fix file or redeploy. Faults are never saved to startup.
- Stacking faults was not tested.

## 3. Checks (C1 to C7 keep their v1 numbers)

| # | AF | Device | Command | PASS when |
|---|---|---|---|---|
| C1 | v4 | R1 | `show ip ospf neighbor` | 10.255.0.2 FULL on Et0/2 |
| C2 | v4 | R2 | `show ip ospf neighbor` | 10.255.0.1 and 10.255.0.3 FULL |
| C3 | v4 | R1 | `show ip route 0.0.0.0` | OSPF candidate default via Et0/2 |
| C4 | v4 | EDGE | `show ip bgp summary` | 198.51.100.1 shows prefix count 3 |
| C5 | v4 | EDGE | `show ip bgp neighbors 198.51.100.1 advertised-routes` | 10.10.10.0/24, Total 1 |
| C6 | v4 | ISP | `show ip bgp 10.10.10.0/24` | path 65010, valid, external, best |
| C7 | v4 | PC1 / INET | `ping -c 5` each other | 5/5 both directions |
| C8 | v6 | R1 | `show ipv6 ospf neighbor` | 10.255.0.2 FULL on Et0/2 |
| C9 | v6 | R2 | `show ipv6 ospf neighbor` | 10.255.0.1 and 10.255.0.3 "state is Full" |
| C10 | v6 | R1 | `show ipv6 route ::/0` | Known via "ospf 1" |
| C11 | v6 | EDGE | `show bgp ipv6 unicast summary` | 2001:DB8:5100::1 shows prefix count 3 |
| C12 | v6 | EDGE | `show bgp ipv6 unicast neighbors 2001:db8:5100::1 advertised-routes` | 2001:DB8:10:10::/64, Total 1 |
| C13 | v6 | ISP | `show bgp ipv6 unicast 2001:db8:10:10::/64` | path 65010, valid, external, best |
| C14 | v6 | PC1 / INET | `ping -6 -c 5` each other's SLAAC address | 5/5 both directions |

## 4. The faults in a dual-stack lab: IPv4 breaks, IPv6 keeps working

None of the three fault files was changed. Each one touches only IPv4 configuration, and the proof below shows IPv6 kept working in every fault phase. That is now part of each fault's symptom: "IPv4 to the internet is broken, IPv6 works." Students should split the problem by address family before looking at the routers.

### Fault 1 (easy): OSPFv2 area mismatch (Arista R2)

**Fault:** R2 `network 10.0.12.0/30 area 0.0.0.1`.

**What students see**
- **IPv4:** R1 has no OSPFv2 neighbor and `% Network not in table` for 0.0.0.0. R2 sees only EDGE. EDGE advertises IPv4 `Total number of prefixes 0`, and the ISP has no 10.10.10.0/24. PC1 ↔ INET 0/5 both ways.
- **IPv6:** R1 ↔ R2 OSPFv3 is FULL, R1 still has the OSPFv3 default, and PC1 ↔ INET is 5/5 both ways. OSPFv3 area membership is set per interface (`ipv6 ospf 1 area 0.0.0.0`), separately from the OSPFv2 `network` statement.

**How to find it**
- R1 `show ip ospf traffic Ethernet0/2` shows the `Area Mismatch` counter. It keeps growing from boot.
- R2 `show ip ospf interface Ethernet1/1` shows `Area 0.0.0.1`.
- IOL logged no ERRRCV line for the mismatch in v1.

**Fix (R2):** `no network 10.0.12.0/30 area 0.0.0.1`, then `network 10.0.12.0/30 area 0.0.0.0`.

### Fault 2 (medium): classful IPv4 BGP `network` statement (Cisco EDGE)

**Fault:** in EDGE `address-family ipv4`, `network 10.10.10.0` without its mask.

**What students see**
- **IPv4:** both IGPs are healthy and both eBGP sessions are up with no reset. EDGE shows `Paths: (0 available, no best path) / Not advertised to any peer` for 10.10.10.0/24 and advertises IPv4 `Total 0`. The ISP has no entry, and PC1 ↔ INET is 0/5 over IPv4.
- **IPv6:** 2001:DB8:10:10::/64 is still advertised (Total 1), and the ping is 5/5.

**How to find it**
- `show ip route 10.10.10.0 255.255.255.0` shows the route is in the RIB via OSPF, but BGP has 0 paths.
- Then check the `network` statement. Without `mask`, IOS uses the classful mask, and there is no exact 10.0.0.0/8 in the RIB.

**Fix (EDGE):** `no network 10.10.10.0`, then `network 10.10.10.0 mask 255.255.255.0`.

### Fault 3 (hard): OSPFv2 network-type mismatch (Arista R2 ↔ Cisco EDGE)

**Fault:** R2 Et1/2 `no ip ospf network point-to-point`.

**What students see**
- **IPv4:** every OSPFv2 adjacency is FULL, but EDGE has zero OSPFv2 routes. R1 has no IPv4 default, the ISP lost 10.10.10.0/24, and PC1 ↔ INET is 0/5 over IPv4.
- **IPv6:** everything is healthy. EDGE has four OSPFv3 routes, and the ping is 5/5.

**How to find it**
- On the same R2 interface, `show ip ospf interface Ethernet1/2` reads `Network Type Broadcast` while `show ipv6 ospf interface Ethernet1/2` reads `Network Type Point-To-Point`. The network type is set separately for OSPFv2 and OSPFv3, and the fault changed only OSPFv2.
- EDGE reads `POINT_TO_POINT`.
- v1's LSDB evidence still applies: EDGE `show ip ospf database router 10.255.0.2` shows R2 describing the link as `a Transit Network`. So SPF finds no two-way link, and no routes are installed even though the adjacency is FULL.
- Wait about 60 s after applying the fault before handing it to students.

**Fix (R2):** `interface Ethernet1/2`, then `ip ospf network point-to-point`.

**Optional extension (not built, not proven):** each fault has a natural IPv6 version: an OSPFv3 area on the interface, a wrong IPv6 `network` prefix length, or `no ipv6 ospf network point-to-point`. Applying a v4 fault and its v6 version together would break both address families. Each needs its own proof before use.

## 5. Proof record (agent-executed, 2026-11-30, UTC)

**Setup**
- Dual-stack configs deployed 14:46:41 with a `deploy --reconfigure`, which replaced the v1 lab.
- The fault and fix files were pasted exactly as written, and all 14 checks were run in every phase.
- Pings are discrete 5-probe samples: point-in-time results, not proof of continuous service.

**How the checks were read**
- For C6 in the fault phases, the unfiltered `show ip bgp 10.10.10.0/24` was read. It showed only the header: no entry.
- For C2 and C9, R2's OSPFv3 output was filtered to its `Neighbor … state is Full` lines.

| Phase | R1 clock | C1 | C2 | C3 | C4 | C5 | C6 | C7 v4 ping | C8 | C9 | C10 | C11 | C12 | C13 | C14 v6 ping | Verdict |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| P0 clean | 14:48:31 | P | P | P | P (3) | P | P | P 5/5, 5/5 | P | P | P | P (3) | P | P | P 5/5, 5/5 | **14 PASS, 0 FAIL** |
| P1 F1 applied | 14:49:35 | F (no nbr) | F (EDGE only) | F (not in table) | P (3) | F (Total 0) | F (no entry) | F 0/5, 0/5 | P | P | P | P (3) | P | P | P 5/5, 5/5 | **8 PASS, 6 FAIL** (C1, C2, C3, C5, C6, C7) |
| P2 F1 fixed | 14:50:44 | P | P | P | P | P | P | P 5/5, 5/5 | P | P | P | P | P | P | P 5/5, 5/5 | **14 PASS, 0 FAIL** |
| P3 F2 applied | 14:51:38 | P | P | P | P (3) | F (Total 0) | F (no entry) | F 0/5, 0/5 | P | P | P | P (3) | P | P | P 5/5, 5/5 | **11 PASS, 3 FAIL** (C5, C6, C7) |
| P4 F2 fixed | 14:52:33 | P | P | P | P | P | P | P 5/5, 5/5 | P | P | P | P | P | P | P 5/5, 5/5 | **14 PASS, 0 FAIL** |
| P5 F3 applied | 14:54:02 | P (FULL) | P (both FULL) | F (not in table) | P (3) | F (Total 0) | F (no entry) | F 0/5, 0/5 | P | P | P | P (3) | P | P | P 5/5, 5/5 | **10 PASS, 4 FAIL** (C3, C5, C6, C7) |
| P6 F3 fixed | 14:55:03 | P | P | P | P | P | P | P 5/5, 5/5 | P | P | P | P | P | P | P 5/5, 5/5 | **14 PASS, 0 FAIL** |

P = PASS, F = FAIL.

**Other evidence**
- **eBGP continuity:** EDGE's uptime read 00:01:44 at P0 (14:48:31) and 00:08:16 at P6 (14:55:03) for both the IPv4 session (198.51.100.1) and the IPv6 session (2001:DB8:5100::1). That is +392 s over a 392 s window, with readings in every phase. This supports that no fault or fix reset either session.
- **End state:** after P6, the R2 `router ospf` / `ipv6 router ospf` sections, the R2 Et1/1 and Et1/2 interfaces and the EDGE `router bgp` section read back the same as the clean configs. Other sections were not diffed.
- **Where the IPv6 next hop shows:** EDGE's IPv6 advertised-routes view shows a link-local next hop (FE80::…). The ISP records the path with next hop 2001:db8:5100::2. Both are normal.

**Not run (unverified)**
- Stacked faults.
- IPv6 versions of the faults.
- Whether SLAAC host addresses stay the same across redeploys.
- Redeploying with a fault active. Not needed, since faults are not in startup.
