# BGP is up, half the office is down: a branch cutover's next-hop fault on Cisco IOS and Arista EOS

A small company network right after a branch cutover: two Cisco IOS routers at headquarters, an Arista EOS router at the branch, a PC on each headquarters floor and a file server at the branch. Every BGP session is Established. The first floor reaches the file server, the second floor does not. The configs here are that broken state, so the fault shows the moment the lab boots. The network and its addresses are made up, and the fault was written into the configs on purpose.

![h1 (floor 1 PC) under r1 (Cisco IOS, HQ edge) and h2 (floor 2 PC) under r2 (Cisco IOS, HQ core). r1 and r2 run OSPF and internal BGP inside headquarters. r1 links to br1 (Arista EOS, branch) over eBGP on the new branch circuit, and h3 (the file server) sits behind br1](topology.png)

| Node | Interface | Address | Role |
|---|---|---|---|
| r1 | Ethernet0/1, 0/2, 0/3, Loopback0 | 10.0.0.1/30 (branch circuit), 10.10.12.1/30 (to r2), 10.10.1.1/24 (floor 1), 10.255.10.1/32 | Cisco IOS, HQ edge, AS 65010 |
| r2 | Ethernet0/1, 0/2, Loopback0 | 10.10.12.2/30 (to r1), 10.10.2.1/24 (floor 2), 10.255.10.2/32 | Cisco IOS, HQ core, AS 65010 |
| br1 | Ethernet1, Ethernet2, Loopback0 | 10.0.0.2/30 (branch circuit), 10.20.30.1/24 (servers), 10.255.20.1/32 | Arista EOS, branch, AS 65020 |
| h1 | eth1 | 10.10.1.10/24 | floor 1 PC |
| h2 | eth1 | 10.10.2.10/24 | floor 2 PC |
| h3 | eth1 | 10.20.30.10/24 | branch file server |

OSPF area 0 runs between r1 and r2 on their loopbacks, the core link and the floor LANs. r1 and r2 peer over internal BGP between loopbacks. r1 peers with br1 over eBGP on the branch circuit, and br1 announces 10.20.30.0/24.

## Deploy it

```bash
git clone https://github.com/netpilot-labs/network-labs
cd network-labs/multi-vendor/bgp-next-hop-branch-fault
sudo containerlab deploy -t bgp-next-hop-branch-fault.clab.yml
```

Cisco IOL and Arista cEOS are bring your own images: the [Cisco](../../cisco) and [Arista](../../arista) READMEs say how to get and build each one. The pasted configs carried no login, as running configs pasted into a ticket rarely do: the Cisco routers keep containerlab's default login for their kind. A cEOS startup config replaces the default one, so br1's file adds back the `admin` user (password `admin`) and eAPI, as the [Arista README](../../arista) explains. Set your own before you share the lab.

## See the fault

```bash
docker exec clab-bgp-next-hop-branch-fault-h1 ping -c 3 10.20.30.10   # floor 1: replies
docker exec clab-bgp-next-hop-branch-fault-h2 ping -c 3 10.20.30.10   # floor 2: no replies
```

On r2 (over SSH): `show ip bgp summary` (the session to r1 is up), `show ip bgp 10.20.30.0` and `show ip route 10.20.30.10`. Try to find the cause before you read the next section.

## The answer

r1 passes the branch route 10.20.30.0/24 to r2 over internal BGP with its next hop unchanged, 10.0.0.2, which is br1's end of the branch circuit. That circuit is not in OSPF, so r2 has no route to the next hop. r2 holds the path as `10.0.0.2 (inaccessible)` with `Paths: (1 available, no best path)`, and `show ip route 10.20.30.10` answers `% Subnet not in table`. Floor 1 works because r1 learned the route straight from br1.

The fix is one line on r1, in [fix.txt](fix.txt): `neighbor 10.255.10.2 next-hop-self` under the IPv4 address family, then a soft refresh toward r2. The other fix is the branch circuit in OSPF on r1 as a passive interface.

## Tested on

The recorded NetPilot run on 2026-12-13: Cisco IOL 17.12.1, Arista cEOS 4.36.1F and network-multitool (the `latest` tag that day). The same configs had been deployed with containerlab and checked earlier that day.

- Before the fix: h1 to h3 5 of 5, h2 to h3 0 of 5, both BGP sessions up
- r2 held 10.20.30.0/24 with next hop 10.0.0.2 inaccessible and no best path, and had no route to the server
- After the fix on r1: 6 checks passed and 0 failed, h2 to h3 5 of 5, h3 back to h1 and h2 5 of 5, r2's best path via 10.255.10.1, and the internal BGP session never reset

Changes from the run, for portability: the configs are the files pasted into the run, saved as containerlab startup partials so each Cisco router keeps containerlab's management and login, br1 with the `admin` user and eAPI added back, and the hosts take their addresses from `exec` lines. This package was not redeployed as a whole.

## Build it from one prompt

[The prompt](https://github.com/netpilot-labs/example-prompts/blob/main/troubleshooting/reproduce-fault-from-configs.md) pastes these configs with the symptom into [NetPilot](https://www.netpilot.io), which builds the network on real Cisco IOS and Arista EOS, finds the fault on the CLI and then proves the fix from both floors.

## Tutorial

[BGP troubleshooting: rebuild the broken network and prove the fix](https://www.netpilot.io/blog/bgp-troubleshooting-reproduce-the-fault)

## Video

[Cisco BGP Is Up, but Half the Office Can't Reach the Branch](https://www.youtube.com/watch?v=AItJFVLxD3E): the run, from the pasted configs to the fix proven from both floors.
