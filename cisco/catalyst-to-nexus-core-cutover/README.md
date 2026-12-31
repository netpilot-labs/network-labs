# Cisco Catalyst to Nexus core migration: move the traffic over, then move it back

An old Cisco core pair with HSRP gateways and a new Nexus pair already cabled in beside it. Move the live traffic across in five steps with pings running, then bring it all back. The start configs, the commands for both directions and the checks are here.

![WAN router at the top with WANHOST (172.16.50.10). Old core: CORE1 and CORE2 (Cisco IOL-L2) with the HSRP gateways. New core beside it: NX1 and NX2 (Cisco Nexus 9000v). Access switches ACC1 and ACC2 have a trunk to all four. USER1 (VLAN 10, 10.10.10.10) and SRV1 (VLAN 20, 10.20.20.10)](topology.png)

| Item | Value |
|---|---|
| VLAN 10, users | 10.10.10.0/24, gateway .1, CORE1 .2, CORE2 .3, NX1 .4, NX2 .5, USER1 .10 |
| VLAN 20, servers | 10.20.20.0/24, gateway .1, CORE1 .2, CORE2 .3, NX1 .4, NX2 .5, SRV1 .10 |
| Gateways today | HSRP: CORE1 active for VLAN 10, CORE2 for VLAN 20 |
| WAN | OSPF area 0 from WAN to all four, cost 1000 toward the Nexus pair until the move. WANHOST is 172.16.50.10 |
| Spanning tree | Rapid PVST, CORE1 is the root |

## Run it

```bash
git clone https://github.com/netpilot-labs/network-labs
cd network-labs/cisco/catalyst-to-nexus-core-cutover
sudo containerlab deploy -t catalyst-to-nexus-core.clab.yml
```

Each Nexus 9000v is a VM inside its container and takes a few minutes to boot. Wait until `docker ps` shows both as `healthy`, then until `show ip ospf neighbor` on WAN lists four neighbors in `FULL`. The devices keep containerlab's default logins for their kinds.

```bash
./checks.sh          # run it twice: the first pings also wait for ARP
./pings.sh start     # three pings that keep running through the move
```

## The move

One step at a time. Look at the pings before the next one.

**1. Spanning tree root to the Nexus pair**

```
NX1(config)# spanning-tree vlan 10,20 priority 4096
NX2(config)# spanning-tree vlan 10,20 priority 8192
```

CORE1 has 8192, so 4096 is enough to take the root. It also leaves 0 free for the way back.

**2. WAN return path to the Nexus pair**

```
WAN(config)# interface Ethernet0/3
WAN(config-if)# ip ospf cost 1
WAN(config-if)# interface Ethernet1/0
WAN(config-if)# ip ospf cost 1
```

**3. VLAN 10 gateway to NX1**

```
NX1(config)# interface vlan 10
NX1(config-if)# ip address 10.10.10.1/24 secondary
```

Then on CORE1 and CORE2:

```
interface Vlan10
 no standby 10
```

**4. VLAN 20 gateway to NX2**

```
NX2(config)# interface vlan 20
NX2(config-if)# ip address 10.20.20.1/24 secondary
```

Then on CORE1 and CORE2:

```
interface Vlan20
 no standby 20
```

**5. The old core out:** on CORE1 and CORE2, shut the WAN uplink and both access trunks.

```
interface range Ethernet0/1 - 3
 shutdown
```

```bash
./pings.sh stop      # what the move lost
./checks.sh          # the first hop is now NX1 and NX2
```

Wait about 40 seconds before `checks.sh`, here and after the way back. Run at once, it can still show the old first hop or one failed ping from SRV1.

This Nexus 9000v image has no HSRP, so the gateway address goes onto the Nexus VLAN interface as a secondary address. On your own Nexus switches, plan this step as an HSRP takeover and test it there.

## The way back

Start the pings again. Each step waits for the one before it.

1. On CORE1 and CORE2, `no shutdown` on Ethernet0/1 to 0/3. Wait for four OSPF neighbors in `FULL` on WAN.
2. VLAN 20: put the HSRP group back, wait until CORE2 is `Active` in `show standby brief`, then take the address off NX2.
3. VLAN 10: the same, with CORE1 and NX1.
4. On WAN, set both `ip ospf cost` lines back to 1000.
5. Spanning tree root: make CORE1 better first, then clear the two Nexus lines, in this order.

```
CORE1(config)# spanning-tree vlan 10,20 priority 0
NX1(config)# no spanning-tree vlan 10,20 priority
NX2(config)# no spanning-tree vlan 10,20 priority
```

Leave CORE1 at 0. **Never make the current root worse before a better one is in place.** With only the two Nexus lines cleared, or with CORE1 set back to 8192, the switches in this lab can keep passing the old root's announcement around, and a VLAN can be down for a minute or more. One copy we set back to 8192 was still down after 10 minutes.

If that happens, break the loops: shut the trunks on CORE2, NX1 and NX2, wait a few seconds, then bring them back. That recovered our hung copy. To run the move again, destroy the lab and deploy it again.

The commands for steps 2 and 3:

```
! step 2                                   ! step 3
! CORE1                                    ! CORE1
interface Vlan20                           interface Vlan10
 standby 20 ip 10.20.20.1                   standby 10 ip 10.10.10.1
 standby 20 priority 90                     standby 10 priority 110
 standby 20 preempt                         standby 10 preempt
! CORE2                                    ! CORE2
interface Vlan20                           interface Vlan10
 standby 20 ip 10.20.20.1                   standby 10 ip 10.10.10.1
 standby 20 priority 110                    standby 10 priority 90
 standby 20 preempt                         standby 10 preempt
! NX2, once CORE2 is Active                ! NX1, once CORE1 is Active
interface vlan 20                          interface vlan 10
 no ip address 10.20.20.1/24 secondary      no ip address 10.10.10.1/24 secondary
```

## Tested on

Cisco IOL and IOL-L2 17.12.1, Cisco Nexus 9000v NX-OS 10.3(10), and network-multitool (the `latest` tag that day), on 2026-12-31. Three pings, five a second each.

**The whole move and the whole way back, with the commands above.** Two copies of the lab, one run each. The checks passed before the move, after it and after the way back, and the first hop moved from CORE1 and CORE2 to NX1 and NX2 and back.

| Most pings lost on any path | Copy 1 | Copy 2 |
|---|---|---|
| The move | 3 | 1 |
| The way back | 0 | 0 |

**The spanning tree step, twelve times each way.** Each try started from the same state and was watched for more than a minute.

| Most pings lost on any path | 0 | 1 | 2 | 5 |
|---|---|---|---|---|
| Over to the Nexus pair | 9 | 0 | 2 | 1 |
| Back to the old core | 11 | 1 | 0 | 0 |

**The same step on two more copies, six times each way on each.** The way back lost 12 to 18 pings, about 3 seconds, on 7 of the 12 tries, and one ping or none on the other 5. The move over lost 12 at most. It came back by itself every time. Each of those longer losses on the way back was on one path only, to WANHOST. We did not look into why one copy did it on every try. Plan the last step of the way back for a few seconds of loss, not for zero.

**Why the order matters.** An earlier version of this page moved the root with priorities 0 and 4096 and gave it back by clearing the two Nexus lines. That way back often cost little, but 3 of 12 repeats still had a VLAN down after a minute. The switches showed the old root's announcement still going round, with its cost climbing. This is what these lab images do. It has not been tested on hardware.

## Get the images

You bring the Cisco images yourself: they are Cisco's software, under Cisco's license. Build the containers with [vrnetlab](https://github.com/srl-labs/vrnetlab): `cisco/iol` for IOL and IOL-L2, `cisco/n9kv` for the Nexus 9000v. For other tags, change the `image` lines in the topology file. Cisco states about 10 GB of memory for each Nexus 9000v.

## Build it from one prompt

[The prompt](https://github.com/netpilot-labs/example-prompts/blob/main/change-validation/catalyst-to-nexus-core-cutover-rollback.md) describes this core swap in plain words, builds it in [NetPilot](https://www.netpilot.io) and runs the move and the way back with the timing. More on the method: [network cutover rehearsal](https://www.netpilot.io/blog/network-cutover-rehearsal?utm_source=github&utm_medium=organic&utm_campaign=2027-01-cisco-core-replacement).
