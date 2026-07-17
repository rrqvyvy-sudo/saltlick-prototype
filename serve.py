"""Dev HTTP server (port 8422) — dipakai preview & tunnel localhost.run.

Sama dengan `python3 -m http.server` tapi dengan MIME type yang benar
untuk model 3D: Safari/Quick Look menolak USDZ tanpa
`model/vnd.usdz+zip`.

CACHE DIMATIKAN TOTAL: SimpleHTTPRequestHandler bawaan mengirim
Last-Modified tanpa Cache-Control, jadi Safari (dan browser lain)
boleh memakai "heuristic freshness" dan diam-diam menyajikan versi
lama dari cache-nya sendiri selama beberapa jam — walau file di
server SUDAH diperbaiki. Ini pernah terbukti jadi biang keladi bug
QR code basi, dan kemungkinan besar juga penyebab bug "send order"
yang terlihat sudah diperbaiki di sini tapi belum terlihat di HP.
"""
import http.server
import os

ROOT = os.path.dirname(os.path.abspath(__file__))
os.chdir(ROOT)


class NoCacheHandler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cache-Control", "no-store, no-cache, must-revalidate, max-age=0")
        self.send_header("Pragma", "no-cache")
        self.send_header("Expires", "0")
        super().end_headers()


Handler = NoCacheHandler
Handler.extensions_map.update({
    ".usdz": "model/vnd.usdz+zip",
    ".glb": "model/gltf-binary",
})

httpd = http.server.HTTPServer(("0.0.0.0", 8422), Handler)
print("HTTP dev server: http://0.0.0.0:8422 (SALTLICK prototype, no-cache)")
httpd.serve_forever()
