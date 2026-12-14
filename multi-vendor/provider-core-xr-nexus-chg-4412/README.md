# Provider core and DC edge: IOS XR and NX-OS, one change rehearsed before the window

A regional provider's network on real IOS XR and NX-OS, built from the running configs: three XRd routers in an IS-IS level 2 core with iBGP in AS 65100, and a Nexus 9000v at the data center edge (AS 65200) with eBGP to xr1 and xr2. A server host sits behind the Nexus and a service host behind xr3. The lab comes in two states around one change, CHG-4412: drain fiber span F-17 between xr1 and xr3 for maintenance, move the Nexus's preferred uplink from xr1 to xr2, and tighten the TO-DC route policy so xr1 and xr2 send the data center only the service prefix.

![xr1, xr2 and xr3 (Cisco IOS XR, XRd, AS 65100) form an IS-IS core: xr1 to xr2 on 10.0.12.0/31, xr2 to xr3 on 10.0.23.0/31 and xr1 to xr3 on fiber span F-17, 10.0.13.0/31. nx1 (Cisco NX-OS, Nexus 9000v, AS 65200) is the DC edge with eBGP to xr1 on 10.1.1.0/31 and to xr2 on 10.1.2.0/31. h1 (172.20.10.10) sits behind nx1, h2 (198.51.100.10) behind xr3](topology.png)

| Item | Value |
|---|---|
| Core links | xr1 Gi0/0/0/0 10.0.12.0 to xr2 Gi0/0/0/0 10.0.12.1, xr2 Gi0/0/0/1 10.0.23.0 to xr3 Gi0/0/0/0 10.0.23.1, xr1 Gi0/0/0/1 10.0.13.0 to xr3 Gi0/0/0/1 10.0.13.1 (fiber span F-17), all /31 |
| IGP | IS-IS CORE, level 2 only, wide metrics, metric 10 on every core link, loopbacks passive |
| Loopbacks | xr1 10.255.0.1, xr2 10.255.0.2, xr3 10.255.0.3 |
| iBGP | AS 65100, full mesh between the loopbacks, next-hop-self, xr3 originates 198.51.100.0/24 |
| DC edge | nx1 Ethernet1/1 10.1.1.1 to xr1 Gi0/0/0/2 10.1.1.0, nx1 Ethernet1/2 10.1.2.1 to xr2 Gi0/0/0/2 10.1.2.0, eBGP 65200 to 65100 |
| Policy before | xr1 and xr2 TO-DC pass everything. nx1 sets local preference 200 on routes from xr1 (PREFER-XR1) and sends the core only 172.20.0.0/16 (DC-OUT) |
| Hosts | h1 172.20.10.10/24 behind nx1 VLAN 10 (gateway 172.20.10.1), h2 198.51.100.10/24 behind xr3 (gateway 198.51.100.1) |

## The two states

- `provider-core-chg-4412-before.clab.yml` deploys the network before the change: h1 reaches h2 over xr1 and F-17, and nx1 prefers xr1.
- [CHG-4412.md](CHG-4412.md) is the change: the drain on xr1 and xr3, the uplink move on nx1 in the order that held, then the new TO-DC on xr1 and xr2.
- `provider-core-chg-4412-after.clab.yml` deploys the network with the change applied, for a look at the end state.

## Run it

```bash
git clone https://github.com/netpilot-labs/network-labs
cd network-labs/multi-vendor/provider-core-xr-nexus-chg-4412
sudo containerlab deploy -t provider-core-chg-4412-before.clab.yml
```

Set your own password where the three IOS XR configs read `<set-a-password>` before you deploy. The Nexus keeps containerlab's default login for its kind.

Every router loads its startup config at deploy, and the two hosts get their addresses and routes from the `exec` lines. The Nexus 9000v boots as a VM: wait until `show ip bgp summary` on nx1 answers before you run the checks.

```bash
sudo containerlab destroy -t provider-core-chg-4412-before.clab.yml --cleanup
```

## The checks, before and after

| # | Check | Where | Before the change | After the change |
|---|---|---|---|---|
| 1 | IS-IS adjacencies | `show isis adjacency` on each IOS XR router | 2 Up on each | the same 2 Up on each, no reset, F-17 at metric 1000 on both ends |
| 2 | Every BGP session | `show bgp summary` (XR), `show ip bgp summary` (nx1) | all 5 Established | all 5 Established, no reset |
| 3 | What nx1 receives | `show ip bgp neighbors 10.1.1.0 routes`, `... 10.1.2.0 routes` | everything xr1 and xr2 send | 198.51.100.0/24 only, one prefix per uplink |
| 4 | nx1's preferred uplink | `show ip bgp 198.51.100.0/24` | xr1, local preference 200 | xr2, local preference 200, the xr1 path "not best reason: Local Preference" |
| 5 | The path | `docker exec clab-provider-core-chg-4412-before-h1 traceroute 198.51.100.10`, and back from h2 | 172.20.10.1, 10.1.1.0, 10.0.13.1 (F-17), 198.51.100.10 | 172.20.10.1, 10.1.2.0, 10.0.23.1, 198.51.100.10: no F-17 hop either way |
| 6 | Host to host | `ping -c 10 198.51.100.10` from h1 | 10 of 10 | 10 of 10 |

## Tested on

The recorded NetPilot run on 2026-12-13: Cisco XRd 26.2.1, Nexus 9000v 10.3(10)M and network-multitool (the `latest` tag that day). One prompt, with the running configs pasted, built the lab, ran the checks, applied the change and ran the checks again.

- 6 of 6 checks passed before and after the change, with no IS-IS or BGP reset.
- h1 pinged h2 5 times a second through the whole change: 0 of 1,500 lost.
- To prove the new TO-DC drops something, the agent added a test prefix (192.0.2.0/24) on xr3 in the lab before the change and removed it after. It is not in these configs.
- NX-OS applied the new inbound route-map late: local preference still 100 three seconds after the soft clear, 200 at about 29 seconds. The agent waited for 200 before it removed PREFER-XR1, the order CHG-4412.md gives.
- After the change the agent shut F-17 on both ends, unasked: 0 of 337 pings lost.
- The verdict: go for the window, with the production check in CHG-4412.md step C, and a note that xr3 depends on xr2 alone while F-17 is down.

Changes from the run, for portability: the lab name is `provider-core-chg-4412-before` and `-after` (the run's was `chg4412-core-01`), the fixed management subnet and addresses are dropped (containerlab picks its default), the `before` configs are the running configs the run was given, plus a login block on each IOS XR router with a password placeholder, and the `after` configs are the `before` configs with CHG-4412 applied. The run deployed its own files: these portability edits were not redeployed as a package.

## Build it from one prompt

[The prompt](https://github.com/netpilot-labs/example-prompts/blob/main/multi-vendor/ios-xr-nexus-change-rehearsal.md) pastes these running configs, names the change in plain words, builds the lab in [NetPilot](https://www.netpilot.io), runs the checks before and after the change and says whether it is safe for the window.

## Requirements

- containerlab, a Linux host with Docker and KVM (nested virtualization on if the host is a VM): the Nexus 9000v runs as a VM
- Memory: about 2 GiB per XRd router and 8 to 10 GiB for the Nexus 9000v
- Cisco XRd (control plane) and Nexus 9000v images, which you bring yourself through your Cisco account: load XRd with `docker load` and tag it `ios-xr/xrd-control-plane:26.2.1`, and build the Nexus 9000v container with [vrnetlab](https://github.com/srl-labs/vrnetlab) in `vrnetlab/cisco/n9kv` as `vrnetlab/cisco_n9kv:10.3.10.M`. For another release, change the `image` lines in the topology files. network-multitool is a public image.
