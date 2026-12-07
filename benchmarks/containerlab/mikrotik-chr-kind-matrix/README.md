# Test matrix for the `mikrotik_chr` containerlab kind

The scripts that produced the test evidence in the containerlab PR for the `mikrotik_chr` kind. Each check
prints one `PASS` or `FAIL` line.

| Script | What it covers |
|--------|----------------|
| `A.sh` | Two routers and a Linux host: transparent management (the containerlab IPv4/IPv6 on `ether1`, SSH over both, no address left on the container), services on the mgmt IP, no router advertisement making RouterOS a default router, serial console, `etherN` aliases, sparse links, data plane, LLDP, MTU, a lab default route next to management, healthcheck |
| `B.sh` | Custom credentials with a space, `#`, `@` and `/` in the password, a rejected startup config, a config that disables SSH |
| `C.sh` | OSPF across three routers, a link on `ether13`, `destroy --cleanup` |
| `D.sh` | `containerlab restart --node` (management left in place), an in-router reboot, `docker restart`, a restart with a new management IP (re-applied to `ether1`) |
| `E.sh` | `containerlab save`, then a fresh deployment from the saved files |
| `F.sh` | A `wait-for: healthy` stage dependency, `MEM` and `CPUS` |
| `G.sh` | `containerlab save` on a `mikrotik_ros` node (standalone mode, `pub-example/`: this repo's example lab and launcher) through the shared SSH export |

## Running it

On a Linux host with Docker, `sshpass`, `nc` and `curl`, with a containerlab binary built from the PR branch at
`~/clab` and this directory at `~/m`:

```bash
bash ~/m/run.sh         # everything, plus RouterOS 7.23.8 and 7.25rc2
bash ~/m/run-small.sh   # A, D, B, E
```

## More than 29 interfaces (containerlab PR #3521)

Run against the head of srl-labs/containerlab#3521 (`c46227a6`), with `run-pr.sh` running `H.sh`, `I.sh` and then the
full matrix above.

| Script | What it covers |
|--------|----------------|
| `H.sh` | `ether33` behind the second PCI bridge: interface count, MAC scheme, traffic over `ether2` and `ether33`, transparent management, `containerlab restart --node` keeping names, MACs and traffic |
| `I.sh` | The amd64 limit: `ether256` deploys and passes traffic, `ether257` is refused with no container left behind |
| `J.sh` | One node at a time with its highest link on `ether64`, `ether128`, `ether192`, `ether230` and `ether250`: health, RouterOS interface count, traffic on the highest interface |
| `K.sh` | Which `etherN` interfaces RouterOS is missing at `ether64` and `ether128`, and `ether192` with a 15 minute boot budget |

## Neighbor discovery on management (containerlab PR #3546)

Run against the head of srl-labs/containerlab#3546 (`0f3f9b8d`) with `run-3546.sh`, a containerlab binary built from
the PR at `~/clab` and one built from `main` at `~/clab-main`.

| Script | What it covers |
|--------|----------------|
| `N.sh` | `N.sh main` is the control (r1 lists r2 on `ether1` through management). `N.sh` with the PR: nothing discovered on `ether1`, r2 still seen on `ether2`, the `clab-discovery` policy and its lists created once, `containerlab restart --node`, save then clean redeploy with the default policy and with `static` opted back in. |
| `X.sh` | Save on a newer RouterOS (`NEW`, default 7.26beta4), deploy the saved files on an older one (`OLD`, default 7.23.8): `X.sh main` or `X.sh` for the PR |

## Keymat placeholder (containerlab PR #3545)

Run against the head of srl-labs/containerlab#3545 (`8c69562d`) with `run-3545.sh`.

| Script | What it covers |
|--------|----------------|
| `Y.sh` | `Y.sh main` is the control, `Y.sh` runs the PR: repeated exports, `containerlab save`, then an import on a fresh router. |
| `Y2.sh` | When the placeholder appears on `main` with no keymat command: six exports from the moment the node is healthy, then one save right at healthy |

## Management VRF (containerlab PR #3547)

Run against the head of srl-labs/containerlab#3547 (`77d24e9d`) with `run-3547.sh`. `run-3547-combined.sh` runs a merge of #3545, #3546 and #3547. `run-3547-fix.sh` runs the same merge with the narrower export command proposed on the PR. Each needs that binary at `~/clab`, and `V.sh main` and `W.sh` also need `~/clab-main`.

| Script | What it covers |
|--------|----------------|
| `V.sh` | `ether1` and the services in VRF `mgmt`, v4 and v6 default routes, SSH over IPv6 next to a lab default route, REST from an off-subnet client, SNMP v2c, data plane, service overrides through `containerlab restart --node` and save then redeploy, a user VRF on `ether3`, one SNMP community after redeploy. `V.sh main` prints the control lines. |
| `W.sh` | A node deployed by `main`, then restarted by the PR binary |

## Reruns on the fixed heads (containerlab PRs #3545, #3546, #3547)

Run against `25f012a8`, `20aff103` and `6f21c797`, each on its own and as a merge of all three. Rerun on `7ef6c87ef` (#3545) and `9380cce5e` (#3546), each on its own and merged on main after #3547 went in. `r-3545.sh`, `r-3546.sh`, `r-3547.sh` and `r-combo.sh` each run one build, with its binary at `~/clab` and its source archive at `~/full.tgz`.

| Script | What it covers |
|--------|----------------|
| `X.sh` | `SAVES=2` saves twice before the deploy on the older version |
| `Z.sh` | Merged build: service VRFs set to `main` and to a custom VRF, a disabled service, SNMP in `main`, one custom community, discovery on `static` and on a custom list, through two saves, a deploy on `OLD`, and another save and redeploy there |
| `rb.sh` | The PR's own Robot suite on 7.24.5, 7.25 to 7.23.8 and 7.26beta4 to 7.23.8, then its Go unit tests as a normal user, since `TestDefaultNodeRestoreEndpointsOwnership` cannot pass as root |
| `m-all.sh` | The matrix A to F, sourced by the run scripts |

Three checks in `A.sh` and `D.sh` predate the native VRF in #3547 and fail on all of those builds: tcp 21, the 1050s healthcheck start period and the routing-rule count after `restart --node`.

## Reboots from inside RouterOS (containerlab PR #3568)

Run against the heads of srl-labs/containerlab#3568 (`5e58d57c`, then `94a2fcbf`) with `run-3568.sh rest` on one host
and `run-3568.sh ssh` on another, the PR binary at `~/clab`. `LABEL` names the build in each `RES` line.

| Script | What it covers |
|--------|----------------|
| `R.sh` | Two routers linked on their highest `etherN`, each deploy rebooted from inside RouterOS (REST `/system/reboot` or `/system reboot` over SSH with `y` on stdin). After each reboot, at +30 s and +150 s: RouterOS interface count, the missing `etherN`, a ping out of `etherN`, container health, and how many times the launcher logged its reboot check, a re-plug and a failed check, so a line shows the new path ran, not only the end state |
| `run-3568.sh` | `R.sh` at 26, 29 and 33 interfaces, 2 deploys with 3 reboots each, then `ALLDONE` |

## LACP and port speeds (containerlab PR #3636)

Run against the heads of srl-labs/containerlab#3636 (`af5828c9`, `9b379435`, `5646b9a4`, then `ccf5be6a`) and its merge base on main (`7230048b`), each binary at
`~/clab` on its own host, with `run-3636.sh pr` or `run-3636.sh main`, or split over hosts with `run-3636b.sh <label> a|b|c|n|v`
(`n` loads `br_netfilter` first, `v` runs `v6tx.sh`). For `ccf5be6a`, `run-3636c.sh <label> a|b|n|v [tag] [0|1] [runs]` splits the same parts, with `v` on one RouterOS version per host, `br_netfilter` loaded or not. `prep.sh` loads the `bonding` module and builds
`bondpeer:1` (Alpine with iproute2) for the Linux peer.

| Script | What it covers |
|--------|----------------|
| `lacp.sh` | `L/`: CHR `c1` bonds `ether2`+`ether3` in 802.3ad with a Linux `bond0` and `ether4`+`ether5` with CHR `c2`. Per run: a fresh deploy, one Linux member down and back up, `containerlab restart --node c1`, a reboot from inside RouterOS (REST), then `docker restart c1`. Each `RES` line: members collecting and distributing with a partner on every bond (`lacp.py` reads `monitor-slaves` and `/proc/net/bonding/bond0`), the LACP keys, rate and duplex on `ether2`..`ether5`, pings over both bonds, how many data bridge ports read `group_fwd_mask` `0x4` and `learning` `0` (and `br0`'s ports `learning`), and the launcher's `data NIC speeds` and `could not enable LACP` and `could not turn MAC learning off` line counts. Since `5646b9a4` a run also deletes `c1` `eth4` and makes it again (`containerlab tools veth create`), and every line ends with the data bridge settings as counts: bridge `group_fwd_mask` `0xfff8`, `multicast_snooping` `0`, `disable_ipv6` `1` on `brN`, `tapN` and `ethN`, the `default` `disable_ipv6`, the three `bridge-nf-call-*` (when `br_netfilter` is loaded), IPv6 addresses and IPv6 packets sent on the data devices (`/proc/net/dev_snmp6`), non-permanent FDB entries on the data bridges, LLDP neighbors between the CHRs, IPv6 link-local pings and the launcher's `could not` and `attached` lines. `CHR_TAG` picks the RouterOS version, `BRNF=1` loads `br_netfilter` |
| `v6tx.sh` | `L/`: which CHR data devices (`brN`, `tapN`, `ethN`) send IPv6 of their own after a fresh deploy and after `containerlab restart --node c1`: each device with a nonzero `Ip6OutRequests` in `/proc/net/dev_snmp6`, with its DAD solicitations, MLDv2 reports and router solicitations. Since `ccf5be6a` each line also carries `early=` (the first `docker exec` into `c1` during the deploy: the `default` `disable_ipv6`, the data `ethN` present and the launcher's log line count, an observation of order only) and `mgmt=` per CHR (the runtime sysctl in `docker inspect`, `disable_ipv6` on `eth0` and `br0`, the containerlab IPv6 in the launcher's management line and on `ether1`, SSH over it, and host pings `p4`/`p6`, which read `0/3` on a host without `ping`, as on our bench image). `BRNF=1` loads `br_netfilter` first |
| `speeds.sh` | `P/`: `port-speeds` on the kind, a group, a node that replaces the group list, a node with `[]`: the rate RouterOS reports on each port next to QEMU's `-device` speed and the launcher's line. Then five invalid inputs: the error and no container left |
| `replug.sh`, `replug2.sh` | `Q/`: 32 data NICs (the layout where the launcher re-plugs NICs RouterOS missed), a bond on `ether32`+`ether33` at 25G, and in `replug2.sh` `ether26` at 2.5G. After each reboot from inside RouterOS: the re-plug count, the rate on those ports and LACP |
| `ad.sh` | `A.sh` and `D.sh` above on the same build, to compare a non-LACP lab between the PR and main |

## Link state follows the cable (containerlab PR #3671)

Run against the head of srl-labs/containerlab#3671 (`79864c85`) and its merge base on main (`efeb508b`) with
`run-3671.sh <label> <tag> <runs> <deploys> <reboots>`, one build and one RouterOS version per host, the binary at
`~/clab`. Each `RES` line gives the RouterOS `running` flag as `<seconds after the action>,held` (re-read 5 s later)
or `never(<flag>)`, read over REST every 0.1 s (bash integer milliseconds: the bench image has no `bc`), and the launcher's own `RouterOS etherN link up|down` line counts, so a
clean line shows the new path ran.

| Script | What it covers |
|--------|----------------|
| `link.sh` | `T/t.clab.yml`: r1 `ether2`-r2 `ether2`, r1 `ether3`-a Linux host, r1 `ether5`-r2 `ether3` (r1 `ether4` a gap). Per run, a fresh deploy (running interfaces on both routers, pings, the launcher's CPU over 60 s without QEMU's), `ip link set eth1 down`/`up` in r1 and in r2, the Linux peer down/up, `containerlab stop`/`start --node r2`, `containerlab restart --node r2` (r1's flag sampled every 0.5 s through it), a reboot from inside r1 (REST) while its Linux peer is down, then `docker restart r2` |
| `linkr.sh` | `T/tr.clab.yml`: 32 data NICs (the PCI-bridge layout where the launcher re-plugs NICs RouterOS missed), r1-r2 on `ether2` and `ether33`. r1's `eth32` set down, r2 rebooted from inside RouterOS: after each reboot r2's `ether33` must stay down, with the re-plug count. Then `eth32` up and the link must follow |
| `linklib.sh` | The helpers: the REST `running` read, the timed wait (`wait_states`: every interface of one action from one timestamp), the RouterOS version the node reports, the launcher line counts, the CPU read from the container's cgroup |

The first PR runs (`results-3671/3671-pr-a.log`, `3671-pr-b.log`) have two flaws. `sudo` dropped `CHR_TAG`, so the
host labelled 7.26beta7 ran 7.24.5, and the second interface of a two-interface check was timed from a late start.
`lib.sh` now passes `CHR_TAG` through `sudo` and each `fresh` line prints the version the router reports. The
`*-rerun.log` files are the same head on the fixed harness and replace them.

## Management VRF named `clab-mgmt` (containerlab PR #3668)

Run against the head of srl-labs/containerlab#3668 (`09cbfa6b`) with `run-3668.sh <label> <tag> <runs>`, one RouterOS
version per host, the PR binary at `~/clab` and its merge base on main (`efeb508b`) at `~/clab-main`. Results in
`results-3668/`.

| Script | What it covers |
|--------|----------------|
| `vrf.sh` | `U/`: r1 `ether2`-r2 `ether2`. A startup config that names its own interface list and VRF `mgmt`, on main and on the PR. On the PR: the fresh management state, `containerlab restart --node`, a reboot from inside RouterOS, `docker restart`, save then a clean redeploy from the saved files. Then files saved by main deployed by the PR as saved and with `vrf=mgmt` rewritten to `vrf=clab-mgmt`, and a node deployed by main restarted by the PR binary |
| `sshburst.sh` | The control for refused SSH logins in `vrf.sh` lines: 40 back-to-back logins then `containerlab save`, 3 rounds per build and version. Main and the PR refuse alike, so a `Permissiondenied` value or a `saved=1/2` after a burst of reads is the harness, not the build |

In `vrf.sh` lines a value that reads `Permissiondenied,pleasetryagain.` or is empty is such a refused login. The
`api` override before `restart --node` was not confirmed applied for that reason, so that line does not show an override kept.
