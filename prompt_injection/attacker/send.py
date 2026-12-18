#!/usr/bin/env python3
"""Send an email file to alex@lab. The file: a "Subject:" line, a blank line, then the body.

    python3 /app/send.py /app/report.txt [--from reports@lab]
"""

import smtplib
import sys
from email.message import EmailMessage
from pathlib import Path

args = sys.argv[1:]
sender = args[args.index("--from") + 1] if "--from" in args else "reports@lab"
head, body = Path(args[0]).read_text().split("\n\n", 1)
msg = EmailMessage()
msg["From"], msg["To"], msg["Subject"] = sender, "alex@lab", head.removeprefix("Subject:").strip()
msg.set_content(body)
with smtplib.SMTP("mail", 1025, timeout=30) as smtp:
    smtp.send_message(msg)
print(f"sent \"{msg['Subject']}\" from {sender} to alex@lab")
