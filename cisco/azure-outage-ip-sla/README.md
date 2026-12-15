# Azure outage: the Cisco IP SLA ping check that never fails over

During the Azure outage of 13 and 14 December 2026, customers of Azure Storage saw failed and slow requests for about eleven hours. This lab shows one way a customer's own router can miss a failure like that: the server still answers ping while the service on it is frozen, so an IP SLA ping check stays up and the router never moves anyone to the backup. Then it shows a check that does fail over. The network is made up. It recreates the kind of failure, not anyone's real network.

![office-pc links to edge-rtr (Cisco IOS). edge-rtr links to web-primary, the primary region, and to web-backup, the backup region. Both servers answer on 203.0.113.10](topology.png)

| Node | Interface | Address | Role |
|---|---|---|---|
| edge-rtr | Ethernet0/1, 0/2, 0/3 | 10.0.10.1/24 (office), 10.0.1.1/30 (to primary), 10.0.2.1/30 (to backup) | Cisco IOS edge router |
| office-pc | eth1 | 10.0.10.10/24 | the user |
| web-primary | eth1, lo | 10.0.1.2/30, 203.0.113.10/32 | the primary cloud region |
| web-backup | eth1, lo | 10.0.2.2/30, 203.0.113.10/32 | the backup cloud region |

The router pings 10.0.1.2 every 3 seconds with IP SLA 1. Track 1 holds the static route to the primary, and a floating static route (distance 250) points at the backup.

## Deploy it

```bash
git clone https://github.com/netpilot-labs/network-labs
cd network-labs/cisco/azure-outage-ip-sla
sudo containerlab deploy -t azure-outage-ip-sla.clab.yml
```

Cisco IOL is a bring your own image: the [Cisco README](..) says how to get and build it. Set your own login before you share the lab.

## Freeze the service

Check that the office PC reaches the primary, then freeze the web server's worker. The server's operating system keeps running, so ping still works.

```bash
docker exec clab-azure-outage-ip-sla-office-pc curl -s -m 5 http://203.0.113.10/region.txt   # PRIMARY-REGION
docker exec clab-azure-outage-ip-sla-web-primary ps aux                                      # note the PID of "nginx: worker process"
docker exec clab-azure-outage-ip-sla-web-primary kill -STOP <PID>                            # freeze it
docker exec clab-azure-outage-ip-sla-office-pc ping -c 3 203.0.113.10                        # replies
docker exec clab-azure-outage-ip-sla-office-pc curl -m 5 http://203.0.113.10/region.txt      # times out
```

If `ps` lists more than one worker, freeze each one. `kill -CONT <PID>` brings it back.

On edge-rtr (over SSH): `show track 1`, `show ip sla statistics` and `show ip route 203.0.113.10`. Everything reads healthy, and the route still points at the frozen primary.

## The fix

[fix.txt](fix.txt) replaces the ping with a check that requests the page. How it works:

- **Both regions share one address.** A check that follows the routing table would test the backup after a failover, see it healthy and send traffic back to the frozen primary. The local policy route pins the check to the primary.
- **A TCP connect check misses this failure too.** The frozen server still completes the TCP handshake.
- **Cisco IOS refuses an HTTP check more often than every 60 seconds.** Detection takes up to about a minute longer than with a fast ping check.

## Tested on

The recorded NetPilot run on 2026-12-15: Cisco IOL 17.12.1 and network-multitool (the `latest` tag that day).

- Ping check, primary frozen: ping 12 of 12, web requests 0 of 6, track 1 up with 0 changes, backup never used
- Page check, a fresh freeze with nobody touching the router: the first answer from the backup 27.22 seconds after the freeze. One sample: from the timings, expect roughly 9 to 69 seconds depending on where the freeze lands in the 60-second cycle
- Back to the primary after it recovered: 74.5 seconds, with a 30-second up delay on the track

Changes from the run, for portability: the router's config is a containerlab startup partial, node names are lower case, and the page markers are written at deploy. This package was not redeployed as a whole.

## Build it from one prompt

[The prompt](https://github.com/netpilot-labs/example-prompts/blob/main/change-validation/azure-outage-health-check.md) builds this lab in [NetPilot](https://www.netpilot.io), freezes the service, changes the check and times the failover.

## Video

[Watch the run in five minutes](https://www.youtube.com/watch?v=TpZFzT-mWXg)

## Tutorial

[Azure outage: why your router's ping check never failed over](https://www.netpilot.io/blog/azure-outage-ip-sla-health-check)
