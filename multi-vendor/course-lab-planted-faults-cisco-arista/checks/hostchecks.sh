#!/bin/sh
# C7 (IPv4) and C14 (IPv6) host probes for ccnp-tshoot-ospf-ebgp-01; IPv6 host addresses are SLAAC, read live.
# Run it on the containerlab host after deploy: sh checks/hostchecks.sh
L=clab-ccnp-tshoot-ospf-ebgp-01
V6PC1=$(docker exec $L-PC1 ip -6 -o addr show dev eth1 scope global | awk '{print $4}' | cut -d/ -f1 | head -1)
V6INET=$(docker exec $L-INET ip -6 -o addr show dev eth1 scope global | awk '{print $4}' | cut -d/ -f1 | head -1)
echo "time $(date -u +%T)  PC1 v6=$V6PC1  INET v6=$V6INET"
echo "C7a  PC1->INET v4: $(docker exec $L-PC1 ping -c 5 -W 1 203.0.113.10 | grep transmitted)"
echo "C7b  INET->PC1 v4: $(docker exec $L-INET ping -c 5 -W 1 10.10.10.10 | grep transmitted)"
echo "C14a PC1->INET v6: $(docker exec $L-PC1 ping -6 -c 5 -W 1 $V6INET | grep transmitted)"
echo "C14b INET->PC1 v6: $(docker exec $L-INET ping -6 -c 5 -W 1 $V6PC1 | grep transmitted)"
