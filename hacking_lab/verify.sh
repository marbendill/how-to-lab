#!/usr/bin/env bash
# verify.sh: checks the hacking lab from the attacker, Kali. Run it in Kali, as root (arping needs root):
#
#   sudo ./verify.sh                  # assumes your home router is 192.168.1.1
#   sudo ./verify.sh 192.168.0.1      # or give your own router's address (see the README, "Find your router")
#
# Part 1, the lab works: the lab machines answer, and the target's weak services are up.
# Part 2, the lab is cut off: no default route, and the hypervisor host, your home network, the internet and
# every DNS server are out of reach. One line per check, PASS or FAIL; the last line says
# "all checks passed" only when every check passed. It changes nothing.
set -u
router=${1:-192.168.1.1}
[ "$(id -u)" = 0 ] || { echo "verify: run it as root: sudo ./verify.sh" >&2; exit 1; }
# The network card on the lab network: eth0 on Kali in Parallels and in VirtualBox.
dev=$(ip -o -4 addr show | awk '$4 ~ /^10\.37\.129\./ { print $2; exit }')
[ -n "$dev" ] || { echo "verify: Kali has no address in 10.37.129.0/24: run sudo ./setup.sh first" >&2; exit 1; }

failed=0
# check "<what it proves>" "<command>" "<regex its output must match>"
check() {
  local out
  out=$(bash -c "$2" 2>&1)
  if grep -Eq "$3" <<<"$out"; then
    echo "PASS  $1"
  else
    echo "FAIL  $1"
    head -4 <<<"$out" | sed 's/^/        /'
    failed=$((failed + 1))
  fi
}

echo "-- the lab works"
check "target answers a ping"                     "ping -c 1 -W 2 target"                   "1 received"
check "ubuntu-server answers a ping"              "ping -c 1 -W 2 ubuntu-server"            "1 received"
check "windows answers at its network card"       "arping -c 1 -w 2 -I $dev windows"        "1 packets received"
check "target: DVWA login page (HTTP 200)"        "curl -s -m 5 -o /dev/null -w '%{http_code}' http://target/dvwa/login.php" "^200"
check "target: anonymous FTP"                     "curl -s -m 5 ftp://target/pub/README.txt" "Nightly backups"

echo "-- nothing gets out"
check "no default route (no way off the lab network)" "ip route | grep -c '^default'"        "^0$"
check "the hypervisor host 10.37.129.2 does not answer" "ping -c 1 -W 2 10.37.129.2"          "100% packet loss"
check "your home router $router is unreachable"   "ping -c 1 -W 2 $router"                  "Network is unreachable"
check "the internet (1.1.1.1) is unreachable"     "ping -c 1 -W 2 1.1.1.1"                  "Network is unreachable"
check "the hypervisor's DNS 10.37.129.1 does not answer" "dig +time=2 +tries=1 @10.37.129.1 example.com" "timed out|no servers could be reached"
check "no DNS server answers"                     "dig +time=2 +tries=1 example.com"        "timed out|no servers could be reached"
check "a web page by name cannot be reached"      "curl -sS -m 5 https://example.com"       "Could not resolve host"

if [ "$failed" = 0 ]; then
  echo "all checks passed"
else
  echo "$failed check(s) failed: see the README, Troubleshooting"
  exit 1
fi
