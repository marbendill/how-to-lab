#!/usr/bin/env bash
# setup.sh: makes sure the Ubuntu server has what the exercises need. Run it inside the server, as root, once:
#
#   prlctl exec ubuntu-server bash -s < setup.sh       # Parallels: from the Mac, in this folder
#   sudo bash /opt/linux_shell/setup.sh                # anywhere else: in the server, as lab
#
# It checks, and fixes only what is missing:
#   - the commands the video uses are installed (sudo, tail, ls, id, cat, hostnamectl, file, less, lscpu);
#   - the user lab is in the groups adm (read the logs) and sudo (run commands as root), as Ubuntu makes its
#     first user;
#   - /var/log/auth.log exists and the group adm can read it.
# On a server built with the hacking_lab guide it changes nothing. Running it again changes nothing.
# Another user name: sudo bash setup.sh <name>
set -euo pipefail
user=${1:-lab}
[ "$(id -u)" = 0 ] || { echo "setup: run it as root: sudo bash setup.sh" >&2; exit 1; }
id "$user" >/dev/null 2>&1 || { echo "setup: there is no user $user on this server (see the README, step 1)" >&2; exit 1; }

# The commands, and the Ubuntu package each comes from. Nothing can be installed here: the server is cut off.
declare -A package=([sudo]=sudo [tail]=coreutils [ls]=coreutils [id]=coreutils [cat]=coreutils
                    [hostnamectl]=systemd [file]=file [less]=less [lscpu]=util-linux)
missing=() packages=()
for tool in sudo tail ls id cat hostnamectl file less lscpu; do
  command -v "$tool" >/dev/null || { missing+=("$tool"); packages+=("${package[$tool]}"); }
done
if [ ${#missing[@]} -gt 0 ]; then
  echo "setup: missing ${missing[*]}. Connect the server to the internet for a moment (README, Troubleshooting) and run:" >&2
  echo "       sudo apt update && sudo apt install -y $(printf '%s\n' "${packages[@]}" | sort -u | paste -sd ' ')" >&2
  exit 1
fi

for group in adm sudo; do
  if ! id -nG "$user" | tr ' ' '\n' | grep -qx "$group"; then
    usermod -aG "$group" "$user"
    echo "setup: added $user to the group $group"
  fi
done

# rsyslog writes auth.log; Ubuntu gives it to syslog:adm with mode 0640.
log=/var/log/auth.log
[ -f "$log" ] || { echo "setup: $log does not exist. Is rsyslog installed? (sudo apt install -y rsyslog)" >&2; exit 1; }
if [ "$(stat -c %G "$log")" != adm ]; then chgrp adm "$log"; echo "setup: $log now belongs to the group adm"; fi
if [ $(( 0$(stat -c %a "$log") & 040 )) = 0 ]; then chmod g+r "$log"; echo "setup: the group adm can now read $log"; fi

echo "setup: $(hostname) is ready: $user is in adm and sudo, adm can read $log, the video's commands are installed"
