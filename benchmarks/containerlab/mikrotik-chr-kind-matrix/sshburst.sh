# sshburst.sh <tag>...: control for the #3668 bench. Its lines read many values over SSH back to back, and a few of
# those logins (and one `containerlab save`) were refused. Per build (main at ~/clab-main, the PR at ~/clab) and
# RouterOS version: lab U plain, 3 rounds of 40 back-to-back SSH logins, each followed at once by `containerlab save`.
# Each line: logins refused of 40, and whether the save that followed wrote both nodes.
. ~/m/lib.sh; . ~/m/linklib.sh; B=${LABEL:-pr}; cd ~/m/U; R1=clab-u-r1
for V in "$@"; do sudo docker pull -q mikrotik/chr:$V >/dev/null
  sed -e "s#__TAG__#$V#; s#__R1__#r1-plain.rsc#; s#__R2__#r2-plain.rsc#" u.clab.yml > burst.clab.yml
  for b in main pr; do [ $b = main ] && C="sudo $HOME/clab-main" || C="sudo $HOME/clab"
    $C deploy -t burst.clab.yml --reconfigure > /tmp/sb.txt 2>&1; wait_healthy $R1 420 >/dev/null; wait_healthy clab-u-r2 200 >/dev/null; sleep 10
    for r in 1 2 3; do d=0; for i in $(seq 1 40); do ros $R1 admin admin ':put ok' | grep -q '^ok' || d=$((d+1)); done
      $C save -t burst.clab.yml > /tmp/sb-save.txt 2>&1; rc=$?
      echo "RES $B $V build=$b ros=$(ver_of $R1) round=$r ssh.refused=$d/40 save.rc=$rc saved=$(grep -c 'Saved configuration' /tmp/sb-save.txt)/2 save.err=$(grep -c 'unable to authenticate' /tmp/sb-save.txt)"
      sleep 20; done
    $C destroy -t burst.clab.yml --cleanup >/dev/null 2>&1
  done
done
