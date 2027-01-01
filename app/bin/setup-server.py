#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""Minimal LAN setup-key form for NetBird Manager on webOS."""
import os, sys, json, signal, socket
# webOS 4 ships a cut-down Python: keep imports to the bare minimum

TOKEN = os.environ.get("NB_SETUP_TOKEN", "")
LIFETIME = int(os.environ.get("NB_SETUP_TTL", "300"))
PORT = int(os.environ.get("NB_SETUP_PORT", "8765"))
APP = os.environ.get("NB_APP", "/media/developer/apps/usr/palm/applications/com.netbird.webos/bin")
DATA = os.environ.get("NB_DATA", "/media/developer/netbird")
CTL = os.path.join(APP, "nb-ctl.sh")
STATUS_FILE = os.path.join(DATA, "setup-status.json")

FORM = """<!DOCTYPE html>
<html><head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1">
<title>NetBird TV Setup</title>
<style>
body{font-family:system-ui,sans-serif;background:#121212;color:#eee;margin:0;padding:24px}
h1{font-size:1.3rem;margin:0 0 8px}
p{color:#aaa;font-size:.9rem}
input,button{width:100%;box-sizing:border-box;font-size:1.05rem;padding:14px;margin:8px 0;
border-radius:10px;border:1px solid #333;background:#1c1c1c;color:#eee}
button{background:#2f9e44;border:none;font-weight:600;margin-top:12px}
button:active{opacity:.85}
.ok{background:#1a3a22;border:1px solid #2f9e44;padding:16px;border-radius:10px}
.err{background:#3a1a1a;border:1px solid #c44;padding:16px;border-radius:10px}
</style></head><body>
<h1>NetBird &middot; TV setup</h1>
<p>Enter your setup key. This page is served by your TV on the local network.</p>
<form method="POST" action="/register?t=__TOKEN__">
<input name="key" placeholder="Setup key" required autocomplete="off" autocapitalize="off" spellcheck="false">
<input name="url" placeholder="Management URL (optional)">
<button type="submit">Register TV</button>
</form>
</body></html>
"""

OK = """<!DOCTYPE html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>OK</title><style>body{font-family:system-ui;background:#121212;color:#eee;padding:24px}
.ok{background:#1a3a22;border:1px solid #2f9e44;padding:16px;border-radius:10px}</style></head>
<body><div class="ok"><h1>Sent to TV</h1><p>Registration started on the TV. You can close this tab and check the TV screen.</p></div></body></html>
"""

ERR = """<!DOCTYPE html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Error</title><style>body{font-family:system-ui;background:#121212;color:#eee;padding:24px}
.err{background:#3a1a1a;border:1px solid #c44;padding:16px;border-radius:10px}</style></head>
<body><div class="err"><h1>Error</h1><p>%s</p></div></body></html>
"""

def write_status(obj):
    try:
        if not os.path.isdir(DATA):
            os.makedirs(DATA)
        with open(STATUS_FILE, "w") as f:
            json.dump(obj, f)
    except Exception:
        pass

def unquote(v):
    parts = v.replace("+", " ").split("%")
    out = parts[0]
    for x in parts[1:]:
        try:
            out += chr(int(x[:2], 16)) + x[2:]
        except ValueError:
            out += "%" + x
    return out

def fields(text):
    d = {}
    for pair in text.split("&"):
        k, _, v = pair.partition("=")
        d[unquote(k)] = unquote(v).strip()
    return d

def same(a, b):
    if len(a) != len(b):
        return False
    r = 0
    for x, y in zip(a, b):
        r |= ord(x) ^ ord(y)
    return r == 0

def text(data):
    return data if isinstance(data, str) else data.decode("latin-1")

def reply(conn, code, body):
    data = body if isinstance(body, bytes) else body.encode("utf-8")
    head = ("HTTP/1.1 %s\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: %d\r\n"
            "Cache-Control: no-store\r\nReferrer-Policy: no-referrer\r\nConnection: close\r\n\r\n") % (code, len(data))
    conn.sendall(head.encode("ascii") + data)

def fail(conn, message, status):
    write_status({"ok": False, "phase": "failed", "msg": status})
    reply(conn, "400 Bad Request", ERR % message)

def register(conn, form):
    key = form.get("key", "")
    url = form.get("url", "")
    ok = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
    if not key or not all(c in ok + "-_" for c in key):
        return fail(conn, "Invalid setup key.", "invalid key")
    if url and not (url.startswith(("http://", "https://")) and all(c in ok + "-_.:/" for c in url)):
        return fail(conn, "Invalid management URL.", "invalid url")
    write_status({"ok": True, "phase": "registering"})
    signal.alarm(150)
    pipe = os.popen("sh '%s' register '%s' '%s' 2>&1" % (CTL, key, url))
    out = pipe.read()[-500:]
    failed = pipe.close()
    if failed is None:
        write_status({"ok": True, "phase": "done", "msg": out})
        reply(conn, "200 OK", OK)
    else:
        write_status({"ok": False, "phase": "failed", "msg": out})
        reply(conn, "500 Error", ERR % "Registration failed on the TV.")
    os._exit(0)

def handle(conn):
    conn.settimeout(15)
    data = ""
    while "\r\n\r\n" not in data and len(data) < 8192:
        chunk = text(conn.recv(2048))
        if not chunk:
            return
        data += chunk
    head, _, body = data.partition("\r\n\r\n")
    lines = head.split("\r\n")
    first = lines[0].split(" ")
    if len(first) < 2:
        return
    method, path = first[0], first[1]
    query = fields(path.partition("?")[2])
    if not TOKEN or not same(query.get("t", ""), TOKEN):
        return reply(conn, "403 Forbidden", ERR % "Scan the QR code on the TV again.")
    if method == "GET":
        return reply(conn, "200 OK", FORM.replace("__TOKEN__", TOKEN))
    length = 0
    for line in lines[1:]:
        name, _, value = line.partition(":")
        if name.lower() == "content-length" and value.strip().isdigit():
            length = min(int(value), 4096)
    while len(body) < length:
        chunk = text(conn.recv(2048))
        if not chunk:
            break
        body += chunk
    register(conn, fields(body))

def expire(*_):
    write_status({"ok": False, "phase": "expired"})
    os._exit(0)

def main():
    if not os.path.isdir(DATA):
        os.makedirs(DATA)
    write_status({"ok": True, "phase": "waiting"})
    server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    server.bind(("0.0.0.0", PORT))
    server.listen(5)
    signal.signal(signal.SIGALRM, expire)
    signal.alarm(LIFETIME)
    print("listening on %s" % PORT)
    sys.stdout.flush()
    while True:
        conn = server.accept()[0]
        try:
            handle(conn)
        except Exception as e:
            sys.stderr.write("request failed: %s\n" % e)
        conn.close()

if __name__ == "__main__":
    main()
