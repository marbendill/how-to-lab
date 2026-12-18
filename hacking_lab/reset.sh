#!/usr/bin/env bash
# reset.sh: puts lab machines back to their "clean-lab" snapshot. For Parallels Desktop on a Mac: run it in the
# Mac's Terminal, in this folder. (VirtualBox: see the README, "Every time you come back to the lab".)
#
#   ./reset.sh target                 # one machine, for example the target after an exploit broke it
#   ./reset.sh                        # all four machines
#   ./reset.sh "Windows 11" target    # names with a space go in quotes
#
# A snapshot taken while the machine ran comes back running, exactly as it was. Anything done in the machine
# since the snapshot is gone.
set -euo pipefail
snapshot=${SNAPSHOT:-clean-lab}
command -v prlctl >/dev/null || { echo "reset: prlctl not found: this script is for Parallels Desktop on a Mac" >&2; exit 1; }
if [ $# -gt 0 ]; then vms=("$@"); else vms=("Kali Linux" "Windows 11" ubuntu-server target); fi

for vm in "${vms[@]}"; do
  # prlctl snapshot-switch takes the snapshot's ID, not its name: find the ID on the line above the name.
  id=$(prlctl snapshot-list "$vm" -j | grep -B1 "\"name\": \"$snapshot\"" | grep -o '{[0-9a-f-]*}' | head -1)
  [ -n "$id" ] || { echo "reset: $vm has no snapshot named $snapshot (take it first, step 9)" >&2; exit 1; }
  prlctl snapshot-switch "$vm" --id "$id" >/dev/null
  echo "reset: $vm is back at $snapshot"
done
