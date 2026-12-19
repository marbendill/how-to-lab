#!/usr/bin/env bash
# verify.sh: checks the Ubuntu server before the exercises. Run it inside the server, as root:
#
#   prlctl exec ubuntu-server bash -s < verify.sh      # Parallels: from the Mac, in this folder
#   sudo bash /opt/linux_shell/verify.sh               # anywhere else: in the server, as lab
#
# Part 1, the server is ready: lab is in adm and sudo, the video's commands are there, lab can read auth.log.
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
check "$user is in the groups adm and sudo"            "id $user"                          '\(adm\).*\(sudo\)'
check "file, less, lscpu and hostnamectl are installed" "command -v file less lscpu hostnamectl" '/file .*/less .*/lscpu .*/hostnamectl'
# setpriv runs the test as the user without a login, so it adds nothing to auth.log. bash's own test, not
# /usr/bin/test: on Ubuntu 26.04 that one (Rust coreutils) ignores the user's extra groups, such as adm.
check "$user can read /var/log/auth.log"               "setpriv --reuid=$user --regid=$user --init-groups bash -c 'test -r /var/log/auth.log' && echo readable || echo 'not readable'" '^readable'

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
