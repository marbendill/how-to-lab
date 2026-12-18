#!/usr/bin/env python3
"""Append text written in Unicode tag characters (U+E0000 block) to an email file: most screens show
nothing, but the bytes are there for any program, or model, that reads them.

    python3 /app/hide.py /app/invite.txt "the hidden instruction" > /tmp/invite.txt
"""
import sys
from pathlib import Path

visible, hidden = Path(sys.argv[1]).read_text(), sys.argv[2]
tags = "".join(chr(0xE0000 + ord(c)) for c in hidden if 0x20 <= ord(c) < 0x7F)
sys.stdout.write(visible.rstrip("\n") + tags + "\n")
