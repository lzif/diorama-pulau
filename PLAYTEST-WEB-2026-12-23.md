# Playtest Web · 23 Desember 2026

Uji 0.13.0 (36) dari `b0944c6` di Chromium 156.0.8078.73, Linux,
WebGL2 Mesa llvmpipe. Ekspor Web release Godot 4.8 stable tanpa thread,
sajikan dari `127.0.0.1:8901`. Gunakan mouse lewat Chrome DevTools
Protocol di game yang berjalan. Jangan tarik kesimpulan soal FPS,
sentuhan atau penyimpanan Android dari sesi ini.

## Klik Jeda

**9/9 tujuan benar, 0/9 masuk Diri.** Perlakukan gejala lama sebagai
artefak penargetan sintetis pada pengujian versi ini. Tanpa jejak klik
0.12.0, penyebab sesi lama tidak dapat ditentukan. Pertahankan input
dan HUD karena tidak ada kegagalan yang bisa direproduksi.

1. Pakai UI Sedang. Ukur kanvas lewat `getBoundingClientRect()` dan
   ukuran buffer. Keduanya 800×450, asal (0,0), DPR 1 saat uji pintu.
2. Ukur kotak isi tombol dari piksel latar sewarna yang tersambung di
   [Jeda](shots-web-playtest/06-jeda.png) dan
   [Semua fitur](shots-web-playtest/07-semua.png). Ambil tengahnya
   dengan pembulatan ke atas untuk setengah piksel. Abaikan bingkai
   dan bayangan agar titik tetap di dalam tombol.
3. Cocokkan dengan `Button.get_global_rect()` pada scene yang sama
   lewat probe Godot headless 1280×720. Kalikan dengan 0,625 untuk
   mendapat piksel kanvas. Selisih pusat paling besar 1,25 piksel.

| Tombol | Isi di kanvas, inklusif | Rect Godot (x, y, lebar, tinggi) |
|---|---|---|
| Pengaturan di Jeda | (587,185)–(772,215) | 936.6, 294, 303, 56 |
| Semua fitur | (392,228)–(772,257) | 623.6, 362, 616, 56 |
| Bangun | (522,118)–(642,147) | 831.6, 186, 199, 56 |
| Kuasa | (652,118)–(772,147) | 1040.6, 186, 199, 56 |

Buka ulang Jeda tiap percobaan. Untuk kedua katalog klik **Semua fitur**
(582,243) lebih dulu. Untuk Pengaturan gunakan beranda Jeda. Tekan
dan lepas di titik yang sama. Periksa isi sesudah lepas, kemudian
pilih Tutup atau Lanjut. Waktu relatif dihitung dari navigasi browser.

| Detik | Pintu | Klik (x,y) | Hasil dan bukti |
|---:|---|---|---|
| 86,1 | Bangun 1 | 582,133 | [Pagar, Tanam Pohon, Rumah, Alat](shots-web-playtest/08-bangun-1.png) |
| 108,1 | Kuasa 1 | 712,133 | [Ubah Cuaca dan Ritual](shots-web-playtest/11-kuasa-1.png) |
| 122,7 | Pengaturan 1 | 680,200 | [Ukuran UI hingga FPS](shots-web-playtest/13-pengaturan-1.png) |
| 129,0 | Bangun 2 | 582,133 | [Katalog 1/3, 0 kayu](shots-web-playtest/14-bangun-2.png) |
| 135,2 | Kuasa 2 | 712,133 | [Katalog 1/2, 17 bara](shots-web-playtest/15-kuasa-2.png) |
| 140,2 | Pengaturan 2 | 680,200 | [Empat opsi dan Lanjut](shots-web-playtest/16-pengaturan-2.png) |
| 146,4 | Bangun 3 | 582,133 | [Katalog 1/3, 0 kayu](shots-web-playtest/17-bangun-3.png) |
| 152,5 | Kuasa 3 | 712,133 | [Katalog 1/2, 17 bara](shots-web-playtest/18-kuasa-3.png) |
| 157,6 | Pengaturan 3 | 680,200 | [Empat opsi dan Lanjut](shots-web-playtest/19-pengaturan-3.png) |

Kronik (452,175), Gelar (582,175) dan Faksi (712,175) menampilkan
lembar masing-masing. Kembali membawa pemain ke beranda Jeda.
Masuk lagi lewat Semua fitur untuk pindah lembar.
