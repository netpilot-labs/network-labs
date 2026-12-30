# BGP neighbor will not come up: three faults on Arista, Nokia SR Linux and FRR

Three routers in a chain, each in its own AS, with two eBGP sessions. Both links answer a ping and both sessions are down. The configs here are that broken state, so the faults show as soon as the lab boots. The network is made up and the three faults were written in on purpose.

![R1 (Arista cEOS, AS 65001, 1.1.1.1/32) to R2 (Nokia SR Linux, AS 65002, 2.2.2.2/32) on 10.1.2.0/30, and R2 to R3 (FRR, AS 65003, 3.3.3.3/32) on 10.2.3.0/30, with one eBGP session on each link](topology.png)

| Node | System | AS | Loopback | Links |
|---|---|---|---|---|
| R1 | Arista cEOS (FRR in the free version) | 65001 | 1.1.1.1/32 | 10.1.2.1/30 to R2 |
| R2 | Nokia SR Linux | 65002 | 2.2.2.2/32 | 10.1.2.2/30 to R1, 10.2.3.1/30 to R3 |
| R3 | FRR | 65003 | 3.3.3.3/32 | 10.2.3.2/30 to R2 |

## Run it

```bash
git clone https://github.com/netpilot-labs/network-labs
cd network-labs/multi-vendor/bgp-neighbor-three-faults
```

Free images only (Nokia SR Linux and FRR, pulled on deploy):

```bash
sudo containerlab deploy -t bgp-three-faults-free.clab.yml
```

With R1 on Arista, as in the video. You bring the cEOS image yourself, tagged `ceos:4.36.1F`:

```bash
sudo containerlab deploy -t bgp-three-faults.clab.yml
```

Both need containerlab 0.83 or later for the `frr` kind. The names below are for the Arista version. In the free version they start with `clab-bgp-three-faults-free-`, and R1 uses `vtysh`.

Remove the lab when you are done (use the free file's name if you deployed that one):

```bash
sudo containerlab destroy -t bgp-three-faults.clab.yml --cleanup
```

## The challenge

Make 1.1.1.1 on R1 reach 3.3.3.3 on R3. Find all three faults before you open the answers.

```bash
docker exec clab-bgp-three-faults-R1 Cli -p 15 -c 'show ip bgp summary'
docker exec clab-bgp-three-faults-R2 sr_cli 'show network-instance default protocols bgp neighbor'
docker exec clab-bgp-three-faults-R3 vtysh -c 'show bgp summary'
docker exec clab-bgp-three-faults-R1 Cli -p 15 -c 'ping 3.3.3.3 source 1.1.1.1'
```

<details><summary>Hint</summary>

Compare the messages sent and received on R1 with those on R3. One pair of routers is talking and being refused. The other pair has never met.

</details>

<details><summary>The three faults and their fixes</summary>

1. **R2 expects the wrong AS from R1.** R2 has `peer-as 65010` and R1 is in AS 65001. R1 shows `Open Message Error/bad AS number`, R2 shows `Bad Peer As`. Set `peer-as 65001`.
2. **R3 points at an address that is not there.** It has `neighbor 10.3.2.1`, and R2 is 10.2.3.1. R3 shows `No path to specified Neighbor` and zero messages both ways. Replace the neighbor.
3. **R3 has no policy on its eBGP neighbor.** This one shows only after fault 2 is fixed: the session is up and R3 prints `(Policy)` where the route counts go. By default FRR drops every route on an eBGP neighbor that has no policy, in and out (RFC 8212). Add a route-map in both directions. The one here allows everything, which is fine in a lab. A real edge needs a real filter.

The commands are in [fixes.txt](fixes.txt). At the end R1 has 3.3.3.3/32 with the AS path `65002 65003`, and the ping answers.

</details>

## Run it in NetPilot

No Linux host? One message to [NetPilot](https://www.netpilot.io/?utm_source=github&utm_medium=organic&utm_campaign=bgp-neighbor-three-faults) builds the lab in the video. That version needs your own Arista image. For free images only, ask for FRR on R1.

<details><summary>The message (it names the faults)</summary>

Build a BGP troubleshooting lab named bgp-three-faults: R1 is Arista cEOS in AS 65001, R2 is Nokia SR Linux in AS 65002, R3 is FRR in AS 65003, in a chain with eBGP between neighbors. R1 to R2 is 10.1.2.0/30 (R1 .1, R2 .2), R2 to R3 is 10.2.3.0/30 (R2 .1, R3 .2). Loopbacks are 1.1.1.1/32, 2.2.2.2/32 and 3.3.3.3/32, each advertised into BGP. R2 accepts and passes on every route. Plant three faults for me to find: R2 expects AS 65010 from R1 instead of 65001, R3 has 10.3.2.1 as its neighbor instead of 10.2.3.1, and R3 has no route-map or policy on its eBGP neighbor, with FRR's default eBGP policy rule left on. Everything else is correct and every link answers a ping. Deploy it and show me the BGP summary on all three routers. Do not fix anything.

</details>

## Related labs

- [ebgp-three-as-arista-nokia-frr](../ebgp-three-as-arista-nokia-frr): the same three systems with every session working
- [bgp-next-hop-branch-fault](../bgp-next-hop-branch-fault): every BGP session up, half the office cut off

## Tested on

Both versions were deployed from these files on 2026-12-28 with containerlab 0.83.0: cEOS 4.36.1F, SR Linux 25.10.1 and FRR 10.7.1. Each fault showed as described, each fix cleared its own fault, and the last ping got 5 of 5 replies.

## Video

[Watch the three faults found and fixed](https://www.youtube.com/watch?v=KepXpc5MMjM)
