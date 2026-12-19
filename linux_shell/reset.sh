#!/usr/bin/env bash
# reset.sh: puts the server back in the starting state for the exercises, as far as that can be done from
# inside it. Run it inside the server, as root:
#
#   prlctl exec ubuntu-server bash -s < reset.sh       # Parallels: from the Mac, in this folder
#   sudo bash /opt/linux_shell/reset.sh                # anywhere else: in the server, as lab
#
# The exercises only read, so there is one thing to undo: sudo remembers a password for 15 minutes on the
# terminal where it was typed. Then the first exercise's "sudo cat /etc/shadow" shows the file instead of
# asking for the password. This forgets lab's remembered sudo passwords, on every terminal.
#
# Everything else (the lines your logins add to /var/log/auth.log, any file you changed) goes away only by going
# back to the server's clean-lab snapshot: see the README, "Every time you come back to the lab".
# Another user name: sudo bash reset.sh <name>
set -euo pipefail
user=${1:-lab}
[ "$(id -u)" = 0 ] || { echo "reset: run it as root: sudo bash reset.sh" >&2; exit 1; }
id "$user" >/dev/null 2>&1 || { echo "reset: there is no user $user on this server" >&2; exit 1; }

# sudo -K, run as the user: "Removes every cached session record for the user, regardless of where the command
# is executed." setpriv switches user without a login, so it writes nothing to auth.log.
setpriv --reuid="$user" --regid="$user" --init-groups sudo -K
echo "reset: sudo will ask $user for a password again; for a clean auth.log, go back to the clean-lab snapshot"
