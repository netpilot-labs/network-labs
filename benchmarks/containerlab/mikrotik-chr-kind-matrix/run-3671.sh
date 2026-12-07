# run-3671.sh <label> <tag> <runs> <deploys> <reboots>: srl-labs/containerlab#3671 on one host, binary at ~/clab
export LABEL=${1:-pr} CHR_TAG=${2:-7.24.5}
sudo docker pull -q mikrotik/chr:$CHR_TAG; sudo docker pull -q alpine:3.20; which bc sshpass curl || sudo apt-get install -y -qq bc >/dev/null
uname -r; nproc; ~/clab version 2>/dev/null | head -3
bash ~/m/link.sh ${3:-3}; bash ~/m/linkr.sh ${4:-1} ${5:-3}
