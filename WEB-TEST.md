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

## Klik Jeda · 23 Desember 2026 · 0.13.0

**Hasil 18/18.** Perlakukan temuan 0.12.0 sebagai artefak penargetan
sintetis untuk versi ini. Di Chromium 156, tiga klik per pintu selalu
membuka katalog Bangun, katalog Kuasa atau panel Pengaturan yang dituju.
Ulangi setelah pintasan muncul. Bangun sendiri (582,285), lalu
Bangun kiri (485,285) dan Kuasa kanan (680,285) masing-masing lulus
tiga kali lagi. Tidak satu pun membuka Diri. Koordinat sesi lama tidak tercatat di sini
sehingga penyebab historisnya tidak bisa dipastikan.

Untuk mengulang, gunakan UI Sedang dan kanvas 800×450 di (0,0), DPR 1.
Buka Jeda setiap kali. Klik Pengaturan langsung di (680,200).
Untuk dua katalog, buka Semua fitur di (582,243) dahulu, lalu klik
Bangun di (582,133) atau Kuasa di (712,133). Tutup katalog atau tekan
Lanjut sebelum mengulang. Ukur ulang bila ukuran atau susunan berubah.
Godot menggambar tombol di dalam satu kanvas. Kotak DOM kanvas saja
tidak menunjukkan posisi tombol.

Lihat [pengukuran dan hasil tiap klik](PLAYTEST-WEB-2026-12-23.md#klik-jeda)
serta gambar [Jeda](shots-web-playtest/06-jeda.png) dan
[Semua fitur](shots-web-playtest/07-semua.png).

## Verifikasi 0.13.0 · 21 Desember 2026

Chromium 160, WebGL2 Compatibility lewat Mesa llvmpipe, viewport
800×450. Ekspor Web dijalankan dari server lokal. Klik dan seret lewat
Playwright pada kanvas game. Satu sesi berlangsung 675 detik termasuk
muat dan jeda. Jam simulasi berjalan lebih lambat di renderer perangkat
lunak. Gambar dalam artefak `shots-0130` mencakup sesi itu dan pengujian
ulang setelah perbaikan tampilan.

- Saat muat, logo pulau dan judul Diorama Pulau tampil bersama bilah
  kemajuan. Sesi baru menampilkan nama Danu dan satu tindakan Bicara.
- Sesudah Bicara, Lihat upah membuka tawaran kerja di lapak A. Upah
  1 pangan, 45 menit, lelah +9, lapar +5 dan ingatan Danu terlihat
  sebelum Bantu Kerja ditekan. Di tengah kerja, gerak membatalkan.
- Jeda pada pukul 08.57 menunjukkan 1 pangan. Masuk Semua fitur dan
  ketuk Bangun saat kayu masih nol. Katalog Bangun terbuka. Tutup lalu
  putar kamera. Pukul 09.52 bekal tetap 1 dan lapar 77. Sesudah memilih
  Makan, pukul 10.08 tas berisi 0 pangan dan lapar 24.
- Pengaturan, Abaikan, dan tawaran dari pintasan warga dapat diakses.
  Uji ulang ekspor mengonfirmasi pilihan Makan dan kartu risiko Ambil
  dengan saksi serta utang sebelum tahan.
- Dalam sesi terpisah, Tidur berulang membawa pemain ke hari kedua
  dengan lapar 97 dan tas kosong. Sesudah Bantu, Jeda pukul 06.53
  menunjukkan lapar 100 dan 1 pangan di tas. Setelah memilih Makan,
  pukul 07.05 lapar menjadi 46 dan tas kosong. Lihat gambar
  `web-lapar-awal`, `web-lapar-tawaran`, `web-lapar-upah` dan
  `web-lapar-sesudah`.

## Catatan tes pertama (0.12.0)

- Game jalan, overlay Interaksi Danu muncul, primer Bicara kanan bawah.
- Di box tanpa GPU, Chromium SwiftShader sangat lambat dan screenshot
  Playwright bisa timeout puluhan detik. Itu batas box, bukan game.
  Pakai viewport kecil (800x450) dan timeout screenshot panjang.
- AudioContext warning sebelum gesture pertama, sesuai dugaan.
