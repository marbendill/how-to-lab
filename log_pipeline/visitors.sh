#!/bin/bash
# visitors.sh: the ordinary traffic in the episode's log. Run as root on ubuntu-server, on the lab network only.
# Seven visitors, each from its own lab address (10.37.129.20 is the VM's own; .21 to .26 are added for the
# run and removed at the end), log in to DVWA on target and click around with curl. Every request is real.
# Fixed page counts, no randomness: the log's counts come out the same on every run.
#
#   sudo bash visitors.sh [target address, default 10.37.129.30]
set -eu
target=${1:-10.37.129.30}
[[ $target =~ ^10\.37\.129\.[0-9]{1,3}$ ]] || { echo "visitors: $target is not in the lab network 10.37.129.0/24" >&2; exit 1; }
[ "$(id -u)" = 0 ] || { echo "visitors: run as root (sudo)" >&2; exit 1; }
base="http://$target"
dev=$(cd /sys/class/net && echo en*)
extra=(10.37.129.21 10.37.129.22 10.37.129.23 10.37.129.24 10.37.129.25 10.37.129.26)

cleanup() { for a in "${extra[@]}"; do ip addr del "$a/24" dev "$dev" 2>/dev/null || true; done; }
trap cleanup EXIT
for a in "${extra[@]}"; do ip addr add "$a/24" dev "$dev" 2>/dev/null || true; done

pages=(/dvwa/index.php /dvwa/instructions.php /dvwa/vulnerabilities/brute/ /dvwa/about.php
       /dvwa/vulnerabilities/exec/ /dvwa/security.php /dvwa/vulnerabilities/sqli/ /dvwa/vulnerabilities/xss_r/
       /dvwa/vulnerabilities/upload/ /dvwa/vulnerabilities/csrf/)
assets=(/dvwa/dvwa/css/login.css /dvwa/dvwa/images/login_logo.png /dvwa/dvwa/css/main.css /dvwa/dvwa/js/dvwaPage.js)

# visit <address> <page views> <seconds between clicks>
visit() {
  local addr=$1 views=$2 pause=$3 jar token i
  jar=$(mktemp)
  get() { curl -s -m 10 -o /dev/null --interface "$addr" -b "$jar" -c "$jar" "$@" || true; }
  get "$base/"
  get "$base/favicon.ico"                      # what a browser asks for by itself: a real 404
  get "$base/dvwa/"                            # not logged in yet: a redirect to the login page
  token=$(curl -s -m 10 --interface "$addr" -b "$jar" -c "$jar" "$base/dvwa/login.php" |
          grep -o "name='user_token' value='[0-9a-f]*'" | grep -o '[0-9a-f]\{16,\}' || true)
  for i in "${assets[@]}"; do get "$base$i"; done
  # The next line is DVWA's own default login. It is public and the same on every copy of DVWA.
  get --data "username=admin&password=password&Login=Login&user_token=$token" "$base/dvwa/login.php"
  for ((i = 0; i < views; i++)); do
    get "$base${pages[i % ${#pages[@]}]}"
    sleep "$pause"
  done
  rm -f "$jar"
}

visit 10.37.129.20 196 0.33 &
visit 10.37.129.21 158 0.42 &
visit 10.37.129.22 131 0.52 &
visit 10.37.129.23 117 0.58 &
visit 10.37.129.24  92 0.75 &
visit 10.37.129.25  74 0.95 &
visit 10.37.129.26  55 1.30 &
wait
echo "visitors: done"
