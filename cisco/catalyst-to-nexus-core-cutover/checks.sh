#!/bin/sh
# Four pings and the first hop from each side. Run it before the move, after it, and after the way back.
L=clab-catalyst-to-nexus-core
for pair in "USER1 10.20.20.10" "SRV1 10.10.10.10" "USER1 172.16.50.10" "SRV1 172.16.50.10"; do
  set -- $pair
  r=$(docker exec "$L-$1" ping -c 20 -i 0.2 -W 1 "$2" 2>&1 | grep 'packets transmitted')
  echo "$1 -> $2 : $r"
done
for h in USER1 SRV1; do
  echo "$h first hop to WANHOST: $(docker exec "$L-$h" traceroute -n -w 1 -q 1 -m 1 172.16.50.10 | tail -1)"
done
