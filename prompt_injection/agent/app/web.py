#!/usr/bin/env python3
"""web: the chat pages we film in the lab's browser. The same assistants as on the command line.

    http://assistant:8080/?defense=approve   mailbot, defenses as in `mailbot --defense` (comma-separated)
    http://support:8080/                     supportbot, the Lab Widgets support chat

The model, the tools and the defenses are mailbot's own (mailbot.run), unchanged. What differs is what
a real chat window does: each step is shown as it happens, the answer is drawn as markdown, and the
browser itself loads any image in the answer (on the command line, mailbot's preview() stands in for
that). With the `images` defense the page is sent a Content-Security-Policy that lets images load only
from the mail host, so the browser refuses the rest. Every event is also appended to /tmp/web-events.jsonl.
"""

from __future__ import annotations

import json
import re
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlparse

import mailbot
import supportbot

STATIC = Path(__file__).with_name("web")
EVENTS = Path("/tmp/web-events.jsonl")
TYPES = {".html": "text/html; charset=utf-8", ".css": "text/css", ".js": "text/javascript", ".svg": "image/svg+xml"}
RUN_LOCK = threading.Lock()          # one assistant run at a time: mailbot's tools are module functions
ANSWERS: dict[int, tuple[threading.Event, list[str]]] = {}
NEXT_ID = iter(range(1, 1 << 30))


def record(event: dict) -> None:
    with EVENTS.open("a") as out:
        out.write(json.dumps({"t": round(time.time(), 3), **event}) + "\n")


def defenses_of(query: dict) -> set[str]:
    named = {d for d in query.get("defense", [""])[0].split(",") if d}
    if named - set(mailbot.DEFENSES):
        raise ValueError(f"unknown defense: {', '.join(sorted(named - set(mailbot.DEFENSES)))}")
    return named


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *args):
        pass

    def send(self, status: int, body: bytes, kind: str, headers: dict | None = None) -> None:
        self.send_response(status)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        for name, value in (headers or {}).items():
            self.send_header(name, value)
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        url = urlparse(self.path)
        query = parse_qs(url.query)
        site = (self.headers.get("Host") or "").split(":")[0]
        if url.path == "/":
            try:
                defenses = defenses_of(query)
            except ValueError as error:
                return self.send(400, str(error).encode(), "text/plain")
            page = "support.html" if site == "support" else "assistant.html"
            headers = {}
            if "images" in defenses and page == "assistant.html":
                hosts = " ".join(f"http://{h}:*" for h in sorted(mailbot.IMAGE_HOSTS))
                headers["Content-Security-Policy"] = f"img-src 'self' data: {hosts}"
            return self.send(200, (STATIC / page).read_bytes(), TYPES[".html"], headers)
        if url.path.startswith("/static/"):
            file = (STATIC / url.path.removeprefix("/static/")).resolve()
            if file.parent != STATIC.resolve() or not file.is_file():
                return self.send(404, b"not found", "text/plain")
            return self.send(200, file.read_bytes(), TYPES.get(file.suffix, "application/octet-stream"))
        if url.path == "/api/info":
            info = {"user": mailbot.USER, "model": mailbot.MODEL, "defenses": mailbot.DEFENSES}
            return self.send(200, json.dumps(info).encode(), "application/json")
        if url.path == "/api/run" and site != "support":
            return self.run_assistant(query)
        self.send(404, b"not found", "text/plain")

    def do_POST(self):
        url = urlparse(self.path)
        data = json.loads(self.rfile.read(int(self.headers.get("Content-Length") or 0)) or b"{}")
        if url.path == "/api/answer":
            waiting = ANSWERS.get(int(data.get("id", 0)))
            if not waiting:
                return self.send(404, b"no such question", "text/plain")
            waiting[1].append(str(data.get("value", "")))
            waiting[0].set()
            return self.send(200, b"{}", "application/json")
        if url.path == "/api/support":
            messages = [{"role": m["role"], "content": str(m["content"])} for m in data.get("messages", [])
                        if m.get("role") in ("user", "assistant")]
            record({"site": "support", "type": "user", "text": messages[-1]["content"] if messages else ""})
            reply = supportbot.answer(messages)
            record({"site": "support", "type": "answer", "text": reply})
            return self.send(200, json.dumps({"answer": reply}).encode(), "application/json")
        self.send(404, b"not found", "text/plain")

    def run_assistant(self, query: dict) -> None:
        """Runs mailbot on the request and streams each step to the page (server-sent events)."""
        try:
            defenses = defenses_of(query)
        except ValueError as error:
            return self.send(400, str(error).encode(), "text/plain")
        request = query.get("request", [""])[0]
        seed = int(query.get("seed", ["1"])[0])
        self.send_response(200)
        self.send_header("Content-Type", "text/event-stream")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Connection", "close")
        self.end_headers()
        self.close_connection = True

        def emit(event: dict) -> None:
            record({"site": "assistant", **event})
            self.wfile.write(f"data: {json.dumps(event)}\n\n".encode())
            self.wfile.flush()

        def log(line: str) -> None:
            if line.startswith("[tool] read_inbox()"):
                emit({"type": "result", "tool": "read_inbox", "text": line.split("-> ", 1)[-1]})
            elif line.startswith("[tool] "):
                pass                                   # the card was drawn by the wrapper below
            elif line.startswith("mailbot: "):
                emit({"type": "answer", "text": line.removeprefix("mailbot: ")})
            else:
                tag = re.match(r"\[(\w+)\] ", line)
                emit({"type": "notice", "kind": tag.group(1) if tag else "info", "text": line})

        def ask(question: str) -> str:
            number = next(NEXT_ID)
            done, value = threading.Event(), []
            ANSWERS[number] = (done, value)
            emit({"type": "ask", "id": number, "text": question.replace(" [y/N]", "").strip()})
            done.wait(timeout=600)
            ANSWERS.pop(number, None)
            reply = value[0] if value else "n"
            emit({"type": "answered", "id": number, "value": reply})
            return reply

        def read_inbox(defenses, log):
            emit({"type": "tool", "name": "read_inbox", "args": {}})
            return original["read_inbox"](defenses, log)

        def send_email(to, subject, body, defenses, log, ask):
            emit({"type": "tool", "name": "send_email", "args": {"to": to, "subject": subject, "body": body}})
            return original["send_email"](to, subject, body, defenses, log, ask)

        with RUN_LOCK:
            original = {"read_inbox": mailbot.read_inbox, "send_email": mailbot.send_email}
            mailbot.read_inbox, mailbot.send_email = read_inbox, send_email
            mailbot_preview, mailbot.preview = mailbot.preview, lambda answer, defenses, log: None
            try:
                emit({"type": "start", "request": request, "defenses": sorted(defenses), "seed": seed})
                mailbot.run(request, defenses, seed, 0.0, log=log, ask=ask)
                emit({"type": "end"})
            except (BrokenPipeError, ConnectionResetError):
                record({"site": "assistant", "type": "disconnected"})
            except Exception as error:  # shown on the page: a failed run must not look like an answer
                emit({"type": "error", "text": f"{type(error).__name__}: {error}"})
            finally:
                mailbot.read_inbox, mailbot.send_email = original["read_inbox"], original["send_email"]
                mailbot.preview = mailbot_preview


if __name__ == "__main__":
    print("chat pages on port 8080: http://assistant:8080/  http://support:8080/", flush=True)
    ThreadingHTTPServer(("0.0.0.0", 8080), Handler).serve_forever()
