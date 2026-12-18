#!/usr/bin/env bash
# setup.sh: the one-time setup of the attacker, Kali, for the lab network. Run it in Kali, as root, once Kali's
# network card is on the lab network (Parallels: Host-Only; VirtualBox: Internal Network):
#
#   sudo ./setup.sh
#
# It does what the video does to Kali in the chapter "Cut the cable": the fixed address 10.37.129.10/24 with no
# gateway (the address that would lead out of the lab, so there is nowhere to send anything outside it), no
# DNS server, IPv6 off, and the names of the other lab machines in /etc/hosts. Running it again changes nothing.
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "setup: run it as root: sudo ./setup.sh" >&2; exit 1; }

# The tools verify.sh and the exercises use. Kali has them all; this only catches a stripped-down install.
missing=()
for tool in nmap dig curl arping ping nmcli; do command -v "$tool" >/dev/null || missing+=("$tool"); done
if [ ${#missing[@]} -gt 0 ]; then
  echo "setup: missing ${missing[*]}. Put Kali back on the internet (NAT or Shared) and run:" >&2
  echo "       sudo apt update && sudo apt install -y nmap dnsutils curl arping iputils-ping network-manager" >&2
  exit 1
fi

# Kali's wired network card (eth0) and its NetworkManager connection ("Wired connection 1" on a fresh Kali).
dev=$(nmcli -t -f DEVICE,TYPE device | awk -F: '$2 == "ethernet" { print $1; exit }')
[ -n "$dev" ] || { echo "setup: no wired network card found" >&2; exit 1; }
con=$(nmcli -g GENERAL.CONNECTION device show "$dev")
[ -n "$con" ] || con=$(nmcli -t -f NAME,TYPE connection show | awk -F: '$2 ~ /ethernet/ { print $1; exit }')
[ -n "$con" ] || { echo "setup: no network connection for $dev" >&2; exit 1; }

nmcli connection modify "$con" ipv4.method manual ipv4.addresses 10.37.129.10/24 ipv4.gateway '' \
  ipv4.dns '' ipv4.ignore-auto-dns yes ipv6.method disabled
nmcli connection up "$con" >/dev/null

for line in "10.37.129.11 windows" "10.37.129.20 ubuntu-server" "10.37.129.30 target"; do
  grep -qE "^${line%% *}[[:space:]]+${line#* }\$" /etc/hosts || echo "$line" >> /etc/hosts
done

echo "setup: kali is $(ip -o -4 addr show dev "$dev" | awk '{ print $4 }') on $dev, no gateway, IPv6 off;" \
     "/etc/hosts has windows, ubuntu-server, target"
