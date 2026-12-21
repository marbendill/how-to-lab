#!/usr/bin/env bash
# setup.sh: makes sure the Ubuntu server has what the exercises need. Run it inside the server, as root, once
# the log is in /opt/log_pipeline (README, Step 2):
#
#   prlctl exec ubuntu-server bash -s < setup.sh       # Parallels: from the Mac, in this folder
#   sudo bash /opt/log_pipeline/setup.sh               # anywhere else: in the server, as lab
#
# It only checks, and changes nothing:
#   - the user lab exists, has a home folder, and its shell is bash (!!, Ctrl-R and {20..26} are bash's);
#   - the commands the video uses are installed (cut, sort, uniq, head, tail, wc, grep, tee, tr, cat, date);
#   - the log is there: /opt/log_pipeline/access.log. It says how many lines it has, and whether it is the
#     video's own log (the access.log of this folder) or one you made yourself.
# Another user name: sudo bash setup.sh <name>
set -euo pipefail
user=${1:-lab}
dir=/opt/log_pipeline
video=42c8dce50d14e9195cce5ec65f278f48291ddc88d13743103e5bdcf279e7fc9b   # sha256 of this folder's access.log
[ "$(id -u)" = 0 ] || { echo "setup: run it as root: sudo bash setup.sh" >&2; exit 1; }
id "$user" >/dev/null 2>&1 || { echo "setup: there is no user $user on this server (see the README, step 1)" >&2; exit 1; }
home=$(getent passwd "$user" | cut -d: -f6)
[ -d "$home" ] || { echo "setup: $user has no home folder ($home)" >&2; exit 1; }
shell=$(getent passwd "$user" | cut -d: -f7)
[ "${shell##*/}" = bash ] || { echo "setup: the shell of $user is $shell, not bash. Change it: sudo chsh -s /bin/bash $user" >&2; exit 1; }

# The commands, and the Ubuntu package each comes from. Nothing can be installed here: the server is cut off.
declare -A package=([grep]=grep)
missing=() packages=()
for tool in cut sort uniq head tail wc grep tee tr cat date sha256sum; do
  command -v "$tool" >/dev/null || { missing+=("$tool"); packages+=("${package[$tool]:-coreutils}"); }
done
if [ ${#missing[@]} -gt 0 ]; then
  echo "setup: missing ${missing[*]}. Connect the server to the internet for a moment (README, Troubleshooting) and run:" >&2
  echo "       sudo apt update && sudo apt install -y $(printf '%s\n' "${packages[@]}" | sort -u | paste -sd ' ')" >&2
  exit 1
fi

[ -s "$dir/access.log" ] || { echo "setup: there is no $dir/access.log yet. Put the log in the server first (README, step 2)" >&2; exit 1; }
lines=$(wc -l < "$dir/access.log")
if [ "$(sha256sum < "$dir/access.log" | cut -d ' ' -f 1)" = "$video" ]; then which="the video's own log"; else which="a log of your own"; fi

echo "setup: $(hostname) is ready: $user has a home folder and bash, the video's commands are installed, $dir/access.log has $lines lines ($which)"
