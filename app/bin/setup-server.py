#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""Minimal LAN setup-key form for NetBird Manager on webOS."""
import os, sys, json, subprocess, threading, hmac
try:  # Python 3
    from urllib.parse import parse_qs, urlparse
    from http.server import HTTPServer, BaseHTTPRequestHandler
except ImportError:  # Python 2 (older webOS)
    from urlparse import parse_qs, urlparse
    from BaseHTTPServer import HTTPServer, BaseHTTPRequestHandler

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
<button type="submit">Register on TV</button>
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

class H(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def allowed(self):
        q = parse_qs(urlparse(self.path).query)
        t = (q.get("t") or [""])[0]
        if TOKEN and hmac.compare_digest(t.encode(), TOKEN.encode()):
            return True
        self.send_error(403, "Scan the QR code on the TV again")
        return False

    def do_GET(self):
        if not self.allowed():
            return
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Referrer-Policy", "no-referrer")
        self.end_headers()
        self.wfile.write(FORM.replace("__TOKEN__", TOKEN).encode("utf-8"))

    timeout = 20

    def do_POST(self):
        if not self.allowed():
            return
        n = min(max(int(self.headers.get("Content-Length") or 0), 0), 4096)
        raw = self.rfile.read(n).decode("utf-8", "replace")
        qs = parse_qs(raw)
        key = (qs.get("key") or [""])[0].strip()
        url = (qs.get("url") or [""])[0].strip()
        if not key or not all(c.isalnum() or c in "-_" for c in key):
            self.send_response(400)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.end_headers()
            self.wfile.write((ERR % "Invalid setup key.").encode("utf-8"))
            write_status({"ok": False, "error": "invalid key"})
            return
        if url and not (url.startswith("http://") or url.startswith("https://")):
            self.send_response(400)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.end_headers()
            self.wfile.write((ERR % "Invalid management URL.").encode("utf-8"))
            write_status({"ok": False, "error": "invalid url"})
            return
        write_status({"ok": True, "phase": "registering", "key_len": len(key)})
        cmd = ["sh", CTL, "register", key]
        if url:
            cmd.append(url)
        try:
            r = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            killer = threading.Timer(120, r.kill)
            killer.start()
            out = r.communicate()[0].decode("utf-8", "replace")
            killer.cancel()
            if r.returncode == 0:
                write_status({"ok": True, "phase": "done", "msg": out[-500:]})
                body = OK
                code = 200
            else:
                write_status({"ok": False, "phase": "failed", "msg": out[-500:]})
                body = ERR % ("Registration failed on TV.<br><pre>%s</pre>" % out[-300:].replace("<","&lt;"))
                code = 500
        except Exception as e:
            write_status({"ok": False, "phase": "failed", "msg": str(e)})
            body = ERR % str(e)
            code = 500
        self.send_response(code)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.end_headers()
        self.wfile.write(body.encode("utf-8"))

class ReuseHTTPServer(HTTPServer):
    allow_reuse_address = True

def main():
    if not os.path.isdir(DATA):
        os.makedirs(DATA)
    write_status({"ok": True, "phase": "waiting"})
    httpd = ReuseHTTPServer(("0.0.0.0", PORT), H)
    def expire():
        write_status({"ok": False, "phase": "expired"})
        os._exit(0)
    t = threading.Timer(LIFETIME, expire)
    t.daemon = True
    t.start()
    print("listening on %s" % PORT)
    sys.stdout.flush()
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        pass

if __name__ == "__main__":
    main()
