#!/usr/bin/env python3
"""Static HTTP server for OpenTaiko WASM with COOP/COEP, application/wasm, /data/ mapping, and HTTP Range support."""
import mimetypes
import os
import re
import sys
import urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

mimetypes.add_type("application/wasm", ".wasm")
mimetypes.add_type("application/javascript", ".js")
mimetypes.add_type("application/javascript", ".mjs")
mimetypes.add_type("application/json", ".json")

WWWROOT = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else "/tmp/ot-pub/wwwroot"
DATA_ROOT = os.path.abspath(sys.argv[2]) if len(sys.argv) > 2 else "/tmp/repo/OpenTaiko-src/OpenTaiko"
PORT = int(sys.argv[3]) if len(sys.argv) > 3 else 8089


class WasmHandler(BaseHTTPRequestHandler):
    def log_message(self, format, *args):
        if "404" in str(args) or "500" in str(args):
            super().log_message(format, *args)

    def _resolve_path(self):
        parsed = urllib.parse.urlparse(self.path)
        path = urllib.parse.unquote(parsed.path)
        if path.startswith("/data/"):
            rel = path[len("/data/"):].lstrip("/")
            full = os.path.normpath(os.path.join(DATA_ROOT, rel))
            if not full.startswith(DATA_ROOT):
                return None
            return full
        if path == "/" or path == "":
            path = "/index.html"
        rel = path.lstrip("/")
        full = os.path.normpath(os.path.join(WWWROOT, rel))
        if not full.startswith(WWWROOT):
            return None
        return full

    def _send_file(self, send_body: bool):
        full = self._resolve_path()
        if not full or not os.path.isfile(full):
            self.send_error(404, "Not found")
            return
        size = os.path.getsize(full)
        ctype, _ = mimetypes.guess_type(full)
        if not ctype:
            ctype = "application/octet-stream"

        range_header = self.headers.get("Range")
        start, end = 0, size - 1
        status = 200
        if range_header:
            m = re.match(r"bytes=(\d*)-(\d*)", range_header)
            if m:
                if m.group(1):
                    start = int(m.group(1))
                if m.group(2):
                    end = min(int(m.group(2)), size - 1)
                if start <= end < size:
                    status = 206

        length = max(0, end - start + 1)
        self.send_response(status)
        self.send_header("Content-Type", ctype)
        self.send_header("Accept-Ranges", "bytes")
        self.send_header("Content-Length", str(length))
        self.send_header("Cache-Control", "no-store")
        if status == 206:
            self.send_header("Content-Range", f"bytes {start}-{end}/{size}")
        self.end_headers()

        if send_body and length > 0:
            with open(full, "rb") as f:
                f.seek(start)
                remaining = length
                while remaining > 0:
                    chunk = f.read(min(65536, remaining))
                    if not chunk:
                        break
                    self.wfile.write(chunk)
                    remaining -= len(chunk)

    def do_HEAD(self):
        self._send_file(False)

    def do_GET(self):
        self._send_file(True)


if __name__ == "__main__":
    print(f"Serving {WWWROOT} (+ /data -> {DATA_ROOT}) on http://127.0.0.1:{PORT}")
    ThreadingHTTPServer(("127.0.0.1", PORT), WasmHandler).serve_forever()
