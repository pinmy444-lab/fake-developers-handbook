#!/usr/bin/env python3
"""Local TCP forwarder for the Bridge wire (generalized edition).

Why this exists: the bench reaches the phone's wireless-debugging port over a
Tailscale tailnet. If your bench can already route to the phone's tailnet
address, you do not need this script at all: run
    adb connect <phone-tailnet-ip>:<wireless-debugging-port>
and skip the forwarder.

Some benches sit behind a proxy and cannot open that connection directly.
This forwarder listens on 127.0.0.1:<port> and relays each connection to
<target-host>:<port> through an HTTP CONNECT proxy taken from the
HTTPS_PROXY environment variable, with the proxy port replaced by
PROXY_PORT (default 3130).

Usage:
    TARGET_HOST=<phone-tailnet-ip> python3 connect_forward.py <port> [more ports...]

TARGET_HOST has no default on purpose. It is your phone's address on your
tailnet, and it belongs in your environment, not in a public file.
"""
import base64
import os
import select
import socket
import sys
import threading
from urllib.parse import urlparse

TARGET_HOST = os.environ.get("TARGET_HOST", "")
PROXY_PORT = int(os.environ.get("PROXY_PORT", "3130"))


def tunnel_proxy_parts():
    raw = os.environ["HTTPS_PROXY"]
    p = urlparse(raw)
    auth = None
    if p.username:
        creds = p.username + ":" + (p.password or "")
        auth = base64.b64encode(creds.encode()).decode()
    return p.hostname, PROXY_PORT, auth


def open_tunnel(target_host, target_port):
    proxy_host, proxy_port, auth = tunnel_proxy_parts()
    s = socket.create_connection((proxy_host, proxy_port), timeout=30)
    lines = [
        f"CONNECT {target_host}:{target_port} HTTP/1.1",
        f"Host: {target_host}:{target_port}",
    ]
    if auth:
        lines.append(f"Proxy-Authorization: Basic {auth}")
    lines.append("")
    lines.append("")
    s.sendall("\r\n".join(lines).encode())
    # Read the response one byte at a time so no bytes of the tunneled
    # stream that arrive in the same packet as the response headers are
    # swallowed. The adb pairing server speaks first; losing its opening
    # message breaks the handshake.
    buf = b""
    while not buf.endswith(b"\r\n\r\n"):
        chunk = s.recv(1)
        if not chunk:
            raise ConnectionError("proxy closed during CONNECT")
        buf += chunk
    status = buf.split(b"\r\n", 1)[0].decode(errors="replace")
    if " 200 " not in status and not status.endswith(" 200"):
        raise ConnectionError(f"CONNECT failed: {status}")
    return s


def relay(a, b):
    try:
        while True:
            r, _, _ = select.select([a, b], [], [], 60)
            if not r:
                break
            for src in r:
                data = src.recv(65536)
                if not data:
                    return
                (b if src is a else a).sendall(data)
    except OSError:
        pass
    finally:
        for s in (a, b):
            try:
                s.close()
            except OSError:
                pass


def serve(port):
    ls = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    ls.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    ls.bind(("127.0.0.1", port))
    ls.listen(16)
    print(f"listening 127.0.0.1:{port} -> {TARGET_HOST}:{port}", flush=True)
    while True:
        client, _ = ls.accept()
        try:
            upstream = open_tunnel(TARGET_HOST, port)
        except Exception as e:
            print(f"tunnel error on {port}: {e}", flush=True)
            client.close()
            continue
        threading.Thread(target=relay, args=(client, upstream), daemon=True).start()


if __name__ == "__main__":
    if not TARGET_HOST:
        sys.exit("Set TARGET_HOST to your phone's tailnet address first.")
    ports = [int(x) for x in sys.argv[1:]]
    if not ports:
        sys.exit("Usage: connect_forward.py <port> [more ports...]")
    for p in ports[:-1]:
        threading.Thread(target=serve, args=(p,), daemon=True).start()
    serve(ports[-1])
