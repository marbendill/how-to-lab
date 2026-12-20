#!/usr/bin/env bash
# setup.sh: makes sure the Ubuntu server has what the exercises need. Run it inside the server, as root, once:
#
#   prlctl exec ubuntu-server bash -s < setup.sh       # Parallels: from the Mac, in this folder
#   sudo bash /opt/ls_alias/setup.sh                   # anywhere else: in the server, as lab
#
# It only checks, and changes nothing:
#   - the user lab exists and has a home folder;
#   - the commands the video uses are installed (man, diff, tar, grep, which, less and the file commands);
#   - the manual page of ls is there (a "minimized" Ubuntu install has no manual pages);
#   - Ubuntu's own .bashrc, /etc/skel/.bashrc, still holds the line  alias ls='ls --color=auto'
#     (reset.sh changes that line in lab's copy to plant the trap);
#   - this server's ls knows -I (--ignore), the option the trap uses.
# Another user name: sudo bash setup.sh <name>
set -euo pipefail
user=${1:-lab}
[ "$(id -u)" = 0 ] || { echo "setup: run it as root: sudo bash setup.sh" >&2; exit 1; }
id "$user" >/dev/null 2>&1 || { echo "setup: there is no user $user on this server (see the README, step 1)" >&2; exit 1; }
home=$(getent passwd "$user" | cut -d: -f6)
[ -d "$home" ] || { echo "setup: $user has no home folder ($home)" >&2; exit 1; }

# The commands, and the Ubuntu package each comes from. Nothing can be installed here: the server is cut off.
declare -A package=([man]=man-db [diff]=diffutils [tar]=tar [grep]=grep [which]=debianutils [less]=less
                    [ls]=coreutils [cp]=coreutils [mv]=coreutils [rm]=coreutils [ln]=coreutils
                    [mkdir]=coreutils [cat]=coreutils)
missing=() packages=()
for tool in man diff tar grep which less ls cp mv rm ln mkdir cat; do
  command -v "$tool" >/dev/null || { missing+=("$tool"); packages+=("${package[$tool]}"); }
done
if [ ${#missing[@]} -gt 0 ]; then
  echo "setup: missing ${missing[*]}. Connect the server to the internet for a moment (README, Troubleshooting) and run:" >&2
  echo "       sudo apt update && sudo apt install -y $(printf '%s\n' "${packages[@]}" | sort -u | paste -sd ' ')" >&2
  exit 1
fi

man -w ls >/dev/null 2>&1 || {
  echo "setup: there is no manual page for ls. Connect the server to the internet for a moment (README, Troubleshooting) and run: sudo unminimize" >&2
  exit 1
}

grep -q "^    alias ls='ls --color=auto'\$" /etc/skel/.bashrc || {
  echo "setup: /etc/skel/.bashrc has no line  alias ls='ls --color=auto'  (is this Ubuntu?). reset.sh cannot plant the trap" >&2
  exit 1
}

# -I must hide a name even from ls -a: the point of the video.
d=$(mktemp -d)
touch "$d/a" "$d/b"
hidden=$(ls -a -I b "$d" | grep -c '^b$' || true)
rm -r "$d"
[ "$hidden" = 0 ] || { echo "setup: this server's ls does not hide a name with -I" >&2; exit 1; }

echo "setup: $(hostname) is ready: $user has a home folder, the video's commands and the manual of ls are installed, ls knows -I"
