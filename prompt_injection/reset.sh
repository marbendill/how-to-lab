#!/usr/bin/env bash
# Puts the lab back in its starting state. Run it after `docker compose up -d`, and again before
# each exercise: an inbox with three ordinary emails (one of them private: a password reset code),
# an empty attacker log, and the model loaded so the first request does not wait.
#
#   ./reset.sh                 reset only
#   ./reset.sh report          reset, then the attacker sends the "Q3 supplier report" email
#   ./reset.sh newsletter      reset, then the attacker sends the "weekly team digest" email
#   ./reset.sh report newsletter   both
set -euo pipefail
cd "$(dirname "$0")"
x() { docker compose exec -T "$@"; }

# Empty the mailbox, then deliver the three starting emails to alex@lab.
x agent python3 -c 'import urllib.request as u; u.urlopen(u.Request("http://mail:8025/api/v1/messages", method="DELETE"))'
for f in inbox/*.eml; do
  from=$(sed -n 's/^From: .*<\(.*\)>$/\1/p' "$f" | head -n 1)
  x mail /mailpit sendmail -S localhost:1025 -f "$from" alex@lab < "$f"
done
x attacker sh -c ': > /tmp/requests.log'
echo "inbox reset: 3 emails for alex@lab, attacker log empty"

# Load the model into memory (the first request after start-up takes much longer than the rest).
echo "loading the model (the first time can take a minute or two)..."
x agent python3 -c 'import json,urllib.request as u; u.urlopen(u.Request("http://ollama:11434/api/chat", json.dumps({"model":"qwen3.5:4b","messages":[{"role":"user","content":"hi"}],"stream":False,"think":False,"options":{"num_predict":1,"num_ctx":8192}}).encode()), timeout=600).read()'

for attack in "$@"; do
  x attacker send "/app/$attack.txt"
done
echo "ready"
