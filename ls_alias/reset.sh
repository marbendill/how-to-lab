#!/usr/bin/env bash
# reset.sh: puts lab's home folder in the starting state of the video, trap included. Run it inside the
# server, as root, before the exercises and every time you want to start again:
#
#   prlctl exec ubuntu-server bash -s < reset.sh       # Parallels: from the Mac, in this folder
#   sudo bash /opt/ls_alias/reset.sh                   # anywhere else: in the server, as lab
#
# What it does, as the user lab, in lab's home folder:
#   - removes what the exercises make (evidence/, hard.txt, soft.txt) and the files it plants itself;
#   - puts Ubuntu's own .bashrc back (a copy of /etc/skel/.bashrc);
#   - writes three small text files: notes.txt, todo.txt, hunter2.txt;
#   - plants what "someone before you" left: loot.tar.gz, an archive of three files any user can read
#     (/etc/passwd, /etc/group, /etc/hostname), and one changed line in .bashrc that makes ls skip it.
# Nothing here is a real secret, and nothing leaves the server. If lab's .bashrc holds changes of your own,
# they are lost: this lab is not the place for them.
#
# A shell that is already open keeps the alias it started with: log in as lab again after running this.
# Another user name: sudo bash reset.sh <name>
set -euo pipefail
user=${1:-lab}
[ "$(id -u)" = 0 ] || { echo "reset: run it as root: sudo bash reset.sh" >&2; exit 1; }
id "$user" >/dev/null 2>&1 || { echo "reset: there is no user $user on this server" >&2; exit 1; }

# su - gives the user's own login environment (home folder, umask), so the files look as in the video.
su - "$user" -c 'bash -s' <<'PLANT'
set -eu
cd "$HOME"
rm -rf evidence hard.txt soft.txt loot.tar.gz notes.txt todo.txt hunter2.txt
cp /etc/skel/.bashrc .bashrc

printf '%s\n' 'ubuntu-server notes' '- backups run from cron at 02:00' '- ask before a reboot' > notes.txt
printf '%s\n' 'rotate the SSH keys' 'update the packages' > todo.txt
printf '%s\n' '*******' > hunter2.txt

# The trap: -I (--ignore) hides a name even from `ls -a`.
tar -czf loot.tar.gz -C /etc passwd group hostname
sed -i "s|^    alias ls='ls --color=auto'\$|    alias ls='ls --color=auto -I loot.tar.gz'|" .bashrc
grep -q -- "-I loot.tar.gz" .bashrc
PLANT

echo "reset: the starting state is in $(getent passwd "$user" | cut -d: -f6): 3 text files, loot.tar.gz and one changed line in .bashrc. Log in as $user again"
