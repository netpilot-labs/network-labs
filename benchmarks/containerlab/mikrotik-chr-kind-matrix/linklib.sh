# linklib.sh: link-state helpers for #3671 (sourced after lib.sh)
# run_of <container> <ether>: RouterOS "running" flag of one interface over REST (true|false|? when REST fails)
run_of() { s=$(curl -s -m 3 -u admin:admin "http://$(ip_of $1)/rest/interface?name=$2&.proplist=running" | grep -o '"running":"[a-z]*"' | cut -d'"' -f4); echo "${s:-?}"; }
# running_list <container>: the ethernet interfaces RouterOS reports running
running_list() { curl -s -m 5 -u admin:admin "http://$(ip_of $1)/rest/interface/ethernet?running=true&.proplist=name" | grep -o '"name":"[a-z0-9]*"' | cut -d'"' -f4 | sort -V | tr '\n' ',' | sed 's/,$//'; }
# wait_state <container> <ether> <true|false> <timeout s>: seconds until the flag reads the wanted value, then
# re-read 5 s later (held|flapped); "never(<last>)" when it did not get there
wait_state() { t0=$(date +%s%3N); while :; do s=$(run_of $1 $2); el=$(( $(date +%s%3N) - t0 )); [ "$s" = "$3" ] && break
    [ $el -gt $(( $4 * 1000 )) ] && { echo "never($s)"; return 1; }; sleep 0.1; done
  sleep 5; [ "$(run_of $1 $2)" = "$3" ] && h=held || h=flapped; printf '%d.%ds,%s\n' $((el / 1000)) $((el % 1000 / 100)) "$h"; }
# ver_of <container>: the RouterOS version the node itself reports (REST), so a line never trusts CHR_TAG alone
ver_of() { v=$(curl -s -m 5 -u admin:admin "http://$(ip_of $1)/rest/system/resource?.proplist=version" | grep -o '"version":"[^" ]*' | cut -d'"' -f4); echo "${v:-?}"; }
# wait_states <true|false> <timeout s> <label:container:ether>...: every interface timed from one timestamp taken at
# the call (right after the action), polled together, then all re-read 5 s after the last one got there. Prints
# label=<seconds>,held|flapped or label=never(<last>) per interface.
wait_states() { want=$1 to=$2; shift 2; t0=$(date +%s%3N); declare -A at=() last=()
  while :; do pend=0; for a in "$@"; do IFS=: read -r l c e <<< "$a"; [ -n "${at[$l]:-}" ] && continue
      s=$(run_of $c $e); if [ "$s" = "$want" ]; then at[$l]=$(( $(date +%s%3N) - t0 )); else pend=1; last[$l]=$s; fi; done
    [ $pend = 0 ] && break; [ $(( $(date +%s%3N) - t0 )) -gt $(( to * 1000 )) ] && break; sleep 0.1; done
  sleep 5; o=; for a in "$@"; do IFS=: read -r l c e <<< "$a"
    if [ -n "${at[$l]:-}" ]; then [ "$(run_of $c $e)" = "$want" ] && h=held || h=flapped
      o="$o $l=$(( at[$l] / 1000 )).$(( at[$l] % 1000 / 100 ))s,$h"; else o="$o $l=never(${last[$l]})"; fi; done; echo "${o# }"; }
# lc <container> <ether> <up|down>: launcher log lines that set that RouterOS link (the new path ran)
lc() { sudo docker logs $1 2>&1 | grep -c "RouterOS $2 link $3"; }
qmpwarn() { sudo docker logs $1 2>&1 | grep -cE 'QMP set_link not confirmed|QMP monitor did not answer'; }
pingr() { ros $1 admin admin "/ping $2 count=3" | grep -oE 'received=[0-9]+' | tail -1; }
reboot_rest() { curl -s -m 10 -u admin:admin -X POST -H 'Content-Type: application/json' -d '{}' http://$(ip_of $1)/rest/system/reboot >/dev/null 2>&1; }
wait_back() { sleep 15; for i in $(seq 1 48); do curl -s -m 3 -u admin:admin http://$(ip_of $1)/rest/system/identity | grep -q '"name"' && { echo "$((15 + i*5))s"; return 0; }; sleep 5; done; echo never; return 1; }
# cpu_ms <container> <seconds>: CPU of everything in the container except QEMU (the launcher and its children),
# in ms per second, next to QEMU's, from the cgroup's usage_usec and QEMU's own utime+stime
cpu_ms() { id=$(sudo docker inspect -f '{{.Id}}' $1); cg=$(ls -d /sys/fs/cgroup/system.slice/docker-$id.scope 2>/dev/null || find /sys/fs/cgroup -maxdepth 4 -type d -name "*$id*" | head -1)
  q=$(for p in $(cat $cg/cgroup.procs); do case "$(cat /proc/$p/comm 2>/dev/null)" in (qemu*) echo $p;; esac; done | head -1)
  tk=$(getconf CLK_TCK); u0=$(awk '/usage_usec/{print $2}' $cg/cpu.stat); q0=$(awk '{print $14+$15}' /proc/$q/stat); sleep $2
  u1=$(awk '/usage_usec/{print $2}' $cg/cpu.stat); q1=$(awk '{print $14+$15}' /proc/$q/stat)
  echo "launcher=$(( ((u1-u0) - (q1-q0)*1000000/tk) / $2 / 1000 ))ms/s qemu=$(( (q1-q0)*1000/tk / $2 ))ms/s"; }
