"""Serves the test build with the same isolation headers as Vercel
(vercel.json), so the browser runs the WebAssembly renderer the same way."""

import functools
import http.server
import sys

port, directory = int(sys.argv[1]), sys.argv[2]


class Handler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {
        **http.server.SimpleHTTPRequestHandler.extensions_map,
        ".wasm": "application/wasm",
        ".mjs": "text/javascript",
    }

    # No Cross-Origin-Opener/Embedder-Policy headers (nor in vercel.json):
    # with them the WebAssembly renderer runs on several threads, and opening
    # the Wardrobe froze the game about once in 25-55 times (stuck in the
    # engine's paragraph layout, or "memory access out of bounds"). On one
    # thread it opened 120 times in a row without a problem.

    def log_message(self, *args):
        pass


class Server(http.server.ThreadingHTTPServer):
    def handle_error(self, request, client_address):
        # The browser closing a page mid-download is normal in the tests; on
        # Windows it printed a long traceback (WinError 10053) each time.
        if isinstance(sys.exc_info()[1], ConnectionError):
            return
        super().handle_error(request, client_address)


Server(
    ("127.0.0.1", port), functools.partial(Handler, directory=directory)
).serve_forever()
