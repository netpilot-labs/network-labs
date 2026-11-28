# SRv6 core: Cisco XRd and Juniper vJunos PEs over a Nokia SR Linux core, link failure tested

A service-provider core on three vendors: a Cisco XRd PE at site A, a Juniper vJunos PE at site B, and two Nokia SR Linux core routers between them, each PE linked to both. IS-IS runs underneath, each PE has an SRv6 micro-SID locator, and one customer L3VPN (VRF CUST-A) runs over SRv6 between the two sites with a Linux host at each end. The SR Linux image has no SRv6, so the two core routers carry the SRv6 traffic as plain IPv6, the transit role SRv6 allows.

![PC-A links to PE1 (Cisco XRd, locator fcbb:bb00:1::/48) in VRF CUST-A. PE1 links to C1 (Nokia SR Linux, primary, metric 10) and C2 (Nokia SR Linux, backup, metric 20). C1 and C2 both link to PE2 (Juniper vJunos, locator fcbb:bb00:2::/48), and PC-B links to PE2 in VRF CUST-A](topology.png)

| Item | Value |
|---|---|
| Core links | PE1 to C1 2001:db8:1:11::/64 and 10.1.11.0/31, PE1 to C2 2001:db8:1:12::/64 and 10.1.12.0/31, PE2 to C1 2001:db8:2:11::/64 and 10.2.11.0/31, PE2 to C2 2001:db8:2:12::/64 and 10.2.12.0/31 |
| IS-IS | level 2, wide metrics, single topology, primary links metric 10 (to C1), backup links metric 20 (to C2) |
| Loopbacks | PE1 2001:db8:ffff::1 and 10.255.0.1, PE2 2001:db8:ffff::2 and 10.255.0.2 |
| SRv6 | micro-SID block fcbb:bb00::/32, locator fcbb:bb00:1::/48 on PE1 and fcbb:bb00:2::/48 on PE2. The VPN SIDs (uDT4) are fcbb:bb00:1:e002:: on PE1 and fcbb:bb00:2:e000:: on PE2 in the run |
| VPN | iBGP VPNv4 between the PE loopbacks over IPv6, AS 65000, VRF CUST-A, route target 65000:100 |
| Sites | PC-A 192.168.1.10/24 behind PE1 (gateway 192.168.1.1), PC-B 192.168.2.10/24 behind PE2 (gateway 192.168.2.1) |

## Run it

```bash
sudo containerlab deploy -t srv6-core.clab.yml
```

Every router loads its startup config at deploy, and the two hosts get their addresses and routes from the `exec` lines. vJunos is a VM inside its container and takes several minutes before it forwards: the VPN comes up once it has booted.

## Check it

```bash
# the Nokia core: IS-IS up, the PE locators as plain IPv6 routes, no SRv6 on the image
docker exec clab-srv6-core-C1 sr_cli 'show network-instance default protocols isis adjacency'
docker exec clab-srv6-core-C1 sr_cli 'show network-instance default route-table ipv6-unicast prefix fcbb:bb00:1::/48'
docker exec clab-srv6-core-C1 sr_cli 'info from state system features | grep -c -i srv6'

# site A to site B over the VPN
docker exec clab-srv6-core-PC-A ping -c 5 192.168.2.10
docker exec clab-srv6-core-PC-A traceroute -n 192.168.2.10
```

On PE1 (over SSH): `show isis adjacency`, `show segment-routing srv6 sid`, `show cef vrf CUST-A 192.168.2.0/24` (the SID list toward PE2). On PE2: `show bgp summary`, `show route table CUST-A.inet.0` (site A's route with PE1's SRv6 SID). The traceroute shows three hops: the core is hidden inside SRv6.

## The failure test

Start a ping that runs five times a second on PC-A, then shut the primary link on both ends:

```bash
docker exec clab-srv6-core-PC-A ping -D -i 0.2 192.168.2.10
```

On PE1: `configure`, `interface GigabitEthernet0/0/0/0 shutdown`, `commit`, `end`. On C1: `enter candidate`, `set / interface ethernet-1/1 admin-state disable`, `commit now`. An XRd admin shut does not drop the carrier on the far side, so both ends go down together. The longest gap in the ping replies is the outage, and PE1's `show route ipv6 fcbb:bb00:2::/48` moves to GigabitEthernet0/0/0/1 (C2). Unshut both ends to restore it.

Three details that stop this lab when it is built by hand. XR runs IS-IS IPv6 as multi-topology by default and SR Linux as single topology, so PE1 carries `single-topology` or no adjacency forms. Junos refuses `block-length` next to `micro-sid` on a locator: the block is named instead. For the VPNv4 routes over the IPv6 session, PE2 carries `extended-nexthop`, `rfc8950-compliant`, `resolution preserve-nexthop-hierarchy` and `forwarding-table srv6-chain-merge`.

Set your own password where the Cisco config reads `<set-a-password>` before you deploy: the XRd startup config carries its login. The Juniper and Nokia nodes keep containerlab's default login for their kind. You bring the Cisco XRd and Juniper vJunos images yourself: the [Cisco](../../cisco/README.md) and [Juniper](../../juniper/README.md) READMEs say where to get them. Nokia SR Linux and the network-multitool hosts are public images.

## Tested on

The recorded NetPilot run on 2026-11-28: Cisco XRd control plane 26.2.1, Juniper vJunos router 26.2R1.7, Nokia SR Linux 25.10.1 and network-multitool (the `latest` tag that day).

- IS-IS up on every core link, both locators learned across vendors, the VPN 10/10 each way between the sites
- The primary link PE1 to C1 shut on both ends with a ping running: the VPN moved to the backup path through C2 in 0.61 s (2 of 167 probes at 5 a second), with the same SRv6 SIDs
- The saved startup files redeployed with no hand fixes: all checks passed again and the primary path came back on C1

Changes from the run, for portability: the lab is renamed from `srv6-core-01` to `srv6-core`, the fixed management subnet and addresses are dropped (containerlab picks its default), the startup-config paths point at `configs/` (file names kept as the run deployed them), and the lab password in the Cisco config is replaced by a placeholder. The run deployed the original files: these portability edits were not redeployed as a package.

## Build it from one prompt

[The prompt](https://github.com/netpilot-labs/example-prompts/blob/main/multi-vendor/srv6-core-design-check.md) states this design in plain words, builds it in [NetPilot](https://www.netpilot.io), checks it on each router and fails the primary core link.

## Tutorial

[Prove an SRv6 core design before you build it](https://www.netpilot.io/blog/srv6-core-design-before-you-build) · [watch](https://www.youtube.com/watch?v=DK4G5aHJ-54)
