# linkr.sh <deploys> <reboots>: srl-labs/containerlab#3671 with the re-plug path, lab T/tr.clab.yml: 32 data NICs
# (the PCI-bridge layout where the launcher re-plugs NICs RouterOS missed at boot), r1-r2 on ether2 and ether33.
# r1's eth32 is set down, then r2 is rebooted from inside RouterOS: after each reboot r2's ether33 must stay down
# whether or not the launcher re-plugged NICs. Then r1's eth32 comes up and the link must follow.
. ~/m/lib.sh; . ~/m/linklib.sh; B=${LABEL:-pr}; V=${CHR_TAG:=7.24.5}; export CHR_TAG; D=${1:-1}; RB=${2:-3}; cd ~/m/T
R1=clab-tr-r1 R2=clab-tr-r2
res() { echo "RES $B $V replug d=$d $*"; }
for d in $(seq 1 $D); do
  $CLAB deploy -t tr.clab.yml --reconfigure > /tmp/tr.txt 2>&1 || { echo "DEPLOY FAILED"; tail -5 /tmp/tr.txt; continue; }
  wait_healthy $R1 400 >/dev/null; wait_healthy $R2 400 >/dev/null; sleep 5
  res "fresh ros=$(ver_of $R1)/$(ver_of $R2) r1.running=$(running_list $R1) r2.running=$(running_list $R2) r2.ifaces=$(ros $R2 admin admin '/interface ethernet print count-only' | tr -dc 0-9)/33 replug=$(nmark $R2 're-plugging') r1.cpu[$(cpu_ms $R1 60)]"
  sudo docker exec $R1 ip link set eth32 down
  res "r1-eth32-down $(wait_states false 20 r2.ether33:$R2:ether33 r1.ether33:$R1:ether33)"
  for x in $(seq 1 $RB); do
    p=$(nmark $R2 're-plugging'); reboot_rest $R2; b=$(wait_back $R2); sleep 30
    res "reboot$x back=$b r2.ether33+30s=$(run_of $R2 ether33) r2.running=$(running_list $R2) r2.ifaces=$(ros $R2 admin admin '/interface ethernet print count-only' | tr -dc 0-9)/33 replug_new=$(( $(nmark $R2 're-plugging') - p )) replug_fail=$(nmark $R2 'did not complete') ping2=$(pingr $R1 10.0.2.2) qmpwarn=$(qmpwarn $R2)"
  done
  sudo docker exec $R1 ip link set eth32 up
  res "r1-eth32-up r2.ether33=$(wait_state $R2 ether33 true 20) ping33=$(pingr $R1 10.0.33.2) r2.running=$(running_list $R2)"
  sudo docker logs $R2 2>&1 | grep -E 're-plug|RouterOS ether33 link|QMP|rebooted' | sed "s/^/LOG $B $V d=$d r2: /" | tail -40
  $CLAB destroy -t tr.clab.yml --cleanup >/dev/null 2>&1
done
