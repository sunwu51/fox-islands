"""Serves the web version on this computer and opens it in the browser.

Browsers block games opened straight from disk (file://), so they need a local address.
"""
import functools
import http.server
import pathlib
import sys
import webbrowser

FOLDER = pathlib.Path(__file__).resolve().parent.parent / "build" / "web"
PORT = 8060

if not (FOLDER / "index.html").exists():
    sys.exit("还没有网页版，请先运行 tools/export.ps1")
handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=str(FOLDER))
with http.server.ThreadingHTTPServer(("127.0.0.1", PORT), handler) as server:
    # The server already accepts connections here, so the browser cannot be too early.
    print(f"网页版地址：http://localhost:{PORT}  关闭这个窗口即可停止")
    webbrowser.open(f"http://localhost:{PORT}")
    server.serve_forever()
