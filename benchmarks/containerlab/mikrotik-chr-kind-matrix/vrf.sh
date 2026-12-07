# vrf.sh <runs>: srl-labs/containerlab#3668 (the CHR management VRF is named clab-mgmt, not mgmt), lab U/u.clab.yml:
# r1 ether2-r2 ether2. The PR binary at ~/clab, its merge base on main at ~/clab-main, CHR_TAG the RouterOS version
# (rendered into the topology file, and every line carries the version the router reports). Per run:
#   names    a startup config that names its own interface list (r1) and VRF (r2) `mgmt`, on main and on the PR
#   fresh    PR: one VRF clab-mgmt on ether1, services and SNMP bound to it, its default routes, SSH v4/v6, REST, ping
#   life     PR: `restart --node`, a reboot from inside RouterOS, `docker restart`, with a user service override
#   save     PR: save, destroy --cleanup, deploy the saved files, save again (the two saves compared)
#   upgrade  saved by main, deployed by the PR as saved, then with vrf=mgmt rewritten to vrf=clab-mgmt
#   inplace  a node deployed by main, then `restart --node` with the PR binary
. ~/m/lib.sh; . ~/m/linklib.sh; B=${LABEL:-pr}; V=${CHR_TAG:-7.24.5}; N=${1:-1}; cd ~/m/U
PR="sudo $HOME/clab" MAIN="sudo $HOME/clab-main"; R1=clab-u-r1 R2=clab-u-r2
res() { echo "RES $B $V run=$k $*"; }
topo() { sed -e "s#__TAG__#$V#; s#__R1__#$2#; s#__R2__#$3#" u.clab.yml > $1.clab.yml; }
# settle <container> <timeout>: which of the launcher's end states came first after the last start
settle() { t=0; while [ $t -lt $2 ]; do l=$(sudo docker logs $1 2>&1 | grep -E 'RouterOS ready|import FAILED|management setup FAILED' | tail -1)
    case "$l" in *ready*) echo ready; return;; *import*) echo import-failed; return;; ?*) echo mgmt-failed; return;; esac
    sleep 3; t=$((t+3)); done; echo none; }
cnt() { ros $1 admin admin "$2 print count-only $3" | tr -dc 0-9; }
sv() { ros $1 admin admin ":put [/ip service get $2 vrf]" | tr -d ' \n'; }
vrfs() { ros $1 admin admin ':foreach v in=[/ip vrf find] do={:put [/ip vrf get $v name]}' | tr '\n' ',' | sed 's/,$//'; }
svcs() { o=; for s in ssh www www-ssl api api-ssl winbox telnet; do o="$o$(sv $1 $s),"; done; echo "$o$(ros $1 admin admin ':put [/snmp get vrf]' | tr -d ' \n')"; }
ssh6() { sshpass -p admin ssh $SSHO admin@$(sudo docker inspect -f '{{range .NetworkSettings.Networks}}{{.GlobalIPv6Address}}{{end}}' $1) ':put ok' 2>&1 | grep -c ok; }
imp() { sudo docker logs $1 2>&1 | grep -E 'startup config import' | tail -1 | sed 's/.*startup config //' | sed 's/; lines before.*//' | tr ' ' '_'; }
state() { echo "ssh=$(ros $1 admin admin ':put ok' | grep -c ok) vrfs=$(vrfs $1) ssh.vrf=$(sv $1 ssh) api.vrf=$(sv $1 api) routes4/6=$(cnt $1 '/ip route' 'where comment=clab-mgmt')/$(cnt $1 '/ipv6 route' 'where comment=clab-mgmt') e1.addr=$(cnt $1 '/ip address' 'where interface=ether1')"; }
sudo docker pull -q mikrotik/chr:$V >/dev/null
for k in $(seq 1 $N); do
  topo names r1-names.rsc r2-names.rsc; topo plain r1-plain.rsc r2-plain.rsc; topo saved r1-s.rsc r2-s.rsc; topo fixed r1-f.rsc r2-f.rsc
  for b in main pr; do [ $b = main ] && C=$MAIN || C=$PR
    $C deploy -t names.clab.yml --reconfigure > /tmp/u.txt 2>&1; rc=$?; a=$(settle $R1 420); c=$(settle $R2 200); sleep 5
    res "names build=$b rc=$rc ros=$(ver_of $R1)/$(ver_of $R2) r1=$a r2=$c r1.import=$(imp $R1) r2.import=$(imp $R2) r1.list-mgmt=$(cnt $R1 '/interface list' 'where name=mgmt') r1.br-after=$(cnt $R1 '/interface bridge' 'where name=br-after') r1.addr=$(cnt $R1 '/ip address' 'where interface=ether2') r2.vrfs=$(vrfs $R2) r2.addr=$(cnt $R2 '/ip address' 'where interface=ether2') ping=$(pingr $R1 10.0.12.2)"
    [ $b = main ] && $C destroy -t names.clab.yml --cleanup >/dev/null 2>&1
  done
  # the PR lab from `names` stays up for fresh, life and save
  res "fresh r1[$(state $R1)] r1.svc=$(svcs $R1) r1.vrf-on-ether1=$(cnt $R1 '/ip vrf' 'where name=clab-mgmt interfaces=ether1 comment=clab-mgmt') r1.table=$(cnt $R1 '/routing table' 'where name=clab-mgmt') ssh6=$(ssh6 $R1) rest=$(curl -s -m 5 -u admin:admin http://$(ip_of $R1)/rest/system/identity | grep -c name) health=$(health $R1)/$(health $R2) log.vrf=$(nmark $R1 'management VRF clab-mgmt')"
  ros $R1 admin admin '/ip service set api vrf=main' >/dev/null
  n=$(nmark $R1 'RouterOS ready'); $PR restart -t names.clab.yml --node r1 > /tmp/u-r.txt 2>&1; rc=$?; w=$(wait_new_marker $R1 'RouterOS ready' $n 300 >/dev/null && echo ready || echo none); sleep 5
  res "life restart-node rc=$rc $w r1[$(state $R1)] ping=$(pingr $R1 10.0.12.2) fail=$(nmark $R1 'FAILED')"
  n=$(nmark $R1 'RouterOS ready'); reboot_rest $R1; b=$(wait_back $R1); sleep 30
  res "life reboot-inside back=$b r1[$(state $R1)] ping=$(pingr $R1 10.0.12.2) health=$(health $R1) fail=$(nmark $R1 'FAILED')"
  n=$(nmark $R1 'RouterOS ready'); sudo docker restart $R1 >/dev/null; w=$(wait_new_marker $R1 'RouterOS ready' $n 300 >/dev/null && echo ready || echo none); sleep 5
  res "life docker-restart $w r1[$(state $R1)] ping=$(pingr $R1 10.0.12.2) fail=$(nmark $R1 'FAILED')"
  $PR save -t names.clab.yml > /tmp/u-save.txt 2>&1; rc=$?
  for n in r1 r2; do sudo cp clab-u/$n/ftpboot/config.auto.rsc $n-s.rsc; done; sudo chown $USER r?-s.rsc
  res "save rc=$rc saved=$(grep -c 'Saved configuration' /tmp/u-save.txt)/2 r1.file[comment=clab-mgmt:$(grep -c 'comment=clab-mgmt' r1-s.rsc) name=clab-mgmt:$(grep -c 'name=clab-mgmt' r1-s.rsc) table=clab-mgmt:$(grep -c 'routing-table=clab-mgmt' r1-s.rsc) vrf=clab-mgmt:$(grep -c 'vrf=clab-mgmt' r1-s.rsc) list-mgmt:$(grep -c 'add name=mgmt' r1-s.rsc)] r2.file[user-vrf-mgmt:$(grep -c 'name=mgmt' r2-s.rsc) name=clab-mgmt:$(grep -c 'name=clab-mgmt' r2-s.rsc)]"
  $PR destroy -t names.clab.yml --cleanup >/dev/null 2>&1; $PR deploy -t saved.clab.yml > /tmp/u.txt 2>&1; rc=$?; a=$(settle $R1 420); c=$(settle $R2 200); sleep 5
  res "save redeploy rc=$rc r1=$a r2=$c r1.import=$(imp $R1) r2.import=$(imp $R2) r1[$(state $R1)] r1.list-mgmt=$(cnt $R1 '/interface list' 'where name=mgmt') r1.member=$(cnt $R1 '/interface list member' 'where list=mgmt') r1.labcomm=$(cnt $R1 '/snmp community' 'where name=labcomm') r2.vrfs=$(vrfs $R2) ping=$(pingr $R1 10.0.12.2)"
  $PR save -t saved.clab.yml > /tmp/u-save2.txt 2>&1; rc=$?
  res "save second rc=$rc saved=$(grep -c 'Saved configuration' /tmp/u-save2.txt)/2 diff.r1=$(sudo cat clab-u/r1/ftpboot/config.auto.rsc | grep -v '^#' | diff - <(grep -v '^#' r1-s.rsc) | grep -c '^[<>]') diff.r2=$(sudo cat clab-u/r2/ftpboot/config.auto.rsc | grep -v '^#' | diff - <(grep -v '^#' r2-s.rsc) | grep -c '^[<>]')"
  echo "FILE $B $V run=$k r1 saved by the PR:"; grep -nE 'mgmt' r1-s.rsc | sed 's/^/  /'
  $PR destroy -t saved.clab.yml --cleanup >/dev/null 2>&1
  # upgrade: saved by main, deployed by the PR
  $MAIN deploy -t plain.clab.yml --reconfigure > /tmp/u.txt 2>&1; a=$(settle $R1 420); c=$(settle $R2 200); sleep 5
  $MAIN save -t plain.clab.yml > /tmp/u-save.txt 2>&1; rc=$?
  for n in r1 r2; do sudo cp clab-u/$n/ftpboot/config.auto.rsc $n-s.rsc; done; sudo chown $USER r?-s.rsc
  res "upgrade main-save rc=$rc r1=$a saved=$(grep -c 'Saved configuration' /tmp/u-save.txt)/2 r1.file[vrf=mgmt:$(grep -cE 'vrf=mgmt( |$)' r1-s.rsc) lines:$(grep -c . r1-s.rsc)] r2.file[vrf=mgmt:$(grep -cE 'vrf=mgmt( |$)' r2-s.rsc)]"
  echo "FILE $B $V run=$k r1 saved by main:"; grep -nE 'mgmt|^/' r1-s.rsc | sed 's/^/  /'
  for n in r1 r2; do sed -E 's/vrf=mgmt( |$)/vrf=clab-mgmt\1/g' $n-s.rsc > $n-f.rsc; done
  $MAIN destroy -t plain.clab.yml --cleanup >/dev/null 2>&1
  for t in saved fixed; do
    $PR deploy -t $t.clab.yml --reconfigure > /tmp/u.txt 2>&1; rc=$?; a=$(settle $R1 420); c=$(settle $R2 200); sleep 20
    res "upgrade pr-deploy=$t rc=$rc r1=$a r2=$c r1.import=$(imp $R1) r2.import=$(imp $R2) health=$(health $R1)/$(health $R2) r1[$(state $R1)] r1.br-user=$(cnt $R1 '/interface bridge' 'where name=br-user') r1.addr=$(cnt $R1 '/ip address' 'where interface=ether2') r1.labcomm=$(cnt $R1 '/snmp community' 'where name=labcomm') r1.identity=$(ros $R1 admin admin ':put [/system identity get name]' | tr -d ' \n') ping=$(pingr $R1 10.0.12.2)"
    $PR destroy -t $t.clab.yml --cleanup >/dev/null 2>&1
  done
  # inplace: deployed by main, restarted by the PR binary
  $MAIN deploy -t plain.clab.yml --reconfigure > /tmp/u.txt 2>&1; a=$(settle $R1 420); c=$(settle $R2 200); sleep 5
  l=$(sudo docker logs $R1 2>&1 | grep -E 'RouterOS ready|import FAILED|management setup FAILED' | tail -1)
  n=$(nmark $R1 'RouterOS ready'); $PR restart -t plain.clab.yml --node r1 > /tmp/u-r.txt 2>&1; rc=$?
  t=0; w=none; while [ $t -lt 400 ]; do [ "$(nmark $R1 'RouterOS ready')" -gt $n ] && { w=ready; break; }; [ "$(nmark $R1 'management setup FAILED')" -gt 0 ] && { w=mgmt-failed; break; }; sleep 3; t=$((t+3)); done; sleep 20
  res "inplace main=$a restart-by-pr rc=$rc r1=$w health=$(health $R1) r1[$(state $R1)] r1.addr=$(cnt $R1 '/ip address' 'where interface=ether2') ping=$(pingr $R1 10.0.12.2)"
  sudo docker logs $R1 2>&1 | grep -E 'FAILED|management VRF|management on ether1' | tail -4 | sed "s/^/LOG $B $V run=$k inplace r1: /"
  $PR destroy -t plain.clab.yml --cleanup >/dev/null 2>&1
done
