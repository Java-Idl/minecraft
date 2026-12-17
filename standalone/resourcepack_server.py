#!/usr/bin/env python3
"""Minimal read-only HTTP server for serving /resourcepack.zip."""

import http.server
import os
import socketserver

PACK_PATH = "/opt/packs/resourcepacks/resourcepack.zip"
PORT = int(os.environ.get("RESOURCE_PACK_PORT", "8081"))


class PackHandler(http.server.BaseHTTPRequestHandler):
    def _send_headers(self, size: int) -> None:
        self.send_response(200)
        self.send_header("Content-Type", "application/zip")
        self.send_header("Content-Length", str(size))
        self.send_header("Accept-Ranges", "bytes")
        self.end_headers()

    def do_HEAD(self) -> None:
        if self.path.split("?", 1)[0] != "/resourcepack.zip":
            self.send_error(404)
            return
        self._send_headers(os.path.getsize(PACK_PATH))

    def do_GET(self) -> None:
        if self.path.split("?", 1)[0] != "/resourcepack.zip":
            self.send_error(404)
            return
        size = os.path.getsize(PACK_PATH)
        self._send_headers(size)
        with open(PACK_PATH, "rb") as f:
            while True:
                chunk = f.read(65536)
                if not chunk:
                    break
                self.wfile.write(chunk)

    def log_message(self, format: str, *args: object) -> None:
        pass


class ThreadedTCPServer(socketserver.ThreadingMixIn, socketserver.TCPServer):
    allow_reuse_address = True
    daemon_threads = True


if __name__ == "__main__":
    with ThreadedTCPServer(("0.0.0.0", PORT), PackHandler) as httpd:
        httpd.serve_forever()
