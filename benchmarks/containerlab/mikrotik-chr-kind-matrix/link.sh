# link.sh <runs>: srl-labs/containerlab#3671 (RouterOS link follows the container interface), lab T/t.clab.yml:
# r1 ether2-r2 ether2, r1 ether3-h1 eth1 (Linux), r1 ether5-r2 ether3, r1 ether4 a gap. Per run, a fresh deploy,
# then the author's cases (admin down/up at either end, a Linux peer down/up, containerlab stop/start of the peer,
# restart --node of the peer) and a user's (reboot from inside RouterOS with a port down, docker restart). Each RES
# line: the RouterOS running flag reached (seconds after the action, held 5 s later) or never(<flag>), the launcher's
# set_link log lines for that port, pings. LABEL names the build, CHR_TAG the RouterOS version.
. ~/m/lib.sh; . ~/m/linklib.sh; B=${LABEL:-pr}; V=${CHR_TAG:=7.24.5}; export CHR_TAG; N=${1:-1}; cd ~/m/T
R1=clab-t-r1 R2=clab-t-r2 H1=clab-t-h1; T=20
res() { echo "RES $B $V run=$k $*"; }
for k in $(seq 1 $N); do
  $CLAB deploy -t t.clab.yml --reconfigure > /tmp/t.txt 2>&1 || { echo "DEPLOY FAILED"; tail -5 /tmp/t.txt; continue; }
  wait_healthy $R1 400 >/dev/null; wait_healthy $R2 300 >/dev/null; sleep 5
  res "fresh r1.running=$(running_list $R1) r2.running=$(running_list $R2) ping12=$(pingr $R1 10.0.12.2) ping13=$(pingr $R1 10.0.13.2) r1.cpu[$(cpu_ms $R1 60)] qmpwarn=$(qmpwarn $R1)/$(qmpwarn $R2)"
  sudo docker exec $R1 ip link set eth1 down
  res "r1-eth1-down r1.ether2=$(wait_state $R1 ether2 false $T) r2.ether2=$(wait_state $R2 ether2 false $T) log.r1.down=$(lc $R1 ether2 down) log.r2.down=$(lc $R2 ether2 down)"
  sudo docker exec $R1 ip link set eth1 up
  res "r1-eth1-up r1.ether2=$(wait_state $R1 ether2 true $T) r2.ether2=$(wait_state $R2 ether2 true $T) ping12=$(pingr $R1 10.0.12.2) log.r1.up=$(lc $R1 ether2 up) log.r2.up=$(lc $R2 ether2 up)"
  sudo docker exec $R2 ip link set eth1 down
  res "r2-eth1-down r1.ether2=$(wait_state $R1 ether2 false $T) r2.ether2=$(wait_state $R2 ether2 false $T) log.r1.down=$(lc $R1 ether2 down)"
  sudo docker exec $R2 ip link set eth1 up
  res "r2-eth1-up r1.ether2=$(wait_state $R1 ether2 true $T) r2.ether2=$(wait_state $R2 ether2 true $T) ping12=$(pingr $R1 10.0.12.2)"
  sudo docker exec $H1 ip link set eth1 down
  res "h1-eth1-down r1.ether3=$(wait_state $R1 ether3 false $T) log.r1.down=$(lc $R1 ether3 down)"
  sudo docker exec $H1 ip link set eth1 up
  res "h1-eth1-up r1.ether3=$(wait_state $R1 ether3 true $T) ping13=$(pingr $R1 10.0.13.2)"
  $CLAB stop -t t.clab.yml --node r2 > /tmp/t-stop.txt 2>&1; rc=$?
  res "stop-r2 rc=$rc r1.ether2=$(wait_state $R1 ether2 false $T) r1.ether5=$(wait_state $R1 ether5 false $T) r1.running=$(running_list $R1)"
  $CLAB start -t t.clab.yml --node r2 > /tmp/t-start.txt 2>&1; rc=$?; wait_healthy $R2 300 >/dev/null
  res "start-r2 rc=$rc r1.ether2=$(wait_state $R1 ether2 true 60) r1.ether5=$(wait_state $R1 ether5 true 60) r2.running=$(running_list $R2) ping12=$(pingr $R1 10.0.12.2)"
  ( for i in $(seq 1 600); do run_of $R1 ether2; sleep 0.5; done > /tmp/t-sample.txt ) & sp=$!
  n=$(nmark $R2 'RouterOS ready'); $CLAB restart -t t.clab.yml --node r2 > /tmp/t-restart.txt 2>&1; rc=$?
  wait_new_marker $R2 'RouterOS ready' $n 300 >/dev/null; wait_healthy $R2 120 >/dev/null; kill $sp 2>/dev/null; wait $sp 2>/dev/null
  res "restart-r2 rc=$rc r1.ether2.samples[false=$(grep -c false /tmp/t-sample.txt),true=$(grep -c true /tmp/t-sample.txt)] r1.ether2=$(wait_state $R1 ether2 true 60) r2.running=$(running_list $R2) ping12=$(pingr $R1 10.0.12.2)"
  sudo docker exec $H1 ip link set eth1 down; a=$(wait_state $R1 ether3 false $T)
  reboot_rest $R1; b=$(wait_back $R1); sleep 30
  res "r1-reboot-with-h1-down before=$a back=$b r1.ether3+30s=$(run_of $R1 ether3) r1.running=$(running_list $R1) replug=$(nmark $R1 're-plugging')"
  sleep 30; res "r1-reboot-with-h1-down r1.ether3+60s=$(run_of $R1 ether3)"
  sudo docker exec $H1 ip link set eth1 up
  res "h1-eth1-up-after-reboot r1.ether3=$(wait_state $R1 ether3 true $T) ping13=$(pingr $R1 10.0.13.2) ping12=$(pingr $R1 10.0.12.2)"
  n=$(nmark $R2 'RouterOS ready'); sudo docker restart $R2 >/dev/null; wait_new_marker $R2 'RouterOS ready' $n 300 >/dev/null; sleep 10
  res "docker-restart-r2 r1.ether2=$(wait_state $R1 ether2 false $T) r2.running=$(running_list $R2) r2.eth1=$(sudo docker exec $R2 sh -c '[ -e /sys/class/net/eth1 ] && echo present || echo missing') qmpwarn=$(qmpwarn $R1)/$(qmpwarn $R2)"
  sudo docker logs $R1 2>&1 | grep -E 'RouterOS ether[0-9]+ link|QMP' | sed "s/^/LOG $B $V run=$k r1: /" | tail -30
  $CLAB destroy -t t.clab.yml --cleanup >/dev/null 2>&1
done
