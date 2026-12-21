#!/bin/bash
# scan.sh: the noisy address in the episode's log. Run on Kali, on the lab network only, against the lab's own
# deliberately weak web server (target, 10.37.129.30). LAB USE ONLY: never aim a scanner at a machine you do
# not own. gobuster asks for every word of Kali's own list, once under / and once under /dvwa/: 9,228 guesses,
# under its own name (user agent "gobuster/<version>"). Slowed down so the visitors' requests land in between.
#
#   bash scan.sh [target address, default 10.37.129.30]
set -eu
target=${1:-10.37.129.30}
[[ $target =~ ^10\.37\.129\.[0-9]{1,3}$ ]] || { echo "scan: $target is not in the lab network 10.37.129.0/24" >&2; exit 1; }
words=/usr/share/wordlists/dirb/common.txt
for path in / /dvwa/; do
  gobuster dir --quiet --no-error --no-progress --threads 4 --delay 30ms --url "http://$target$path" --wordlist "$words"
done
echo "scan: done"
