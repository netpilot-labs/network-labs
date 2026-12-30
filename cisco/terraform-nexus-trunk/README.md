# Test a Terraform change on Cisco Nexus: "0 to destroy" and two VLANs gone

Two Nexus 9000v switches with one trunk between them, and a Terraform change that adds VLAN 30 to that trunk. The plan reads `Plan: 1 to add, 0 to change, 0 to destroy`. The apply succeeds in a second and every ping across the trunk stops. The original change, the fixed one and the checks are here.

![LEAF1 and LEAF2 (Cisco Nexus 9000v) joined by one trunk that allows VLANs 10 and 20. H10A (10.10.10.11) and H20A (10.10.20.11) hang off LEAF1, H10B (10.10.10.12) and H20B (10.10.20.12) off LEAF2. Terraform changes LEAF1](topology.png)

| Item | Value |
|---|---|
| Trunk | LEAF1 Eth1/1 to LEAF2 Eth1/1, `switchport trunk allowed vlan 10,20` |
| VLAN 10 | 10.10.10.0/24, H10A .11 on LEAF1 Eth1/2, H10B .12 on LEAF2 Eth1/2 |
| VLAN 20 | 10.10.20.0/24, H20A .11 on LEAF1 Eth1/3, H20B .12 on LEAF2 Eth1/3 |
| Terraform | `CiscoDevNet/nxos` 0.24.1 to LEAF1 over NX-API (`feature nxapi`) |

## Run it

```bash
git clone https://github.com/netpilot-labs/network-labs
cd network-labs/cisco/terraform-nexus-trunk
sudo containerlab deploy -t terraform-nexus-trunk.clab.yml
```

Each Nexus 9000v is a VM inside its container and takes a few minutes to boot. Wait until `docker logs clab-terraform-nexus-trunk-LEAF1` shows `Startup complete` on both switches.

```bash
export NXOS_URL=https://clab-terraform-nexus-trunk-LEAF1
export NXOS_USERNAME=<the lab login user>
export NXOS_PASSWORD=<the lab login password>
```

The switches keep containerlab's default login for their kind.

## The test, step by step

Run it from the machine that hosts the lab, with [Terraform installed](https://developer.hashicorp.com/terraform/install).

Save the starting config on LEAF1 first:

```
LEAF1# checkpoint BEFORE-TERRAFORM
```

```bash
./checks.sh                                   # both VLANs answer
cd terraform/original
terraform init
terraform plan                                # 1 to add, 0 to change, 0 to destroy
terraform apply
../../checks.sh                               # nothing answers
```

Put LEAF1 back, then apply the fixed one from an empty state:

```
LEAF1# rollback running-config checkpoint BEFORE-TERRAFORM
```

```bash
cd ../fixed
terraform init
terraform apply
../../checks.sh                               # both VLANs answer
terraform plan                                # No changes
```

On LEAF1, `show interface Ethernet1/1 switchport` shows the allowed list at each step.

## What goes wrong, and why the plan is quiet

`trunk_vlans` is the whole allowed list. `"30"` means VLAN 30 only, so NX-OS drops 10 and 20.

Terraform compares your code with its state. It has never managed this port, so the state is empty and the plan shows a create: every line has a `+`, and `10,20` is nowhere on the screen. "0 to destroy" counts Terraform's own objects, not what is already configured on the switch.

The fixed change writes the full list, `"10,20,30"`. A plan after it says `No changes`.

VLAN 30 is not created on LEAF1 by this resource. The trunk allows it, and the VLAN itself still has to be added on both switches.

## Tested on

The recorded NetPilot run on 2026-12-21: Cisco Nexus 9000v, NX-OS 10.3(10), Terraform 1.17.3 with the CiscoDevNet/nxos provider 0.24.1, and network-multitool (the `latest` tag that day).

| Check | Before | After the original change | After the rollback | After the fixed change |
|---|---|---|---|---|
| VLAN 10 ping | 5 of 5 | 0 of 5 | 5 of 5 | 5 of 5 |
| VLAN 20 ping | 5 of 5 | 0 of 5 | 5 of 5 | 5 of 5 |
| LEAF1 Eth1/1 allows | 10,20 | 30 | 10,20 | 10,20,30 |
| Plan summary | | 1 to add, 0 to change, 0 to destroy | | then "No changes" |

Changes from the run, for portability: the lab is renamed from `tf-nxos-trunk-01` to `terraform-nexus-trunk` and the fixed management subnet is dropped. The published files were then deployed on 2026-12-22 with no edits, and the pings and plans matched this table.

## Get the image

You bring the Nexus 9000v image yourself: it is Cisco's software, under Cisco's license. Download the Nexus 9000v qcow2 for NX-OS 10.3(10) from your Cisco account and build the container with [vrnetlab](https://github.com/srl-labs/vrnetlab) in `vrnetlab/cisco/n9kv`: its README has the steps. For another tag, change the `image` line under `kinds`. Cisco states about 10 GB of memory for each Nexus 9000v.

## Build it from one prompt

[The prompt](https://github.com/netpilot-labs/example-prompts/blob/main/change-validation/terraform-nexus-trunk-test.md) describes this network and the Terraform resource in plain words, builds it in [NetPilot](https://www.netpilot.io) and runs all five steps. The full run is in [Terraform on Cisco Nexus: test the plan on a lab](https://www.netpilot.io/blog/test-terraform-network-changes?utm_source=github&utm_medium=organic&utm_campaign=2026-12-test-automation-before-production) · [watch the run from 2:42](https://www.youtube.com/watch?v=QhnODqxJXPA&t=162s).
