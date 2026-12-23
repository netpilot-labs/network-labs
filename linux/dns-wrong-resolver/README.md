# It's always DNS: prove it in three commands

A small all-Linux lab with one fault. The client reaches the web server by its IP address, but `curl http://web.lab` fails. Three commands from the client prove the problem is DNS and show which part of DNS: the client asks a resolver where nothing listens. The network and its addresses are made up, and the fault is planted on purpose.

![CLIENT (Linux host) eth1, WEB (Linux server, nginx) eth1 and DNS (Linux server, dnsmasq) eth1 on BR (Linux bridge br0) eth1, eth2 and eth3, one LAN 10.0.0.0/24. CLIENT's resolv.conf points at 10.0.0.54, where nothing listens](topology.png)

| Node | Interface | IPv4 | Role |
|---|---|---|---|
| BR | eth1, eth2, eth3 | | Linux bridge br0, the LAN |
| CLIENT | eth1 (to BR eth1) | 10.0.0.10/24 | client, `/etc/resolv.conf`: `search lab`, `nameserver 10.0.0.54` |
| WEB | eth1 (to BR eth2) | 10.0.0.80/24 | nginx, serves `hello from web` |
| DNS | eth1 (to BR eth3) | 10.0.0.53/24 | dnsmasq, the server for the `lab` domain: `web.lab` is 10.0.0.80 |

## What it teaches

When a name fails and the address works, the network is fine and DNS is not. Three commands tell you which part: `ping` the address, `dig` the name through the configured resolver, then `dig` the name at the server you expect to answer.

## Image

One free, public image, pulled on deploy: `ghcr.io/srl-labs/network-multitool` on every node. It ships nginx, dnsmasq, dig, curl and ping, so there is nothing to install or build.

## Run it

```bash
git clone https://github.com/netpilot-labs/network-labs
cd network-labs/linux/dns-wrong-resolver
sudo containerlab deploy -t dns-wrong-resolver.clab.yml
```

Remove it when you are done:

```bash
sudo containerlab destroy -t dns-wrong-resolver.clab.yml --cleanup
```

## Run it in NetPilot

No Linux host? [The prompt](https://github.com/netpilot-labs/example-prompts/blob/main/troubleshooting/dns-fails-ping-works-wrong-resolver.md) builds the same lab in [NetPilot](https://www.netpilot.io) on this free image, deploys it and shows you the symptom without fixing anything.

## The challenge

From CLIENT, `curl http://web.lab` fails. Find out why before you read on.

## The three commands

Open a shell on the client (`docker exec -it clab-dns-wrong-resolver-CLIENT sh`) and run:

```bash
ping -c 2 10.0.0.80                       # 1. the network: the web server answers by IP
dig +short +tries=1 +timeout=2 web.lab    # 2. the configured resolver: does it answer?
dig +short @10.0.0.53 web.lab             # 3. the DNS server itself: does it know the name?
```

What the recorded run showed:

```
$ ping -c 2 10.0.0.80
2 packets transmitted, 2 received, 0% packet loss
$ curl http://web.lab
curl: (6) Could not resolve host: web.lab
$ dig +short +tries=1 +timeout=2 web.lab
;; communications error to 10.0.0.54#53: timed out
;; no servers could be reached
$ dig +short @10.0.0.53 web.lab
10.0.0.80
```

<details>
<summary>The answer and the fix (open it once you have a theory)</summary>

The network works: ping to 10.0.0.80 gets 2 of 2. The DNS server works: asked directly, 10.0.0.53 answers `web.lab` with 10.0.0.80. What fails is the client's resolver setting. `/etc/resolv.conf` sends every query to 10.0.0.54, and nothing listens there, so every lookup times out. The second `dig` names the address it tried in its error.

The fix, on CLIENT:

```bash
echo 'nameserver 10.0.0.53' > /etc/resolv.conf
curl http://web.lab
```

After it, `curl http://web.lab` answers `hello from web`.

The rule to take away: when a name fails and its address works, stop testing the network. Ask the configured resolver, then ask the server you expect, and compare.

</details>

## Tested on

The recorded NetPilot run on 2026-12-20 on containerlab, with network-multitool (the `latest` tag that day, dnsmasq 2.92).

- Before the fix: ping 10.0.0.80 2 of 2, `curl http://web.lab` `Could not resolve host`, `dig web.lab` timed out on 10.0.0.54, `dig @10.0.0.53 web.lab` answered 10.0.0.80
- After the fix: `curl http://web.lab` answered `hello from web`

One change made during the run: dnsmasq got `--local=/lab/`. Without it dnsmasq answered the AAAA (IPv6) query for `web.lab` with REFUSED, and on that run curl on the client's musl resolver still failed after the fix. With it, dnsmasq answers every `lab` name itself, so the AAAA query gets an empty answer and curl goes on with the IPv4 address. A later re-check on plain Docker with the same image saw the same REFUSED but a working curl, so keep the flag either way. This package was not redeployed as a whole.

## Video

[Watch the three commands](https://www.youtube.com/shorts/k5j6m6F80t8)
