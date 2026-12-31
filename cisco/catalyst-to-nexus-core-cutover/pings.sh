#!/bin/sh
# Three pings, five probes a second, that keep running through the move.
#   ./pings.sh start    start them
#   ./pings.sh stop     stop them and print what was lost
L=clab-catalyst-to-nexus-core
case "$1" in
  start)
    docker exec -d "$L-USER1" sh -c 'ping -i 0.2 10.20.20.10 > /tmp/user1-srv1.log 2>&1'
    docker exec -d "$L-USER1" sh -c 'ping -i 0.2 172.16.50.10 > /tmp/user1-wan.log 2>&1'
    docker exec -d "$L-SRV1" sh -c 'ping -i 0.2 172.16.50.10 > /tmp/srv1-wan.log 2>&1'
    ;;
  stop)
    docker exec "$L-USER1" pkill -INT ping
    docker exec "$L-SRV1" pkill -INT ping
    sleep 1
    for f in "USER1 user1-srv1" "USER1 user1-wan" "SRV1 srv1-wan"; do
      set -- $f
      echo "$2: $(docker exec "$L-$1" grep 'packets transmitted' "/tmp/$2.log")"
    done
    ;;
  *) echo "usage: pings.sh start|stop"; exit 2 ;;
esac
