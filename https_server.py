"""Dev HTTPS server untuk tes AR di HP — SALTLICK prototype.

Kamera (getUserMedia) dan WebXR hanya aktif di secure origin, jadi
http://<LAN-IP>:8000 biasa tidak cukup. Server ini menyajikan folder
prototype lewat HTTPS self-signed di port 8443.

Jalankan:  python3 https_server.py
Di HP:     https://<LAN-IP>:8443  (terima peringatan sertifikat)
"""
import http.server
import os
import ssl

ROOT = os.path.dirname(os.path.abspath(__file__))
CERT = os.path.join(ROOT, "dev-cert.pem")
KEY = os.path.join(ROOT, "dev-key.pem")

os.chdir(ROOT)


class NoCacheHandler(http.server.SimpleHTTPRequestHandler):
    """Tanpa ini, Safari boleh diam-diam menyajikan versi lama dari
    cache-nya sendiri (heuristic freshness) walau file server sudah
    diperbaiki — pernah jadi biang bug QR basi dan send-order basi."""
    def end_headers(self):
        self.send_header("Cache-Control", "no-store, no-cache, must-revalidate, max-age=0")
        self.send_header("Pragma", "no-cache")
        self.send_header("Expires", "0")
        super().end_headers()


Handler = NoCacheHandler
Handler.extensions_map.update({
    ".usdz": "model/vnd.usdz+zip",   # wajib utk AR Quick Look iOS
    ".glb": "model/gltf-binary",
})
httpd = http.server.HTTPServer(("0.0.0.0", 8443), Handler)
ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
ctx.load_cert_chain(CERT, KEY)
httpd.socket = ctx.wrap_socket(httpd.socket, server_side=True)
print("HTTPS dev server: https://0.0.0.0:8443 (SALTLICK prototype)")
httpd.serve_forever()
