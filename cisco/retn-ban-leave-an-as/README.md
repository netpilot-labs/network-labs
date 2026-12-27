# RETN ban: prove an AS is out of your BGP paths on a Cisco edge

![RETN ban lab: PC1 (192.0.2.10) on EDGE, a Cisco IOS router in AS 64496. EDGE peers with a router playing RETN in AS 9002 and buys transit from TRANSIT in AS 64500, which sends a default route and also peers with AS 9002. CUST-A (AS 64510, 203.0.113.0/24, server SRV-A) connects only to AS 9002. CUST-B (AS 64511, 198.51.100.0/24, server SRV-B) connects to both AS 9002 and TRANSIT](topology.png)

The RETN ban ordered one carrier, AS 9002, out of American networks by 1 January 2027. RETN and its lawyers say a federal judge vacated the order on 17 December 2026. This lab keeps the question it raised: if you had to stop using one AS, how would you know your traffic had left it? The network is made up. One router plays RETN, and nothing here describes RETN's own network.

Build it from one prompt: [the prompt](https://github.com/netpilot-labs/example-prompts/blob/main/change-validation/retn-ban-leave-an-as.md) builds this lab in [NetPilot](https://www.netpilot.io?utm_source=github&utm_medium=organic&utm_campaign=2026-12-news-retn-ban) and runs the changes one at a time.

## Goals of this lab

1. Close the session with AS 9002 and find the path that comes back through the transit
2. Filter every AS path that contains 9002, and see an empty BGP table with traffic still crossing AS 9002
3. Find the route that carries it, refuse it, and count what you lose
4. Roll back and prove the first paths returned

## Devices and addresses

| Node | AS | Addresses | Role |
|---|---|---|---|
| EDGE | 64496 | 192.0.2.1/24 (PC1), 100.64.0.1/30 (AS 9002), 100.64.0.5/30 (transit) | your Cisco edge, prefers the peer (local preference 200) |
| RETN | 9002 | 100.64.0.2/30, .10/30, .13/30, .17/30 | the router playing RETN |
| TRANSIT | 64500 | 100.64.0.6/30, .9/30, .21/30 | your transit, sends a default route |
| CUST-A | 64510 | 203.0.113.0/24 | connects only to AS 9002 |
| CUST-B | 64511 | 198.51.100.0/24 | connects to AS 9002 and the transit |
| SRV-A, SRV-B | | 203.0.113.10, 198.51.100.10 | a server behind each customer |
| PC1 | | 192.0.2.10 | the host behind your edge |

## Deploy it

```bash
git clone https://github.com/netpilot-labs/network-labs
cd network-labs/cisco/retn-ban-leave-an-as
sudo containerlab deploy -t retn-ban-leave-an-as.clab.yml
```

Cisco IOL is a bring your own image: the [Cisco README](..) says how to get and build it. Set your own login before you share the lab. Allow about 5 GiB of memory for the five routers.

Give BGP two to three minutes after the deploy (IOS waits before it installs its first routes), then check the baseline. On EDGE (over SSH), `show ip bgp regexp _9002_` lists three paths. From PC1:

```bash
docker exec clab-retn-ban-leave-an-as-PC1 traceroute -n -q 1 -w 1 -m 8 203.0.113.10
docker exec clab-retn-ban-leave-an-as-PC1 traceroute -n -q 1 -w 1 -m 8 198.51.100.10
```

Both go through 100.64.0.2, the router playing RETN.

## The changes

[changes.txt](changes.txt) has the three changes and the rollback, all on EDGE. Repeat the checks after each one.

| State of EDGE | Paths with 9002 | PC1 to SRV-A (only behind AS 9002) | PC1 to SRV-B (on both) |
|---|---|---|---|
| Before | 3 | through AS 9002 | through AS 9002 |
| 1. Session with AS 9002 shut | 1 | reached, through the transit and then AS 9002 | through the transit |
| 2. AS-path filter on the transit | 0 | **reached, still through AS 9002** | through the transit |
| 3. Default route refused | 0 | unreachable | through the transit |
| Rolled back | 3 | through AS 9002 | through AS 9002 |

State 2 is the one to look at. The BGP table is clean, `show ip route 203.0.113.0` answers "% Network not in table", and the traceroute still shows 100.64.0.10, a port on the AS 9002 router. `show ip cef 203.0.113.10` names the route that carries it: `0.0.0.0/0`.

How it works:

- **An AS-path filter removes routes, not destinations.** With the specific route gone, longest match falls back to the default.
- **A default route has the transit's AS path only.** It says `64500` and nothing about where the transit sends the packet next.
- **Refusing the default has a price.** You then reach only what arrives with a clean path, so you need the full table from that transit.
- **Your edge decides what you send.** The other side decides how its replies come back.

## Tested on

The recorded NetPilot run on 2026-12-27: Cisco IOL 17.12.1 and network-multitool (the `latest` tag that day). The configs are the ones that run deployed. Changes from the run: the lab name, and the three changes collected in `changes.txt`. This folder was then deployed on its own the same day: every state in the table and the rollback came out the same.

## Tutorial

[RETN ban: how to prove an AS is out of your BGP paths](https://www.netpilot.io/blog/retn-ban-as-path-filter-default-route?utm_source=github&utm_medium=organic&utm_campaign=2026-12-news-retn-ban): the run step by step, with the output of every check.

## Video

[Watch the filter empty the table and the traceroute still cross AS 9002](https://www.youtube.com/watch?v=NYkHLc4bprw)

## Related

- [RPKI outage on an FRR edge](../../frr/rpki-outage-rov-policy): the routes a policy lets back in
- [bgp-next-hop-branch-fault](../../multi-vendor/bgp-next-hop-branch-fault): every session up, half the office cut off
- [RIPE Labs: What the RETN order exposes](https://labs.ripe.net/author/remco-van-mook/what-the-retn-order-exposes/)
- [The order in the Federal Register](https://www.govinfo.gov/content/pkg/FR-2026-12-01/pdf/2026-24367.pdf)
