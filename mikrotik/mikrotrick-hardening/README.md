# MikroTrick hardening lab

An edge router set up the way many end up: NAT for the LAN and no firewall rules, so management answers from the WAN. You scan it from outside, audit it, harden it, and prove the result from outside again. No exploit is run, and RouterOS 7.24.5 is past every MikroTrick fix.

![edge (MikroTik CHR) links to out (Linux host, 203.0.113.1) on ether2 and to pc1 (Linux host, 192.168.88.10) on ether3](topology.png)

Tutorial: [MikroTik firewall hardening after MikroTrick](https://www.netpilot.io/blog/mikrotik-firewall-hardening)

## Run it

```bash
sudo containerlab deploy -t mikrotrick-hardening.clab.yml
```

Wait until `edge` reports `healthy` in `sudo containerlab inspect -t mikrotrick-hardening.clab.yml`.

## 1. Scan from outside

```bash
sudo docker exec clab-mikrotrick-hardening-out nmap -Pn -sT -p 21,22,23,80,2000,8291,8728,8729 203.0.113.2
```

Six ports answer `open`: FTP, Telnet, the bandwidth test server, WinBox, the API and API-SSL. SSH and WebFig read `closed`: containerlab's `mikrotik_chr` kind binds them to its management VRF `mgmt` (on `ether1`), so they never listen on the WAN. On a real router with no firewall rules, they would answer too.

## 2. Audit

Log in with `admin` / `admin` (`ssh admin@clab-mikrotrick-hardening-edge`) and read:

```bash
/system resource print
/ip service print
/ip firewall filter print
/user print
/system script print
/system scheduler print
/ip socks print
/ip proxy print
```

## 3. Harden

```bash
scp harden.rsc admin@clab-mikrotrick-hardening-edge:
ssh admin@clab-mikrotrick-hardening-edge "/import harden.rsc"
```

`harden.rsc` keeps management reachable from the LAN only: WinBox stays on the main VRF, open to `192.168.88.0/24` only. It also accepts input from containerlab's management VRF (`in-interface=mgmt`; a rule on `ether1` is invalid there, because the port belongs to that VRF), so your SSH session and any new one survive. On a real router, drop that rule, give SSH and WebFig `available-from=192.168.88.0/24` as well, and replace the default `admin` account.

## 4. Prove it

Run the same scan from `out`: all eight ports read `filtered`. From the LAN, the PC still reaches the outside host and manages the router over WinBox:

```bash
sudo docker exec clab-mikrotrick-hardening-pc1 ping -c 5 203.0.113.1
sudo docker exec clab-mikrotrick-hardening-pc1 nmap -Pn -sT -p 22,80,8291 192.168.88.1
```

Tested on NetPilot (containerlab `mikrotik_chr` kind, management VRF `mgmt`) with RouterOS 7.24.5 on 2026-12-18: 6 ports open and 2 closed before, all 8 filtered after, 5 of 5 pings and HTTP 200 through NAT from the PC, WinBox (8291) open from the LAN, and a new SSH session to the router after the import. SSH (22) and WebFig (80) read `closed` from the LAN: they sit on the management VRF.

## Build it from one prompt

On NetPilot the same lab builds from one prompt in the browser, on real RouterOS with nothing installed: [the prompt](https://github.com/netpilot-labs/example-prompts/blob/main/security/mikrotik-firewall-hardening-mikrotrick.md).
