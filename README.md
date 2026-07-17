# SALTLICK — Prototype Spatial Menu · SIIA Studio

Prototype pertama untuk klien: UI spatial glass menu + AR + order langsung ke dashboard admin.

## Isi

| File | Fungsi |
|---|---|
| `index.html` | Prototype utama (UI baru + AR + integrasi order) |
| `saltlick-spatial-menu (1).html` | File UI asli, tidak diubah (referensi) |
| `models/steak1.glb` | Model 3D steak (dipakai 3 cuts) — ganti dengan hasil photogrammetry per dish nanti |
| `https_server.py` + `dev-*.pem` | Server HTTPS lokal untuk tes AR/kamera di HP |

## Cara demo di HP

```
python3 https_server.py
```
Buka `https://<IP-laptop>:8443` di HP (satu WiFi, terima peringatan sertifikat).
HTTPS wajib — kamera (getUserMedia) dan WebXR hanya jalan di secure origin.

QR per meja: arahkan ke `https://.../index.html?table=12` → nomor meja terisi otomatis.

## AR (port dari prototype Le Siia)

- **"Place on your table"** → AR native yang menempel ke permukaan, skala asli (platter 46 cm):
  - Android: WebXR / Scene Viewer (pakai `.glb`)
  - iPhone: AR Quick Look (pakai `.usdz` via `ios-src`) — tanpa UI web di dalamnya (batasan iOS)
- **"Live camera · order in view"** → stage kamera interaktif: model 3D di atas kamera live + pilihan ukuran + Add to ticket (tidak menempel ke permukaan — ini overlay, bukan ARKit).
- Dish tanpa model tetap dapat mode simulasi + cutout foto di atas kamera.
- Model per dish diisi di `DISHES[].glb` + `DISHES[].usdz`. Konversi GLB→USDZ + rescale: lihat skrip Blender headless (model harus berukuran meter NYATA — AR native memakai skala file apa adanya).

## Order → Admin

"Send to your waiter" menyimpan order ke **Supabase** (tabel `orders` + `order_tracking`).
Order muncul di `admin.html` dengan nomor `SLK-XXXXXX`, harga IDR penuh, pajak 11%
(item NET dikecualikan).

Detail item terbawa di kolom JSON `orders.items`.

### Setup backend (sekali saja)

1. Buat project di [supabase.com](https://supabase.com) (free tier).
2. **SQL Editor** → tempel seluruh `supabase-schema.sql` → **Run**.
3. **Settings → API** → salin **Project URL** + **anon public** key.
4. Isi kedua nilai itu di `CONFIG.sb` pada `index.html` **dan** `admin.html`
   (ganti `__SUPABASE_URL__` & `__SUPABASE_ANON_KEY__`).

`anon` key memang dirancang tampil di kode publik. **`service_role` key
tidak boleh masuk repo** — kunci itu menembus semua aturan keamanan.

Backend ini dipakai bersama prototype Boy'N'Cow; kolom `venue`
(`saltlick` / `boyncow`) yang memisahkan order tiap kasir.

Customer tidak pernah menyentuh tabel langsung — hanya lewat fungsi
`create_order`, `order_status`, dan `confirm_payment`.

> Catatan produksi: halaman kasir belum dikunci login (sama seperti sebelumnya).
> Siapa pun yang tahu URL `admin.html` bisa melihat & mengubah status order.
> Cara mengunci ada di komentar `supabase-schema.sql`.
