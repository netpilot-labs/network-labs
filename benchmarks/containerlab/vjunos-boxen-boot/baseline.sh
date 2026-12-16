#!/bin/bash
# job.sh <switch|router>  on the VM as root
k=$1; mkdir -p /opt/out; cd /opt/out; q=$(ls /opt/in/*.qcow2); IMG=example/boxen-juniper_vjunos-$k:26.2R1.7
L="sshpass -p admin@123 ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=10 admin@"
echo "host $(nproc) vCPU $(grep -m1 'model name' /proc/cpuinfo) $(uname -r) clab $(containerlab version --short) docker $(docker version -f '{{.Server.Version}}')"
cd /opt/boxen; echo "boxen $(git rev-parse HEAD)"; . .github/vars.env
docker run --rm -v $PWD:/src -w /src golang:$GO_VERSION make build > /opt/out/build-cli.log 2>&1 || { tail -20 /opt/out/build-cli.log; echo JOBFAILED cli; exit 1; }
make build-image > /opt/out/build-image.log 2>&1 || { tail -20 /opt/out/build-image.log; echo JOBFAILED image; exit 1; }
t=$(date +%s); dist/boxen build --disk $q --profile juniper_vjunos-$k --reg example --tag 26.2R1.7 > /opt/out/package.log 2>&1; rc=$?
echo "PACKAGE rc=$rc seconds=$(( $(date +%s)-t ))"; [ $rc = 0 ] || { tail -40 /opt/out/package.log; docker images; echo JOBFAILED package; exit 1; }
docker images | grep vjunos; cd /opt/out
run(){ # run <label> <nodes>
  local id=$1 n=$2 d=lab-$1 i c t0 now el left; mkdir -p $d
  { printf 'name: b\ntopology:\n  nodes:\n'; for i in $(seq $n); do printf '    n%s:\n      kind: juniper_vjunos%s\n      image: %s\n      healthcheck:\n        start-period: 1200\n' $i $k $IMG; done
    printf '  links:\n'; [ $n = 2 ] && printf '    - endpoints: ["n1:eth1", "n2:eth1"]\n' || printf '    - type: dummy\n      endpoint:\n        node: n1\n        interface: eth1\n'; } > $d/b.clab.yml
  t0=$(date +%s); containerlab deploy -t $d/b.clab.yml > $d/deploy.log 2>&1 &
  declare -A ok last size gap; for i in $(seq $n); do ok[$i]=; last[$i]=$t0; size[$i]=0; gap[$i]=0; done
  while :; do sleep 5; now=$(date +%s); el=$((now-t0)); left=0
    for i in $(seq $n); do c=clab-b-n$i; [ -z "${ok[$i]}" ] || continue
      s=$(docker exec $c sh -c 'cat /boxen/run.console.log /boxen/instance_stdout.log 2>/dev/null | wc -c' 2>/dev/null); s=${s:-0}
      [ "$s" = "${size[$i]}" ] || { size[$i]=$s; last[$i]=$now; }; [ $((now-last[$i])) -le ${gap[$i]} ] || gap[$i]=$((now-last[$i]))
      st=$(docker inspect -f '{{.State.Health.Status}} {{.State.Status}} exit={{.State.ExitCode}} restarts={{.RestartCount}}' $c 2>/dev/null)
      case "$st" in healthy*) ok[$i]=$el; echo "RES $id $k n$i healthy_s=$el longest_console_gap_s=${gap[$i]} $st";; *exited*) ok[$i]=x; echo "RES $id $k n$i EXITED at_s=$el gap=${gap[$i]} $st"; docker logs --tail 15 $c 2>&1;; *) left=1;; esac
    done; [ $left = 1 ] || break; [ $el -lt 3600 ] || { echo "RES $id $k TIMEOUT 3600"; break; }
  done
  sleep 60
  for i in $(seq $n); do c=clab-b-n$i; docker logs $c > $d/n$i.log 2>&1; docker cp $c:/boxen/run.console.log $d/n$i.console.log >/dev/null 2>&1
    echo "RES $id $k n$i vm_starts=$(grep -c 'starting vm' $d/n$i.log) $(docker inspect -f '{{.State.Status}} {{.State.Health.Status}} restarts={{.RestartCount}}' $c)"
    [ "${ok[$i]}" = x ] && continue
    ip=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' $c)
    ${L}$ip 'show version | match Junos:' </dev/null; ${L}$ip 'show chassis fpc' </dev/null
    [ $n = 2 ] && printf 'configure\nset interfaces ge-0/0/0 unit 0 family inet address 192.0.2.%s/30\ncommit and-quit\n' $i | ${L}$ip 2>&1 | grep -i -E 'commit|error'
  done
  if [ $n = 2 ] && [ "${ok[1]}" != x ] && [ "${ok[2]}" != x ]; then sleep 45; ip=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' clab-b-n1); echo "RES $id $k PING $(${L}$ip 'ping 192.0.2.2 count 5' </dev/null | grep -i loss)"; fi
  containerlab destroy -t $d/b.clab.yml --cleanup > /dev/null 2>&1; sleep 20
}
run single1 1; run pair1 2; run single2 1; run pair2 2; run single3 1
echo ALLDONE
