# RPKI outage lab: when Invalid BGP routes came back, on FRR

![RPKI outage lab: PC1 (10.10.10.10) on EDGE eth3, an FRR edge router in AS 65000 with route origin validation. EDGE eth1 links to UPSTREAM-A (FRR, AS 64500, 203.0.113.0/24 with a ROA and 198.51.100.0/24 with none) and its server SRV-A. EDGE eth2 links to UPSTREAM-B (FRR, AS 64666, the hijack 203.0.113.0/25) and its server SRV-B, both servers at 203.0.113.10. EDGE eth4 links to RPKI-CACHE (StayRTR, 10.99.0.2) and eth5 to the backup RPKI-CACHE-2 (StayRTR, 10.99.0.6)](topology.png)

On 18 November 2026 one RPKI certificate went live 15 minutes early, and thousands of BGP routes that RPKI had marked Invalid came back. This lab rebuilds what an edge router saw that day on FRR, then shows how your ROV policy decides which outage you get.

[**Open in NetPilot →**](https://app.netpilot.io/?utm_source=github&utm_medium=organic&utm_campaign=2026-12-news-rpki-outage&prompt=On%2018%20November%20the%20RIPE%20NCC%20published%20its%20renewed%20RPKI%20trust%20anchor%20certificate%20about%2015%20minutes%20before%20it%20became%20valid.%20Cloudflare%20and%20the%20RIPE%20NCC%20say%20some%20validators%20rejected%20it%2C%20everything%20under%20RIPE%20dropped%20out%20of%20validation%2C%20thousands%20of%20Invalid%20prefixes%20became%20visible%20again%20and%20some%20Valid%20prefixes%20disappeared%20for%20networks%20that%20drop%20NotFound.%20Recreate%20what%20an%20edge%20router%20saw.%20Build%20an%20FRR%20edge%20router%20with%20route%20origin%20validation%20against%20an%20RTR%20cache%20%28StayRTR%20serving%20a%20ROA%20file%20you%20can%20edit%29%2C%20and%20two%20upstream%20FRR%20routers.%20Upstream%20A%20announces%20a%20customer%20prefix%20203.0.113.0%2F24%20from%20AS%2064500%2C%20which%20has%20a%20ROA%20with%20maxLength%2024.%20Upstream%20B%20announces%20203.0.113.0%2F25%20from%20AS%2064666%2C%20a%20hijack.%20Add%20one%20more%20prefix%20with%20no%20ROA.%20Put%20a%20Linux%20host%20behind%20the%20edge%20and%20a%20server%20at%20203.0.113.10%20behind%20each%20upstream%20that%20answers%20with%20its%20own%20name.%20Apply%20the%20policy%20most%20operators%20run%3A%20drop%20Invalid%2C%20accept%20Valid%20and%20NotFound.%20Show%20the%20RPKI%20state%20of%20each%20prefix%2C%20the%20BGP%20table%20and%20which%20server%20the%20host%20reaches.)

Build it from one prompt: [the prompt](https://github.com/netpilot-labs/example-prompts/blob/main/change-validation/rpki-outage-rov-policy.md) builds this lab in [NetPilot](https://www.netpilot.io/?utm_source=github&utm_medium=organic&utm_campaign=2026-12-news-rpki-outage), replays the outage and tests both policies. Run it yourself: the containerlab files are below.

## Goals of this lab

1. See route origin validation work: the customer's /24 Valid and installed, the hijack /25 Invalid and filtered
2. Replay the outage by taking the RIPE ROAs out of the RTR cache, and watch the hijack come back under the drop-Invalid policy
3. Switch to the strict policy (drop Invalid and NotFound) and watch the customer prefix disappear instead
4. Add a backup RTR cache, fail over to it, and put the config lines in the change ticket

## What happened

Cloudflare and the RIPE NCC say the RIPE NCC's renewed trust anchor certificate entered publication at 14:10:02 UTC and became valid at 14:25:43 UTC. Some validators fetched it early and rejected it, so everything under the RIPE trust anchor dropped out of validation. Invalid routes became NotFound and thousands of them became visible again. Networks that drop NotFound lost up to 85 Valid prefixes instead. The network in this lab is made up: it recreates what an edge router saw, not the RIPE NCC's systems.

## Devices and addresses

| Node | Interface | Address | Role |
|---|---|---|---|
| EDGE | eth1 | 100.64.1.1/30 | FRR, AS 65000, eBGP to UPSTREAM-A |
| EDGE | eth2 | 100.64.2.1/30 | eBGP to UPSTREAM-B |
| EDGE | eth3 | 10.10.10.1/24 | PC1's gateway, announced to both upstreams |
| EDGE | eth4 | 10.99.0.1/30 | RTR session to RPKI-CACHE (preference 1) |
| EDGE | eth5 | 10.99.0.5/30 | link to the backup RPKI-CACHE-2, unused until step 3 |
| UPSTREAM-A | eth1, eth2 | 100.64.1.2/30, 203.0.113.1/24 | FRR, AS 64500, announces 203.0.113.0/24 (ROA) and 198.51.100.0/24 (no ROA) |
| UPSTREAM-B | eth1, eth2 | 100.64.2.2/30, 203.0.113.1/25 | FRR, AS 64666, announces the hijack 203.0.113.0/25 |
| RPKI-CACHE | eth1 | 10.99.0.2/30 | StayRTR on TCP 3323. It serves `/rpki/vrps.json` |
| RPKI-CACHE-2 | eth1 | 10.99.0.6/30 | StayRTR on TCP 3323, its own copy of the same file |
| PC1 | eth1 | 10.10.10.10/24 | the user, `curl` and `traceroute` |
| SRV-A | eth1 | 203.0.113.10/24 | answers `SRV-A behind Upstream A AS64500 - legitimate origin` |
| SRV-B | eth1 | 203.0.113.10/25 | answers `SRV-B behind Upstream B AS64666 - HIJACKER` |

EDGE's inbound policy `RPKI-IN` drops Invalid and accepts the rest (the policy most operators run). [vrps.json](vrps.json) holds two ROAs, one per line: 203.0.113.0/24 maxLength 24 for AS 64500 under the RIPE trust anchor, and 192.0.2.0/24 for AS 64999 under another, which keeps the cache from ever serving an empty list (an empty list leaves FRR's RTR session down).

## Images

All free and public, pulled on deploy: FRR (`ghcr.io/netpilot-labs/frr:containerlab-10.7.1-np3`, FRR's containerlab image for 10.7.1 with tcpdump, iperf3, iptables and nftables added), StayRTR (`rpki/stayrtr:v0.6.4`) and network-multitool for the hosts. No image to build or bring.

## Deploy it

```bash
git clone https://github.com/netpilot-labs/network-labs
cd network-labs/frr/rpki-outage-rov-policy
sudo containerlab deploy -t rpki-outage-rov-policy.clab.yml
```

The routers run on containerlab's `frr` kind (containerlab 0.83 or later). FRR's bgpd starts without its RPKI module, so EDGE's `exec` lines add `-M rpki` to its daemons file, wait until bgpd is up, restart it and load the config again. A route that arrives before the ROA list is accepted as NotFound, so the last `exec` line waits for the list and runs the inbound policy again. Each cache copies `vrps.json` to `/rpki/vrps.json` at start and serves it with `-checktime=false`, re-reading it every 10 seconds, so editing one cache's file never touches the other cache or your clone.

## Check the baseline

```bash
docker exec clab-rpki-outage-rov-policy-EDGE vtysh -c 'show rpki cache-connection' -c 'show bgp ipv4 unicast'
docker exec clab-rpki-outage-rov-policy-EDGE vtysh -c 'show ip bgp neighbors 100.64.2.2 received-routes'
docker exec clab-rpki-outage-rov-policy-PC1 curl -s http://203.0.113.10/
docker exec clab-rpki-outage-rov-policy-PC1 traceroute -n -w 1 -q 1 203.0.113.10
```

Expect the cache at 10.99.0.2 connected, `V*> 203.0.113.0/24` and `N*> 198.51.100.0/24` in the table, the /25 missing (`Total number of prefixes 2 (1 filtered)` from UPSTREAM-B), and PC1 answered by SRV-A through 100.64.1.2.

## Replay the outage

On RPKI-CACHE (`docker exec -it clab-rpki-outage-rov-policy-RPKI-CACHE sh`), keep a good copy and take out every ROA under the RIPE trust anchor:

```
cp /rpki/vrps.json /rpki/vrps.json.good
grep -v '"ta": "ripe"' /rpki/vrps.json.good > /rpki/vrps.json
```

Wait about 10 seconds, then on EDGE (`docker exec -it clab-rpki-outage-rov-policy-EDGE vtysh`):

```
show rpki prefix-table
clear bgp ipv4 unicast * soft in
show bgp ipv4 unicast
```

If a route shows `u` (unsorted), FRR is still working through the clear: run the last `show` again after a few seconds, here and in the strict policy step.

FRR marks the RPKI state again when the cache changes, but runs the inbound policy again only after the soft clear. Then every route is NotFound, `N*> 203.0.113.0/25` is installed, and PC1's `curl` is answered by SRV-B: longest match takes the customer's traffic to the hijacker.

## Try the strict policy

```
configure terminal
route-map RPKI-IN deny 15
 match rpki notfound
end
clear bgp ipv4 unicast * soft in
show bgp ipv4 unicast
```

With the RIPE ROAs still gone, every upstream route is filtered and only EDGE's own 10.10.10.0/24 is left. PC1 gets `Destination Net Unreachable` from 10.10.10.1: the customer is unreachable, which is what networks that drop NotFound saw. Restore with `cp /rpki/vrps.json.good /rpki/vrps.json` on the cache and `no route-map RPKI-IN deny 15` on EDGE, then soft clear again.

## Make it hold: a backup cache

Add the second cache on EDGE. FRR refuses a second cache at the same preference, so it goes in at preference 2:

```
configure terminal
rpki
 rpki cache tcp 10.99.0.6 3323 preference 2
end
```

Replay the outage on RPKI-CACHE, then take it out of service and move EDGE to the backup:

```bash
docker stop clab-rpki-outage-rov-policy-RPKI-CACHE
docker exec clab-rpki-outage-rov-policy-EDGE vtysh -c 'rpki reset'
sleep 10
docker exec clab-rpki-outage-rov-policy-EDGE vtysh -c 'show rpki cache-connection'
docker exec clab-rpki-outage-rov-policy-EDGE vtysh -c 'clear bgp ipv4 unicast * soft in'
sleep 3
docker exec clab-rpki-outage-rov-policy-EDGE vtysh -c 'show bgp ipv4 unicast'
```

EDGE needs a few seconds to connect after `rpki reset`, so the block waits 10. It connects to 10.99.0.6, the /25 is Invalid and filtered again, and PC1 reaches SRV-A. FRR uses one cache at a time: while the first cache stays up serving a short list, EDGE stays on it. The change ticket from the run:

```
rpki
 rpki polling_period 10
 rpki retry_interval 5
 rpki cache tcp 10.99.0.2 3323 preference 1
 rpki cache tcp 10.99.0.6 3323 preference 2
exit
no route-map RPKI-IN deny 15
```

Cloudflare's advice after the outage: keep accepting NotFound and stop carrying RPKI state in BGP communities. It adds that different validator software could help.

## Tested on

The recorded NetPilot run on 2026-12-21: FRR 10.7.1, StayRTR and network-multitool (the `latest` tag that day).

| Step | EDGE's table | PC1 reaches |
|---|---|---|
| Baseline, drop Invalid | /24 Valid, 198.51.100.0/24 NotFound, /25 Invalid filtered | SRV-A |
| RIPE ROAs gone, drop Invalid | all NotFound, /25 installed | SRV-B, 3 of 3 |
| RIPE ROAs gone, strict | every upstream route filtered | nothing, 0 of 3 |
| Backup cache, after `rpki reset` and the soft clear | /25 Invalid filtered | SRV-A |

In the run, after the first cache was stopped EDGE did not move to the backup by itself in 12 minutes or more. `rpki reset` moved it in 5 seconds or less. We did not find the cause, so the steps above use `rpki reset`.

These files were deployed whole with containerlab 0.83.0 on 2026-12-21 and every step above was repeated, with the same results. That check ran on an ARM host with FRR's own containerlab image for 10.7.1 (`quay.io/frrouting/frr:containerlab-10.7.1`, the base of the image above) and StayRTR 0.6.4. Changes from the run, for portability: the configs are the run's, saved without the `show running-config` header, and EDGE starts on one cache as in the run's first step. The caches run the StayRTR image instead of a host with StayRTR installed, and the lab and file names are new.

## Related

- [ipv6-dual-stack-filter-srl-frr](../../multi-vendor/ipv6-dual-stack-filter-srl-frr): another FRR lab with one silent fault
- [dual-isp-bgp-edge-cisco-juniper](../../multi-vendor/dual-isp-bgp-edge-cisco-juniper): BGP with two ISPs and a failover you time
- [Cloudflare and the RIPE NCC: BGP during the RPKI outage](https://blog.cloudflare.com/bgp-during-rpki-outage)
- [FRR documentation: RPKI](https://docs.frrouting.org/en/latest/bgp.html#prefix-origin-validation-using-rpki)
- [StayRTR on Docker Hub](https://hub.docker.com/r/rpki/stayrtr), the RTR cache the lab runs

## Tutorial

[RPKI outage: when Invalid BGP routes came back, rebuilt on FRR](https://www.netpilot.io/blog/rpki-outage-invalid-routes-came-back?utm_source=github&utm_medium=organic&utm_campaign=2026-12-news-rpki-outage)

## Video

[Watch the run](https://youtu.be/NwQMC61Cyl0)

[Open in NetPilot →](https://app.netpilot.io/?utm_source=github&utm_medium=organic&utm_campaign=2026-12-news-rpki-outage&prompt=On%2018%20November%20the%20RIPE%20NCC%20published%20its%20renewed%20RPKI%20trust%20anchor%20certificate%20about%2015%20minutes%20before%20it%20became%20valid.%20Cloudflare%20and%20the%20RIPE%20NCC%20say%20some%20validators%20rejected%20it%2C%20everything%20under%20RIPE%20dropped%20out%20of%20validation%2C%20thousands%20of%20Invalid%20prefixes%20became%20visible%20again%20and%20some%20Valid%20prefixes%20disappeared%20for%20networks%20that%20drop%20NotFound.%20Recreate%20what%20an%20edge%20router%20saw.%20Build%20an%20FRR%20edge%20router%20with%20route%20origin%20validation%20against%20an%20RTR%20cache%20%28StayRTR%20serving%20a%20ROA%20file%20you%20can%20edit%29%2C%20and%20two%20upstream%20FRR%20routers.%20Upstream%20A%20announces%20a%20customer%20prefix%20203.0.113.0%2F24%20from%20AS%2064500%2C%20which%20has%20a%20ROA%20with%20maxLength%2024.%20Upstream%20B%20announces%20203.0.113.0%2F25%20from%20AS%2064666%2C%20a%20hijack.%20Add%20one%20more%20prefix%20with%20no%20ROA.%20Put%20a%20Linux%20host%20behind%20the%20edge%20and%20a%20server%20at%20203.0.113.10%20behind%20each%20upstream%20that%20answers%20with%20its%20own%20name.%20Apply%20the%20policy%20most%20operators%20run%3A%20drop%20Invalid%2C%20accept%20Valid%20and%20NotFound.%20Show%20the%20RPKI%20state%20of%20each%20prefix%2C%20the%20BGP%20table%20and%20which%20server%20the%20host%20reaches.)
