#!/usr/bin/env bash
# reset.sh: puts lab's home folder in the starting state of the video. Run it inside the server, as root, before
# the exercises and every time you want to start again:
#
#   prlctl exec ubuntu-server bash -s < reset.sh       # Parallels: from the Mac, in this folder
#   sudo bash /opt/log_pipeline/reset.sh               # anywhere else: in the server, as lab
#
# What it does, in lab's home folder:
#   - removes the four files the exercises make: scan.txt, counts.txt, errors.txt and top.txt;
#   - puts a fresh copy of the log there, access.log, owned by lab, from /opt/log_pipeline/access.log.
# It touches nothing else. The log in /opt/log_pipeline stays as it is: that is the copy you keep.
# Another user name: sudo bash reset.sh <name>
set -euo pipefail
user=${1:-lab}
dir=/opt/log_pipeline
video=42c8dce50d14e9195cce5ec65f278f48291ddc88d13743103e5bdcf279e7fc9b   # sha256 of this folder's access.log
[ "$(id -u)" = 0 ] || { echo "reset: run it as root: sudo bash reset.sh" >&2; exit 1; }
id "$user" >/dev/null 2>&1 || { echo "reset: there is no user $user on this server" >&2; exit 1; }
home=$(getent passwd "$user" | cut -d: -f6)
[ -s "$dir/access.log" ] || { echo "reset: there is no $dir/access.log. Put the log in the server first (README, step 2)" >&2; exit 1; }

rm -f "$home/scan.txt" "$home/counts.txt" "$home/errors.txt" "$home/top.txt"
install -o "$user" -g "$(id -gn "$user")" -m 660 "$dir/access.log" "$home/access.log"

lines=$(wc -l < "$home/access.log")
if [ "$(sha256sum < "$home/access.log" | cut -d ' ' -f 1)" = "$video" ]; then which="the video's own log"; else which="a log of your own"; fi
echo "reset: $home/access.log is in place, $lines lines ($which); scan.txt, counts.txt, errors.txt and top.txt are gone"
