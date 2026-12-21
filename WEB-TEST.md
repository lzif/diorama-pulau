# Tes Web di Box

Web build buat tes logika, UI, dan alur main di browser box. Bukan vonis
performa, sentuh, atau save Android. APK tetap vonis akhir buat itu.

## Sekali setup per box

1. Godot 4.8 stable.
2. Template web no-threads: ambil `templates/web_nothreads_release.zip` dari
   `Godot_v4.8-stable_export_templates.tpz` (release resmi godotengine/godot),
   taruh di `~/.local/share/godot/export_templates/4.8.stable/`.
   No-threads = tidak perlu header COOP/COEP, server statis biasa cukup.

## Build dan serve

```sh
mkdir -p build/web
cd godot-diorama
godot --headless --export-release "Web" ../build/web/index.html
cd ../build/web
python3 -m http.server 8901
# buka http://127.0.0.1:8901/index.html
```

Preset `Web` di `export_presets.cfg` terpisah dari preset Android.
Jangan ubah preset Android, signing, atau renderer Vulkan Mobile.

## Yang sama, yang beda

Sama: simulasi, ekonomi, rumor, janji, pasar, UI, mode, kata kerja,
save schema. Ini inti yang dites di web.

Beda dan bukan tes inti:

- Renderer web WebGL2 Compatibility, APK Vulkan Mobile. FPS web tidak
  membuktikan FPS HP.
- Save web di IndexedDB browser, APK di file.
- Audio browser butuh interaksi pertama.
- Pinch/drag browser bisa rebutan gesture halaman. Mouse bukan jempol.
- Single-thread, simulasi berat bisa lebih lambat.

## Catatan tes pertama (0.12.0)

- Game jalan, overlay Interaksi Danu muncul, primer Bicara kanan bawah.
- Di box tanpa GPU, Chromium SwiftShader sangat lambat dan screenshot
  Playwright bisa timeout puluhan detik. Itu batas box, bukan game.
  Pakai viewport kecil (800x450) dan timeout screenshot panjang.
- Klik mouse/tap sintetis Playwright ke tombol Bangun di Jeda membuka lembar
  Diri, bukan katalog Bangun. Belum jelas click-through atau koordinat
  sintetis. Verifikasi manual di browser box sebelum percaya tes klik
  otomatis buat mode Bangun/Kuasa/Pengaturan.
- AudioContext warning sebelum gesture pertama, sesuai dugaan.
