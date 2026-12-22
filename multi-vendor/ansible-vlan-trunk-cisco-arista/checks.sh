#!/bin/sh
# Four pings, both VLANs in both directions. Run it before the playbook, after it, and after the fixed one.
L=clab-ansible-vlan-trunk
for pair in "PC10A 10.10.10.12" "PC10B 10.10.10.11" "PC20A 10.10.20.12" "PC20B 10.10.20.11"; do
  set -- $pair
  r=$(docker exec "$L-$1" ping -c 5 -W 1 -i 0.2 "$2" 2>&1 | grep 'packets transmitted')
  echo "$1 -> $2 : $r"
done
