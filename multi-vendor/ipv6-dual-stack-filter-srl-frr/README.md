# IPv4 works, IPv6 does not: a dual-stack lab on Nokia SR Linux and FRR with one silent fault

A small dual-stack network: a Nokia SR Linux router and an FRR router, a host behind each, OSPFv2 for IPv4 and OSPFv3 for IPv6. Both OSPF neighbors are Full, the IPv6 route is in the table, and IPv4 pings end to end. IPv6 pings fail. The configs here are that broken state, so the fault shows the moment the lab boots. The network and its addresses are made up, and the fault was written into the configs on purpose.

![HOST-A (Linux host) on R1 e1-2, R1 (Nokia SR Linux) e1-1 to R2 (FRR) eth1 on 10.0.12.0/30 and 2001:db8:12::/64, R2 eth2 to HOST-B (Linux host). R1 has inbound filters R2-IN-V4 and R2-IN-V6 on e1-1. OSPFv2 and OSPFv3 in area 0](topology.png)

| Node | Interface | IPv4 | IPv6 | Role |
|---|---|---|---|---|
| R1 | ethernet-1/1 (e1-1) | 10.0.12.1/30 | 2001:db8:12::1/64 | Nokia SR Linux, link to R2, inbound filters R2-IN-V4 and R2-IN-V6 |
| R1 | ethernet-1/2 (e1-2) | 10.1.1.1/24 | 2001:db8:1::1/64 | HOST-A's gateway |
| R1 | system0 | 10.255.0.1/32 | 2001:db8:ff::1/128 | loopback |
| R2 | eth1 | 10.0.12.2/30 | 2001:db8:12::2/64 | FRR, link to R1 |
| R2 | eth2 | 10.2.2.1/24 | 2001:db8:2::1/64 | HOST-B's gateway |
| R2 | lo | 10.255.0.2/32 | 2001:db8:ff::2/128 | loopback |
| HOST-A | eth1 | 10.1.1.10/24 | 2001:db8:1::10/64 | Linux host |
| HOST-B | eth1 | 10.2.2.10/24 | 2001:db8:2::10/64 | Linux host |

OSPFv2 and OSPFv3 run in area 0 on both routers: the R1 to R2 link as point-to-point, the LANs and loopbacks passive. On R1, the link to R2 has an inbound IPv4 filter that accepts ICMP, OSPF, SSH and BGP and drops the rest, and an inbound IPv6 filter written the same way: ICMPv6 echo request and echo reply, OSPF, SSH and BGP, then drop the rest.

## Images

All free and public, pulled on deploy: Nokia SR Linux (`ghcr.io/nokia/srlinux:25.10.1`), FRR (`ghcr.io/netpilot-labs/frr:containerlab-10.7.1-np3`, FRR's official containerlab image for 10.7.1 with tcpdump, iperf3, iptables and nftables added) and network-multitool for the hosts. No image to build or bring.

## Run it

```bash
git clone https://github.com/netpilot-labs/network-labs
cd network-labs/multi-vendor/ipv6-dual-stack-filter-srl-frr
sudo containerlab deploy -t ipv6-dual-stack-filter.clab.yml
```

Remove it when you are done:

```bash
sudo containerlab destroy -t ipv6-dual-stack-filter.clab.yml --cleanup
```

R2 runs on containerlab's `frr` kind, which needs containerlab 0.83 or later: the kind writes FRR's `daemons` file itself and boots `configs/R2.conf` as its `frr.conf`. R1 loads `configs/R1.txt.partial` on top of SR Linux's default config, so it keeps containerlab's management and login (`admin`). Give OSPF about 30 seconds after the deploy returns: SR Linux is the last to come up.

## Run it in NetPilot

No Linux host? [The prompt](https://github.com/netpilot-labs/example-prompts/blob/main/troubleshooting/ipv6-fails-ipv4-works-acl-neighbor-discovery.md) builds the same lab in [NetPilot](https://www.netpilot.io) on these free images, deploys it and shows you the symptom without fixing anything.

## The challenge

IPv4 works from HOST-A to HOST-B. IPv6 does not. Both OSPF neighbors are Full and R1 has the IPv6 route. Find why IPv6 fails before you read on.

## Checks to run

```bash
docker exec clab-ipv6-dual-stack-filter-HOST-A ping -c 3 10.2.2.10              # IPv4: replies
docker exec clab-ipv6-dual-stack-filter-HOST-A ping -c 3 -W 1 2001:db8:2::10    # IPv6: no replies
docker exec clab-ipv6-dual-stack-filter-HOST-A traceroute -6 -n -q 1 -w 1 -m 4 2001:db8:2::10
docker exec clab-ipv6-dual-stack-filter-R2 vtysh -c 'show ip ospf neighbor' -c 'show ipv6 ospf6 neighbor'
```

On R1 (`docker exec -it clab-ipv6-dual-stack-filter-R1 sr_cli`):

```
show network-instance default protocols ospf neighbor
show network-instance default route-table ipv6-unicast prefix 2001:db8:2::/64
show arpnd arp-entries interface ethernet-1/1
show arpnd neighbors interface ethernet-1/1
ping6 2001:db8:12::2 network-instance default -c 3
info from state /acl acl-filter R2-IN-V6 type ipv6 entry 1000 statistics matched-packets
```

<details>
<summary>The answer (open it once you have a theory)</summary>

R2-IN-V6 was written like its IPv4 twin: it accepts ICMPv6 echo request and echo reply, OSPF (next header 89), SSH and BGP, then drops the rest. IPv4 works because ARP is not IP: it never meets an IPv4 filter, so R1 learns R2's MAC address and forwards. IPv6 has no ARP. Its neighbor discovery is ICMPv6, neighbor solicitation (type 135) and neighbor advertisement (type 136), and the filter drops both on the way in. R1 never learns R2's link-layer address, so it cannot forward to it.

The signs on the run:

- `show arpnd arp-entries interface ethernet-1/1` lists 10.0.12.2, while `show arpnd neighbors interface ethernet-1/1` shows 0 entries
- OSPFv3 is still Full and R1 has 2001:db8:2::/64 from OSPFv3 via R2's link-local address: OSPF is allowed by the filter and runs over multicast, which needs no neighbor entry
- `ping6 2001:db8:12::2 network-instance default -c 3` from R1 answers `Destination unreachable: Address unreachable`
- the drop-rest entry 1000 counter climbs while that ping runs

The fix is on R1 only, in [fix.cli](fix.cli), in two parts. Part 1 accepts types 135, 136 and packet-too-big: after it R1's neighbor table holds R2 and HOST-A pings HOST-B over IPv6. `traceroute -6` still stopped after the first hop, because the replies a traceroute needs are ICMPv6 errors. Part 2 accepts destination-unreachable, time-exceeded and parameter-problem, and the traceroute shows 2001:db8:1::1, 2001:db8:12::2, 2001:db8:2::10.

The rule to take away: an IPv6 filter is not an IPv4 filter with new addresses. RFC 4890 lists what a filter must let through. In transit, ICMPv6 types 1 (destination unreachable), 2 (packet too big), 3 (time exceeded) and 4 (parameter problem). On the link, also 133 to 136 (router solicitation and advertisement, neighbor solicitation and advertisement), and 135 and 136 at the least on any link that carries routed traffic.

</details>

## Tested on

The recorded NetPilot run on 2026-12-20 on containerlab: Nokia SR Linux 25.10.1, FRR 10.7.1 and network-multitool (the `latest` tag that day).

- Before the fix: HOST-A to HOST-B 3 of 3 over IPv4 and 0 of 3 over IPv6, OSPFv2 and OSPFv3 neighbors both Full, R1 with 2001:db8:2::/64 from OSPFv3
- R1's ARP table held 10.0.12.2 and its IPv6 neighbor table on ethernet-1/1 had 0 entries, `ping6` to 2001:db8:12::2 answered `Address unreachable`, and the drop-rest counter on R2-IN-V6 rose from 219 to 228 during it
- After part 1 of the fix: R1 to 2001:db8:12::2 3 of 3, HOST-A to HOST-B over IPv6 3 of 3, the traceroute still stopped after 2001:db8:1::1
- After part 2: the traceroute showed all three hops

Changes from the run, for portability: the configs are the files deployed in the run, saved as containerlab startup files. Each host's `exec` first stops router advertisements on its management interface and removes the management IPv6 default route, so its IPv6 checks leave through the lab and not through containerlab's dual-stack management network. This package was not redeployed as a whole.

## Video

[Watch the fault found and fixed](https://www.youtube.com/watch?v=cfccQehxuDw)
