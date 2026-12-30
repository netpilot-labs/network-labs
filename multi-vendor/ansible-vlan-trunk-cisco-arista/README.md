# Test an Ansible playbook before production: a VLAN change on Cisco IOS trunks

A small campus with a playbook that looks fine and takes two VLANs down. The change request is "add VLAN 30 to both trunks on CORE". The playbook in `ansible/add_vlan30_original.yml` reports `changed=2 failed=0` and every ping between the access switches stops. The fixed playbook, the rollback and the checks are here too, so you can see the failure, undo it and prove the fix.

![CORE (Cisco IOS) has one trunk to ACC1 (Cisco IOS) and one trunk to ACC2 (Arista EOS), both allowing VLANs 10 and 20. PC10A and PC20A hang off ACC1, PC10B and PC20B off ACC2, one host per VLAN on each access switch](topology.png)

| Item | Value |
|---|---|
| CORE | Cisco IOL-L2, Et0/1 trunk to ACC1 Et0/1, Et0/2 trunk to ACC2 Et1 |
| ACC1 | Cisco IOL-L2, PC10A on Et0/2 (VLAN 10), PC20A on Et0/3 (VLAN 20) |
| ACC2 | Arista cEOS, PC10B on Et2 (VLAN 10), PC20B on Et3 (VLAN 20) |
| VLAN 10 | 10.10.10.0/24, PC10A .11, PC10B .12 |
| VLAN 20 | 10.10.20.0/24, PC20A .11, PC20B .12 |
| Trunks at the start | `switchport trunk allowed vlan 10,20` on both |

## Run it

```bash
git clone https://github.com/netpilot-labs/network-labs
cd network-labs/multi-vendor/ansible-vlan-trunk-cisco-arista
sudo containerlab deploy -t ansible-vlan-trunk.clab.yml
```

Set your own password where `configs/ACC2.txt.partial` reads `<set-a-password>` before you deploy: a cEOS startup config replaces containerlab's default one, login included. The two Cisco switches keep containerlab's default login for their kind, and Ansible reads it from `LAB_SSH_PASS`.

Ansible goes in a virtual environment beside the playbooks:

```bash
cd ansible
python3 -m venv venv
./venv/bin/pip install ansible-core paramiko ansible-pylibssh
./venv/bin/ansible-galaxy collection install -p ./collections cisco.ios ansible.netcommon
export LAB_SSH_PASS=<the lab login password>
```

## The test, step by step

```bash
../checks.sh                                                          # 4 of 4 pairs answer
./venv/bin/ansible-playbook add_vlan30_original.yml --check --diff    # "changed", and no diff
./venv/bin/ansible-playbook add_vlan30_original.yml                   # changed=2 failed=0
../checks.sh                                                          # nothing answers
./venv/bin/ansible-playbook rollback_vlan30.yml                       # back to 10,20
../checks.sh                                                          # 4 of 4 again
./venv/bin/ansible-playbook add_vlan30_fixed.yml                      # changed=2
../checks.sh                                                          # 4 of 4, VLAN 30 allowed
./venv/bin/ansible-playbook add_vlan30_fixed.yml                      # changed=0
```

Give spanning tree about 35 seconds after each change before you run the checks. On CORE, `show interfaces trunk` shows the allowed list: `10,20`, then `30`, then `10,20`, then `10,20,30`.

## What goes wrong, and why the dry run is quiet

On Cisco IOS `switchport trunk allowed vlan 30` replaces the list. To extend it the command is `switchport trunk allowed vlan add 30`. The playbook sends the first one, IOS accepts it, and Ansible reports success because the line was sent.

`--check --diff` printed only `changed` in the run. With `-v` it lists the command it would send, and nothing says that 10 and 20 are about to go.

The fixed playbook uses the `cisco.ios.ios_l2_interfaces` module with `state: merged`. It reads the trunk first and sends `switchport trunk allowed vlan add 30`. A second run changes nothing.

One more trap from the run: the first rollback failed. `lines: switchport trunk allowed vlan 10,20` as a plain string is split at the comma and goes out as two lines. Written as a YAML list, it works.

## Tested on

The recorded NetPilot run on 2026-12-21: Cisco IOL-L2 17.12.1, Arista cEOS 4.36.1F, Ansible core 2.22.1 with the cisco.ios collection, and network-multitool (the `latest` tag that day).

| Check | Before | After the original playbook | After the rollback | After the fixed playbook | Second run |
|---|---|---|---|---|---|
| Pings, 4 pairs of 5 | 20 of 20 | 0 of 20 | 20 of 20 | 20 of 20 | 20 of 20 |
| CORE trunks allow | 10,20 | 30 | 10,20 | 10,20,30 | 10,20,30 |
| Ansible recap | | changed=2 failed=0 | changed=2 | changed=2 | changed=0 |

Changes from the run, for portability: the lab is renamed from `ansible-vlan30-test-01` to `ansible-vlan-trunk`, the fixed management subnet is dropped, and the lab password in the Arista config is replaced by a placeholder. The published files were then deployed on 2026-12-22 with only the Arista password set, and the pings and recaps matched this table.

VLAN 30 is added on CORE only. ACC1 and ACC2 still allow 10 and 20, so carrying VLAN 30 traffic end to end needs the same change there.

## Get the images

You bring the Arista cEOS and Cisco IOL images yourself: the [Arista](../../arista/README.md) and [Cisco](../../cisco/README.md) READMEs say where to get them. The network-multitool hosts are public.

## Build it from one prompt

[The prompt](https://github.com/netpilot-labs/example-prompts/blob/main/change-validation/ansible-playbook-vlan-trunk-test.md) describes this network and the playbook in plain words, builds it in [NetPilot](https://www.netpilot.io) and runs all five steps. The full run is in [Test Ansible playbooks on Cisco before production](https://www.netpilot.io/blog/test-ansible-playbook-before-production?utm_source=github&utm_medium=organic&utm_campaign=2026-12-test-automation-before-production) · [watch the run](https://www.youtube.com/watch?v=QhnODqxJXPA).
