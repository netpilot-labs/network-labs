#!/bin/sh
# One ping per VLAN across the trunk. Run it before the change, after it, and after the fixed one.
L=clab-terraform-nexus-trunk
for pair in "H10A 10.10.10.12" "H20A 10.10.20.12"; do
  set -- $pair
  r=$(docker exec "$L-$1" ping -c 5 -W 1 "$2" 2>&1 | grep 'packets transmitted')
  echo "$1 -> $2 : $r"
done
