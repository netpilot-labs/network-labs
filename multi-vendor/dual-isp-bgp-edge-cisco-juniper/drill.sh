#!/bin/sh
# drill.sh <run-name>: the silent ISP A failure from the recorded run. 100% loss on both ends of the ISP A circuit while
# the links stay up, a 5-per-second ping from PC1 to SRV, and the gap read from the ping log.
# Run it on the lab host from this folder after the lab is up. Restore ISP A afterwards (last lines of the README).
L=clab-dual-isp-bgp-edge
D=./runs/$1
mkdir -p $D; : > $D/events.txt
docker exec $L-PC1 sh -c 'rm -f /tmp/drill.log; nohup ping -D -i 0.2 198.51.100.10 > /tmp/drill.log 2>&1 &'
sleep 10
echo "CUT_START $(date -u +%FT%T.%N)" >> $D/events.txt
sudo containerlab tools netem set -n $L-EDGE-CSCO -i eth1 --loss 100 >> $D/events.txt 2>&1
sudo containerlab tools netem set -n $L-ISPA -i eth1 --loss 100 >> $D/events.txt 2>&1
CUT=$(date +%s.%N); echo "CUT_DONE $(date -u +%FT%T.%N)" >> $D/events.txt
# recovered once a reply stamped more than 0.6 s after both loss rules are in place has arrived (read from the ping log's own timestamps)
start=$(date +%s)
while [ $(( $(date +%s) - start )) -lt 400 ]; do
  sleep 1
  last=$(docker exec $L-PC1 sh -c "grep 'bytes from' /tmp/drill.log | tail -1" | sed 's/^\[\([0-9.]*\)\].*/\1/')
  if [ -n "$last" ] && awk -v l=$last -v c=$CUT 'BEGIN{exit !(l>c+0.6)}'; then echo "REPLIES_RESUMED_SEEN $(date -u +%FT%T.%N)" >> $D/events.txt; break; fi
done
sleep 20
docker exec $L-PC1 pkill -f "ping -D -i 0.2 198.51.100.10"
sleep 1
docker cp $L-PC1:/tmp/drill.log $D/ping.log
echo "PING_STOPPED $(date -u +%FT%T.%N)" >> $D/events.txt
# the longest gap between two replies, in seconds; no recovery within 400 s is reported as such, never as a gap
if grep -q REPLIES_RESUMED_SEEN $D/events.txt; then
  awk -F'[][]' '/bytes from/{t=$2; if(p && t-p>g) g=t-p; p=t} END{printf "longest gap: %.2f s\n", g}' $D/ping.log | tee -a $D/events.txt
else
  echo "NO RECOVERY: no reply over ISP B within 400 s of the cut (the outage is at least that long)" | tee -a $D/events.txt
fi
