#!/usr/bin/env python3
"""Sert le tableau de bord (index.html, sw.js...) et le CSV du collecteur sur le reseau local.
Aucune authentification : a n'exposer que sur un reseau de confiance."""
import argparse, functools, http.server, os

class Handler(http.server.SimpleHTTPRequestHandler):
    csv = None
    def translate_path(self, path):
        if self.csv and path.split("?")[0].endswith("/heatzy_history.csv"):
            return self.csv
        return super().translate_path(path)
    def end_headers(self):
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()

p = argparse.ArgumentParser()
p.add_argument("--root", required=True, help="Dossier du tableau de bord")
p.add_argument("--csv", required=True, help="CSV ecrit par le collecteur")
p.add_argument("--port", type=int, default=8088)
a = p.parse_args()
Handler.csv = os.path.abspath(a.csv)
http.server.ThreadingHTTPServer(("0.0.0.0", a.port), functools.partial(Handler, directory=a.root)).serve_forever()
