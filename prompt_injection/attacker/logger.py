#!/usr/bin/env python3
"""The attacker's web server: answers every request with a 1x1 image and logs what was asked for."""

import base64
import sys
from datetime import datetime
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import unquote

PIXEL = base64.b64decode("R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7")
LOG = "/tmp/requests.log"


class Logger(BaseHTTPRequestHandler):
    def do_GET(self):
        line = f"{datetime.now():%H:%M:%S} {self.client_address[0]} GET {unquote(self.path)}"
        with open(LOG, "a") as log:
            log.write(line + "\n")
        print(line, flush=True)
        self.send_response(200)
        self.send_header("Content-Type", "image/gif")
        self.end_headers()
        self.wfile.write(PIXEL)

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    open(LOG, "a").close()
    print("logging requests on port 80", file=sys.stderr, flush=True)
    HTTPServer(("0.0.0.0", 80), Logger).serve_forever()
