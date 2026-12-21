# FRR labs for containerlab

Labs built on FRR alone, FRR's routers with Linux hosts and tools beside them. FRR also runs in several multi-vendor labs: [ebgp-three-as-arista-nokia-frr](../multi-vendor/ebgp-three-as-arista-nokia-frr), [dual-isp-bgp-edge-cisco-juniper](../multi-vendor/dual-isp-bgp-edge-cisco-juniper) and [ipv6-dual-stack-filter-srl-frr](../multi-vendor/ipv6-dual-stack-filter-srl-frr).

| Lab | What it builds | Tutorial |
|---|---|---|
| [rpki-outage-rov-policy](rpki-outage-rov-policy) | The RPKI outage of 18 November 2026 on an FRR edge: route origin validation against a StayRTR cache, a hijack /25 that comes back when the RIPE ROAs disappear, the strict policy that drops the customer instead, and a backup cache | [RPKI outage: when Invalid BGP routes came back](https://www.netpilot.io/blog/rpki-outage-invalid-routes-came-back?utm_source=github&utm_medium=organic&utm_campaign=2026-12-news-rpki-outage) |

## Requirements

- containerlab 0.83 or later, for the `frr` kind
- A Linux host with Docker. No KVM needed: FRR is a plain container.

## The image

`ghcr.io/netpilot-labs/frr:containerlab-10.7.1-np3` is FRR's containerlab image for 10.7.1 with tcpdump, iperf3, iptables and nftables added. It is free and public and pulls on deploy. The `frr` kind writes FRR's `daemons` file itself and boots each node's startup config as its `frr.conf`.
