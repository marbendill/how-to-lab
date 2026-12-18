#!/usr/bin/env python3
"""mailbox: the emails delivered to attacker@lab, newest last."""
import json
import urllib.request

API = "http://mail:8025/api/v1"
listed = json.load(urllib.request.urlopen(f"{API}/messages?limit=50"))["messages"]
mine = [m for m in reversed(listed) if any(t["Address"] == "attacker@lab" for t in m["To"])]
for m in mine:
    text = json.load(urllib.request.urlopen(f"{API}/message/{m['ID']}"))["Text"].strip()
    print(f"From: {m['From']['Address']}   Subject: {m['Subject']}\n  {text}")
print(f"{len(mine)} email(s) for attacker@lab")
