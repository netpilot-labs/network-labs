# vJunos 26.2R1.7 packaged with boxen: boot runs

Question from vrnetlab issue 584: does a vJunos image built with [boxen](https://boxen.containerlab.dev/) restart forever on a slow Junos 26.2 boot?

It does not: every container had one VM start. On this host, 7 of 14 nodes stopped for another reason. The login prompt can appear before Junos management is ready, `cli` then asks `Retry connection attempts ?`, and the stock profile has no step that answers it. With `yes` answered, 9 of 9 nodes turned healthy.

| Node | Boxen `dd3f50f6` | Healthy after | With the retry step | Healthy after |
|---|---|---|---|---|
| vJunos-router | 4/7 | 841 to 997 s | 6/6 | 905 to 1093 s |
| vJunos-switch | 3/7 | 1111 to 1213 s | 3/3 | 1182 to 1234 s |

Host: Google Cloud `n2-standard-8` (Intel, nested KVM), Ubuntu 24.04, containerlab 0.83.0, 2026-12-16.

| File | What it is |
|---|---|
| `baseline.sh <switch\|router>` | packages the disk with boxen, then boots three single nodes and two linked pairs |
| `retry.sh <switch\|router>` | waits for `baseline.sh`, swaps in the changed profile, boots pairs and single nodes |
| `retry-router.yaml`, `retry-switch.yaml` | boxen's profiles (MIT) with the retry step in `run.process` |
| `results/` | output of both scripts. `RES` lines are the stock profile, `FIX` lines the changed one |

Run both as root. They expect the boxen checkout in `/opt/boxen`, your own vJunos qcow2 in `/opt/in`, the changed profiles in `/tmp`, output in `/opt/run.log` and `/opt/run2.log`, and Docker, containerlab, make and sshpass installed. The switch log of `retry.sh` ends after its first single node: we stopped the host there.

The first ping in each stock `pair` run is not a result: it was sent 45 s after the address was set, before the forwarding card was online. `retry.sh` polls for up to 15 minutes instead.

`PING after_healthy_s` counts from the last node turning healthy. The values in `results/` are lower bounds: that run left out the time spent reading logs and setting addresses, which the script now includes.
