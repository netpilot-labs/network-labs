# POC lab: a prospect's Cisco network with an Arista switch in it

![HQ-SRV (Linux) behind EDGE (Cisco IOL). EDGE links to CORE1 and CORE2 (Cisco IOL), which link to each other, all in OSPF area 0. DIST1 (Arista cEOS) is dual-homed to CORE1 and CORE2, with STORE-A and STORE-B (Linux) behind it on their own subnets](topology.png)

A pre-sales engineer's POC lab: the prospect runs Cisco, the switch on offer is Arista, and the architect will ask one question. Does it work with what we run? This lab answers it on both CLIs, with a failover you can run live in the meeting.

[**Open in NetPilot →**](https://app.netpilot.io/?prompt=I%27m%20a%20pre-sales%20engineer%20with%20a%20POC%20on%20Thursday.%20Build%20a%20lab%20of%20my%20prospect%27s%20network%3A%20two%20Cisco%20IOS%20core%20routers%20%28CORE1%2C%20CORE2%29%20in%20OSPF%20area%200%2C%20a%20Cisco%20branch%20edge%20router%20%28EDGE%29%20connected%20to%20both%20cores%2C%20and%20the%20new%20distribution%20switch%20we%20are%20selling%2C%20an%20Arista%20EOS%20switch%20%28DIST1%29%2C%20dual-homed%20to%20CORE1%20and%20CORE2%2C%20with%20two%20store%20subnets%20behind%20it%20%28a%20Linux%20host%20on%20each%2C%20STORE-A%20and%20STORE-B%29%20and%20a%20Linux%20server%20behind%20EDGE%20%28HQ-SRV%29.%20Then%20run%20the%20checks%20the%20prospect%27s%20architect%20will%20ask%20for%3A%20every%20OSPF%20adjacency%20up%20across%20the%20Cisco%20and%20Arista%20devices%2C%20both%20store%20subnets%20in%20the%20routing%20table%20of%20every%20Cisco%20router%2C%20STORE-A%20and%20STORE-B%20pinging%20HQ-SRV%2C%20and%20a%20failover%3A%20shut%20the%20CORE1%20link%20on%20DIST1%2C%20show%20the%20stores%20still%20reach%20HQ-SRV%20through%20CORE2%20and%20how%20long%20the%20reroute%20took%2C%20then%20bring%20the%20link%20back.%20Give%20me%20a%20check%20table%20before%20and%20after%20the%20failover%2C%20and%20tell%20me%20if%20it%20is%20ready%20for%20the%20meeting%2E) builds this lab from one prompt in the browser, with nothing to install. To run it yourself with containerlab, clone this repo and follow [Deploy it](#deploy-it).

## Goals of this lab

1. Every OSPF neighbor is up between the Cisco routers and the Arista switch.
2. Both store subnets are in the routing table of every Cisco router.
3. The stores reach the headquarters server, and still do with one uplink shut.

## Devices and addresses

| Node | Image | Interface | Address |
|---|---|---|---|
| CORE1 | Cisco IOL | Ethernet0/1 to CORE2, 0/2 to EDGE, 0/3 to DIST1 | 10.0.0.1/30, 10.0.0.5/30, 10.0.0.13/30 |
| CORE2 | Cisco IOL | Ethernet0/1 to CORE1, 0/2 to EDGE, 0/3 to DIST1 | 10.0.0.2/30, 10.0.0.9/30, 10.0.0.17/30 |
| EDGE | Cisco IOL | Ethernet0/1 to CORE1, 0/2 to CORE2, 0/3 to HQ-SRV | 10.0.0.6/30, 10.0.0.10/30, 10.20.0.1/24 |
| DIST1 | Arista cEOS | Ethernet1/1 to CORE1, 1/2 to CORE2, Vlan10, Vlan20 | 10.0.0.14/30, 10.0.0.18/30, 10.10.1.1/24, 10.10.2.1/24 |
| STORE-A | Linux | eth1, VLAN 10 on DIST1 Ethernet1/3 | 10.10.1.10/24 |
| STORE-B | Linux | eth1, VLAN 20 on DIST1 Ethernet1/4 | 10.10.2.10/24 |
| HQ-SRV | Linux | eth1 | 10.20.0.10/24 |

OSPF area 0 on all four network devices, each router link point-to-point. Loopbacks are 10.255.0.1 to 10.255.0.4. The prospect is fictional and every address is private.

## Deploy it

```bash
git clone https://github.com/netpilot-labs/network-labs
cd network-labs/multi-vendor/poc-cisco-core-arista-distribution
sudo containerlab deploy -t poc-cisco-core-arista-distribution.clab.yml
```

Set your own password where [configs/DIST1.txt.partial](configs/DIST1.txt.partial) reads `<set-a-password>` before you deploy: a cEOS startup config replaces containerlab's default one, login included. The Cisco nodes keep containerlab's default login for their kind. You bring the Cisco IOL and Arista cEOS images yourself: the [Cisco](../../cisco/README.md) and [Arista](../../arista/README.md) READMEs say where to get them.

## Check it

On DIST1 (Arista), two neighbors, both `FULL`:

```
show ip ospf neighbor
show ip route 10.20.0.0/24
```

On CORE2 (Cisco), three neighbors and both store subnets. From the recorded run:

```
CORE2#show ip ospf neighbor

Neighbor ID     Pri   State           Dead Time   Address         Interface
10.255.0.4        0   FULL/  -        00:00:30    10.0.0.18       Ethernet0/3
10.255.0.3        0   FULL/  -        00:00:38    10.0.0.10       Ethernet0/2
10.255.0.1        0   FULL/  -        00:00:39    10.0.0.1        Ethernet0/1
CORE2#show ip route ospf | include 10.10
O        10.10.1.0/24 [110/20] via 10.0.0.18, 00:12:44, Ethernet0/3
O        10.10.2.0/24 [110/20] via 10.0.0.18, 00:12:44, Ethernet0/3
```

From a store to headquarters:

```bash
docker exec clab-poc-cisco-core-arista-distribution-STORE-A ping -c 5 10.20.0.10
```

## The failover, live in the meeting

Start a ping on STORE-A, five a second:

```bash
docker exec clab-poc-cisco-core-arista-distribution-STORE-A ping -D -i 0.2 10.20.0.10
```

Then shut the uplink to CORE1 on DIST1, watch the ping carry on through CORE2, and bring the link back:

```
configure
interface Ethernet1/1
shutdown
! check: show ip ospf neighbor (CORE2 only), show ip route 10.20.0.0/24 (via Ethernet1/2 only)
no shutdown
```

| What the run measured | Result |
|---|---|
| Checks passed before, during and after the failover | 5 of 5 each time |
| Pings lost while the uplink was shut, both stores | 0 of 660 |
| Longest gap between replies | 0.22 s |
| OSPF back after `no shutdown` | about 3 s |
| CORE1 keeping DIST1 as a neighbor after the shut | 38.8 s |

**A question the architect may ask:** why did CORE1 hold DIST1 as a neighbor for 38.8 s? A shut port on cEOS leaves the link up on the Cisco side of the lab, so CORE1 waits for its OSPF dead timer. Traffic moved at once because DIST1 updated OSPF the moment the port went down. BFD on the uplinks makes the Cisco side notice in under a second.

## Make it your prospect's network

- Swap DIST1 for the switch you sell, or the Cisco core for the vendor the prospect runs
- Add BFD between the cores and DIST1 and time the failover again
- Add a second distribution switch and fail the whole switch instead of one link

## Tested on

The recorded NetPilot run on 2026-12-21: Cisco IOL 17.12.1, Arista cEOS 4.36.1F and network-multitool (the `latest` tag that day).

Changes from the run, for portability: the lab is renamed from `poc-arista-dist-01`, the fixed management addresses are dropped (containerlab picks its default), the configs are cut to the lines this design uses, and the lab password on DIST1 is a placeholder. This package was then deployed on its own with containerlab 0.83.0: every OSPF neighbor on DIST1 full, both stores reaching HQ-SRV, and 75 of 75 pings answered while the uplink to CORE1 was shut and restored.

## Build it from one prompt

[The prompt](https://github.com/netpilot-labs/example-prompts/blob/main/multi-vendor/poc-prospect-cisco-network-arista.md) describes the prospect's network in plain words and asks for the checks and the failover. More on POC labs: [Network POC Lab](https://www.netpilot.io/poc-network-lab) · [watch the run](https://www.youtube.com/watch?v=P2mKHyXzn6I)

[**Open in NetPilot →**](https://app.netpilot.io/?prompt=I%27m%20a%20pre-sales%20engineer%20with%20a%20POC%20on%20Thursday.%20Build%20a%20lab%20of%20my%20prospect%27s%20network%3A%20two%20Cisco%20IOS%20core%20routers%20%28CORE1%2C%20CORE2%29%20in%20OSPF%20area%200%2C%20a%20Cisco%20branch%20edge%20router%20%28EDGE%29%20connected%20to%20both%20cores%2C%20and%20the%20new%20distribution%20switch%20we%20are%20selling%2C%20an%20Arista%20EOS%20switch%20%28DIST1%29%2C%20dual-homed%20to%20CORE1%20and%20CORE2%2C%20with%20two%20store%20subnets%20behind%20it%20%28a%20Linux%20host%20on%20each%2C%20STORE-A%20and%20STORE-B%29%20and%20a%20Linux%20server%20behind%20EDGE%20%28HQ-SRV%29.%20Then%20run%20the%20checks%20the%20prospect%27s%20architect%20will%20ask%20for%3A%20every%20OSPF%20adjacency%20up%20across%20the%20Cisco%20and%20Arista%20devices%2C%20both%20store%20subnets%20in%20the%20routing%20table%20of%20every%20Cisco%20router%2C%20STORE-A%20and%20STORE-B%20pinging%20HQ-SRV%2C%20and%20a%20failover%3A%20shut%20the%20CORE1%20link%20on%20DIST1%2C%20show%20the%20stores%20still%20reach%20HQ-SRV%20through%20CORE2%20and%20how%20long%20the%20reroute%20took%2C%20then%20bring%20the%20link%20back.%20Give%20me%20a%20check%20table%20before%20and%20after%20the%20failover%2C%20and%20tell%20me%20if%20it%20is%20ready%20for%20the%20meeting%2E)
