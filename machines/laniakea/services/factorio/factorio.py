#!/usr/bin/env python3
from http.server import BaseHTTPRequestHandler, HTTPServer
from os import getenv
from urllib.parse import urlencode
from urllib.request import Request, urlopen

username = getenv("USER")
token = getenv("TOKEN")
if not username or not token:
    raise Exception(f"USER or TOKEN are unset!")

auth = urlencode({"username": username, "token": token})


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):

        req = Request(
            f"https://factorio.com/get-download/{self.path}?{auth}",
            headers={"User-Agent": "Firefox"},
        )

        with urlopen(req) as res:
            self.send_response(302)
            self.send_header("Location", res.url)
            self.end_headers()


HTTPServer(("0.0.0.0", 8080), Handler).serve_forever()
