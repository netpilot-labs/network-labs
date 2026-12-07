# run-3668.sh <label> <tag> <runs>: srl-labs/containerlab#3668 on one host, the PR binary at ~/clab, main at ~/clab-main
export LABEL=${1:-pr} CHR_TAG=${2:-7.24.5}
sudo docker pull -q mikrotik/chr:$CHR_TAG; which sshpass curl; uname -r; nproc
~/clab version 2>/dev/null | grep -iE 'version|commit'; ~/clab-main version 2>/dev/null | grep -iE 'version|commit'
bash ~/m/vrf.sh ${3:-2}
