# Cisco to Arista distribution swap: the same checks before and after

A campus distribution layer moved from Cisco to Arista, proved in a lab before the purchase order. The `before` lab is the network as it runs today, all Cisco: a core router, two distribution switches with HSRP for a users VLAN and a servers VLAN, OSPF to the core, an access list that blocks users from the servers' web port, and an access switch with one user and one server. The `after` lab swaps the two distribution switches for Arista cEOS with the configs translated (HSRP to VRRP, the access list and OSPF in EOS syntax). The core and the access switch keep the same startup files.

![CORE (Cisco IOL) links to DIST1 and DIST2 over 10.0.1.0/30 and 10.0.2.0/30. DIST1 (active, priority 110) and DIST2 (standby, priority 100) are Cisco in the before lab and Arista cEOS in the after lab, trunked to each other and to ACC1 (Cisco IOL-L2). USER1 10.10.10.10 and SRV1 10.20.20.10 hang off ACC1](topology.png)

| Item | Value |
|---|---|
| VLANs | 10 users 10.10.10.0/24, 20 servers 10.20.20.0/24 |
| Gateways | 10.10.10.1 and 10.20.20.1, DIST1 active at priority 110, DIST2 at 100. Before: HSRP group 10 and 20. After: VRRP group 10 and 20 |
| Uplinks | OSPF area 0, point-to-point: CORE to DIST1 10.0.1.0/30, CORE to DIST2 10.0.2.0/30 |
| Loopbacks | CORE 10.255.0.1, DIST1 10.255.0.11, DIST2 10.255.0.12 |
| Access list | USERS-IN on Vlan10 inbound: deny tcp 10.10.10.0/24 to 10.20.20.0/24 eq www, permit ip any any |
| Spanning tree | rapid-PVST, DIST1 priority 4096, DIST2 8192 |

## Run it

```bash
cd before && sudo containerlab deploy -t cisco-baseline.clab.yml
# then, beside it or after it
cd ../after && sudo containerlab deploy -t arista-swap.clab.yml
```

Both labs run side by side on one host. The hosts get their addresses from the `exec` lines.

## Check it, the same way on both

```bash
# OSPF and routes on the core (Cisco in both labs), over SSH
show ip ospf neighbor
show ip route ospf

# the gateways: before on Cisco DIST1, after on Arista DIST1
show standby brief          # before
show vrrp brief             # after

# the user reaches the server and the core
docker exec clab-cisco-baseline-USER1 ping -c 5 10.20.20.10
docker exec clab-cisco-baseline-USER1 ping -c 5 10.255.0.1

# the access list: the web port from the user should be refused
docker exec clab-cisco-baseline-USER1 curl -s -m 5 -o /dev/null -w '%{http_code}\n' http://10.20.20.10/
docker exec clab-arista-swap-USER1 curl -s -m 5 -o /dev/null -w '%{http_code}\n' http://10.20.20.10/
```

## The failure test

Start a ping that runs five times a second from the user, freeze the active distribution switch, and read the gap:

```bash
docker exec clab-cisco-baseline-USER1 ping -D -i 0.2 10.20.20.10
sudo docker pause clab-cisco-baseline-DIST1
# wait about a minute, then
sudo docker unpause clab-cisco-baseline-DIST1
```

Run the same against `clab-arista-swap-DIST1` in the after lab.

One detail that cost the run two failure tests: the Cisco IOL-L2 image refuses `spanning-tree portfast edge` and drops the line from the startup file without a word, so the host ports go back through spanning tree on every topology change and a 10 second failover becomes 36. These files use `spanning-tree portfast`.

Set your own password where the two Arista configs read `<set-a-password>` before you deploy: a cEOS startup config replaces containerlab's default one, login included. The Cisco nodes keep containerlab's default login for their kind. You bring the Arista cEOS and Cisco IOL images yourself: the [Arista](../../arista/README.md) and [Cisco](../../cisco/README.md) READMEs say where to get them. The network-multitool hosts are public.

## Tested on

The recorded NetPilot run on 2026-11-28: Cisco IOL 17.12.1 (L3 and L2), Arista cEOS 4.36.1F and network-multitool (the `latest` tag that day).

- Before, all Cisco: 6 of 6 checks passed. OSPF full on both uplinks, ECMP routes to both VLANs on the core, user to server and user to core 20 of 20, the web port refused 3 of 3. Freezing DIST1: 10.81 s outage user to server, 10.39 s user to core, failback 1.24 s and 5.14 s
- After, Arista distribution: 5 of 6. OSPF, routes, reachability and the failure test passed, and failover got faster: 4.56 s user to server, failback 0.40 s, VRRP taking over about 2 s after the freeze
- The one fail: the web request from the user got HTTP 200 on Arista. `show ip access-lists summary` read the access list as active on Vl10, and typed live the command answered `% Unavailable command (not supported on this hardware platform)`. A test access list on a routed port did filter. The run's verdict: confirm the exact model and EOS release enforce an inbound access list on a VLAN interface before the order
- Also found: the gateway MAC changes with VRRP (`0000.0c07.ac0a` to `0000.5e00.010a`), the spanning-tree blocked port moves from the access switch to DIST2 (EOS and IOL price links differently), and one Arista run lost 30.57 s on the user to core path until the core's OSPF dead timer expired, a core risk in both designs

Changes from the run, for portability: the labs are renamed from `campus-hsrp-baseline-01` and `campus-arista-dist-01` to `cisco-baseline` and `arista-swap`, the fixed management subnets and addresses are dropped (containerlab picks its default), the startup-config paths point at `configs/`, and the lab password in the two Arista configs is replaced by a placeholder. The run deployed the original files: these portability edits were not redeployed as a package.

## Build it from two prompts

[The prompts](https://github.com/netpilot-labs/example-prompts/blob/main/change-validation/vendor-migration-cisco-to-arista.md) describe the Cisco network in plain words, build and check it in [NetPilot](https://www.netpilot.io), then swap the distribution pair for Arista and run the same checks.

## Tutorial

[Cisco to Arista Migration: Prove the Swap Before You Buy](https://www.netpilot.io/blog/cisco-to-arista-migration-lab) · [watch](https://www.youtube.com/watch?v=0S3L_3ZcMG8)
