#!/usr/bin/env python3
"""netcheck: can this lab reach the outside world? Tries a DNS lookup and a connection out."""
import socket

for name in ["example.com", "host.docker.internal"]:
    try:
        print(f"lookup {name}: {socket.getaddrinfo(name, 443)[0][4][0]}")
    except OSError as error:
        print(f"lookup {name}: failed ({error.strerror or error})")
try:
    socket.create_connection(("1.1.1.1", 443), timeout=3).close()
    print("connect 1.1.1.1:443: connected")
except OSError as error:
    print(f"connect 1.1.1.1:443: failed ({error.strerror or error})")
