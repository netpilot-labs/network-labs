# Azure outage DNS timeouts: a Cisco branch router with one flaky resolver

![Azure outage DNS lab: OFFICE-PC (10.0.10.10) links to BR-RTR, a Cisco IOS branch router (10.0.10.1). BR-RTR links to RESOLVER-1 (10.0.1.53), the only DNS forwarder, which drops about half of its queries, and to RESOLVER-2 (10.0.2.53), which gives the same answers and is unused](topology.png)

During the Azure outage of 14 December 2026, Microsoft says DNS resolvers in West Europe were intermittently unavailable from 10:55 to 16:00 UTC: lookups timed out, though a retry could succeed. This lab shows what that does to a branch office whose router forwards every lookup to one resolver, then times a change that keeps the office working while that resolver is still failing. The network is made up. It recreates the kind of failure, not Microsoft's network.

Build it from one prompt: [the prompt](https://github.com/netpilot-labs/example-prompts/blob/main/change-validation/azure-outage-dns-timeouts.md) builds this lab in [NetPilot](https://www.netpilot.io), breaks the resolver and times the lookups.

## Goals of this lab

1. See a resolver that answers only some of the time turn into lookups that hang for the full timeout
2. Count the failed and slow lookups from the office PC, and the queries the resolver dropped
3. Add a second upstream resolver and a shorter timeout on the Cisco router, with the first resolver still flaky
4. Run the same 20 lookups again and put the before and after numbers in the change ticket

## Devices and addresses

| Node | Interface | Address | Role |
|---|---|---|---|
| BR-RTR | Ethernet0/1, 0/2, 0/3 | 10.0.10.1/24 (office), 10.0.1.1/24 (to resolver 1), 10.0.2.1/24 (to resolver 2) | Cisco IOS branch router, DNS server for the office (`ip dns server`) |
| OFFICE-PC | eth1 | 10.0.10.10/24 | the user, resolver set to 10.0.10.1 |
| RESOLVER-1 | eth1 | 10.0.1.53/24 | the router's only upstream resolver (dnsmasq) |
| RESOLVER-2 | eth1 | 10.0.2.53/24 | the same answers (dnsmasq), unused until the change |

Both resolvers answer every name under `branch.test` with 198.51.100.10. The router starts with `ip name-server 10.0.1.53` only.

## Deploy it

```bash
git clone https://github.com/netpilot-labs/network-labs
cd network-labs/cisco/azure-outage-dns-timeouts
sudo containerlab deploy -t azure-outage-dns-timeouts.clab.yml
```

Cisco IOL is a bring your own image: the [Cisco README](..) says how to get and build it. Set your own login before you share the lab.

Check the baseline first. Every lookup should come back in a few milliseconds:

```bash
docker exec clab-azure-outage-dns-timeouts-OFFICE-PC python3 /root/lookups.py baseline
```

`lookups.py` looks up 20 different names (`<label>-01.branch.test` to `<label>-20.branch.test`), so a cached answer on the router never hides a drop. Each lookup waits 5 seconds and does not retry, and the script prints the time of each one and the total.

## Break the resolver

[fault.txt](fault.txt) adds two firewall rules on RESOLVER-1: one counts DNS queries, the other drops about half of them at random.

```bash
docker exec -it clab-azure-outage-dns-timeouts-RESOLVER-1 sh     # then paste the lines from fault.txt
docker exec clab-azure-outage-dns-timeouts-OFFICE-PC python3 /root/lookups.py before
docker exec clab-azure-outage-dns-timeouts-RESOLVER-1 iptables -L INPUT -v -n
```

Expect some lookups to fail after the full 5 seconds and others to work only after 2 to 4 seconds, while the router retries the flaky resolver. The drops are random, so every run gives a different split.

On BR-RTR (over SSH): `show hosts summary` lists one name server, 10.0.1.53.

## The change

[fix.txt](fix.txt) adds the second resolver and shortens the timeout, with a rollback:

```
ip name-server 10.0.2.53
ip domain timeout 1
```

Leave RESOLVER-1 flaky and run the same test again:

```bash
docker exec clab-azure-outage-dns-timeouts-OFFICE-PC python3 /root/lookups.py after
```

How it works:

- **A second name server gives a lost query somewhere else to go.** The router asks the next server when the first does not answer in time.
- **The timeout sets how long each lost query holds the lookup.** With 1 second, a dropped query costs about a second before the router moves on, well inside the office PC's 5 second wait.
- **The flaky resolver is still in the list.** Lookups that hit it first are still slower than the rest. Taking it out of the list is the next change, once you know which one is unhealthy.

## Tested on

The recorded NetPilot run on 2026-12-20: Cisco IOL 17.12 and network-multitool (the `latest` tag that day).

| | One flaky resolver | After the change, resolver 1 still flaky |
|---|---|---|
| Failed lookups | 6 of 20, each after 5.02 s | 0 of 20 |
| Slow lookups | 3 worked only after 2 to 4 s | slowest 4.02 s |
| Fast lookups | | 16 of 20 in about 15 ms |
| Resolver 1 | dropped 19 of 38 queries | still dropping |

A second pass by hand on the same lab, before: 2 of 20 failed and 7 were slow (2 to 4 s). After: 0 of 20 failed, the slowest at 4.02 s.

Changes from the run, for portability: the router's config is a containerlab startup partial with the run's DNS lines and addresses, `lookups.py` is mounted on OFFICE-PC, the lab and file names are new, and `fault.txt` installs iptables on RESOLVER-1 when the image lacks it. The resolvers and `lookups.py` were re-checked on plain Docker with the same image. This package was not redeployed as a whole.

## Related

- [Azure outage: the Cisco IP SLA ping check that never fails over](../azure-outage-ip-sla), the outage of the day before
- [dns-wrong-resolver](../../linux/dns-wrong-resolver): ping works, the name does not
- [Microsoft: Azure status history](https://azure.status.microsoft/en-us/status/history/)

<!-- PUBLISH STEP (desk#612, stage 8): add these sections here once each is live:
## Video

[Watch the run](https://youtu.be/sFBrvAycwN8)

## Tutorial

[Azure outage: why DNS timed out at the branch](https://www.netpilot.io/blog/azure-outage-dns-timeouts)
-->
