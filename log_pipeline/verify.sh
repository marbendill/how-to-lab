#!/usr/bin/env bash
# verify.sh: checks the Ubuntu server before the exercises. Run it inside the server, as root:
#
#   prlctl exec ubuntu-server bash -s < verify.sh      # Parallels: from the Mac, in this folder
#   sudo bash /opt/log_pipeline/verify.sh              # anywhere else: in the server, as lab
#
# Part 1, the server is ready: the user lab exists and has bash, the video's commands are there, and the log is
# in /opt/log_pipeline.
# Part 2, the server is cut off: no default route, the hypervisor's host (your own computer) does not answer,
# and the internet is out of reach. One line per check, PASS or FAIL; the last line says "all checks passed"
# only when every check passed. It changes nothing.
# Another user name: sudo bash verify.sh <name>
set -u
user=${1:-lab}
[ "$(id -u)" = 0 ] || { echo "verify: run it as root: sudo bash verify.sh" >&2; exit 1; }

failed=0
# check "<what it proves>" "<command>" "<regex its output must match, its lines joined by spaces>"
check() {
  local out
  out=$(bash -c "$2" 2>&1)
  if tr '\n' ' ' <<<"$out" | grep -Eq "$3"; then
    echo "PASS  $1"
  else
    echo "FAIL  $1"
    head -4 <<<"$out" | sed 's/^/        /'
    failed=$((failed + 1))
  fi
}

echo "-- the server is ready"
check "the user $user exists"                           "id $user"                          "^uid=[0-9]+\($user\)"
check "the shell of $user is bash"                      "getent passwd $user | cut -d: -f7" '/bash $'
check "cut, sort, uniq, tee and tr are installed"       "command -v cut sort uniq tee tr"   '/cut .*/sort .*/uniq .*/tee .*/tr'
check "the log is in /opt/log_pipeline"                 "test -s /opt/log_pipeline/access.log; echo rc=\$?" '^rc=0 $'

echo "-- nothing gets out"
check "no default route (no way off the lab network)"  "ip route | grep -c '^default'"    '^0 $'
check "the hypervisor host 10.37.129.2 does not answer" "ping -c 1 -W 2 10.37.129.2; echo rc=\$?" 'rc=[12] $'
check "the internet (1.1.1.1) is unreachable"          "ping -c 1 -W 2 1.1.1.1; echo rc=\$?" 'rc=[12] $'

if [ "$failed" = 0 ]; then
  echo "all checks passed"
else
  echo "$failed check(s) failed: see the README, Troubleshooting"
  exit 1
fi
