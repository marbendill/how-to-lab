#!/usr/bin/env bash
# lab-address.sh: gives an Ubuntu lab VM its fixed lab address, on any hypervisor (Parallels, VirtualBox,
# VMware). The address works on the lab's cut-off network, where there is no DHCP; DHCP stays on as well, so
# the VM still reaches the internet while it is on the hypervisor's NAT/Shared network to install packages.
#
#   sudo ./lab-address.sh 10.37.129.20      # ubuntu-server (make-vulnerable.sh gives target 10.37.129.30)
#
# It writes networkd's own file, not netplan's: Parallels Tools runs `netplan apply` with umask 077 on every
# adapter change, and networkd cannot read the 0600 file netplan then writes. 05- sorts before netplan's 10-.
# The file matches every wired interface (en*): enp0s5 on Parallels, enp0s3 on VirtualBox, ens33 on VMware.
set -euo pipefail
addr=${1:?usage: lab-address.sh <address>, for example 10.37.129.20}
[[ $addr =~ ^10\.37\.129\.[0-9]{1,3}$ ]] || { echo "lab-address: $addr is not in the lab network 10.37.129.0/24" >&2; exit 1; }
[ "$(id -u)" = 0 ] || { echo "lab-address: run as root (sudo)" >&2; exit 1; }
umask 022
cat > /etc/systemd/network/05-lab.network <<EOF
[Match]
Name=en*

[Network]
DHCP=ipv4
Address=$addr/24

[Link]
RequiredForOnline=no
EOF
networkctl reload
for dev in /sys/class/net/en*; do networkctl reconfigure "${dev##*/}"; done
echo "lab-address: $addr/24 on $(cd /sys/class/net && echo en*)"
