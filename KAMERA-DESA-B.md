# Kamera di alun-alun Desa B · 23 Desember 2026

**Lulus di Web.** Pada `9f76f31`, tudung lalu wajah memenuhi layar.
Pada `35c9bee`, jalan tetap terlihat saat pemain berdiri di sisi sumur
dan memutar kamera bolak-balik. Perubahan kode permainan hanya di
[`camera_rig.gd`](godot-diorama/scripts/camera_rig.gd).

## Bukti sebelum dan sesudah

| Keadaan | Sebelum | Sesudah |
|---|---|---|
| Sesudah memberi Putri pangan | [82](shots-kamera/sebelum-82.png) | [82](shots-kamera/sesudah-82.png) |
| Sesudah stik pertama | [Alun-alun](shots-kamera/sebelum-step.png) | [Alun-alun](shots-kamera/sesudah-step.png) |
| Seret dari (339,206) | [83](shots-kamera/sebelum-83.png) | [83](shots-kamera/sesudah-83.png) |
| Tetap diam | [84](shots-kamera/sebelum-84.png) | [84](shots-kamera/sesudah-84.png) |
| Seret balik dari (527,226) | [85](shots-kamera/sebelum-85.png) | [85](shots-kamera/sesudah-85.png) |
| Jalan lagi | [86](shots-kamera/sebelum-86.png) | [86](shots-kamera/sesudah-86.png) |

Ulangi [urutan playtest](PLAYTEST-WEB-2026-12-23.md#blocker-visual-terbuka)
di Chromium 156, WebGL2 Mesa llvmpipe, ekspor Web release Godot 4.8
tanpa thread, kanvas 800×450, DPR 1, sensitivitas Biasa.

1. Pakai salinan autosave Web hari 2 pukul 08.02 setelah memberi Putri
   pangan. Titik awal pemain (14.81618, 3.01017, 10.52678). Save tidak
   menyimpan sudut kamera. Rekonstruksi yaw 2.11564 dan pitch 0.6784
   radian dari arah gerak antar-save dan bingkai 82. Di salinan uji,
   lewati pengejaran waktu offline, pasang sudut awal dan rekam posisi
   serta tabrakan. Jam tangkapan, orientasi awal badan, sasaran HUD
   dan jarak tempuh dapat berbeda sesuai waktu pemrosesan input.
2. Seret stik (87,362) → (42,388), tahan 0,88 detik dan lepas.
   Seret (339,206) → (521,222). Tunggu, lalu seret balik
   (527,226) → (351,208). Akhiri dengan stik (87,362) → (112,313),
   tahan 0,88 detik dan lepas.
3. Untuk isolasi tanpa berjalan, mulai di titik macet di bawah.
   Seret (560,226) → (384,208), lalu kembali persis di jalur itu.
   Kedua awal seretan berada di luar zona stik.

## Diagnosis

Seretan pertama yang disebut putaran dalam laporan lama berawal di
zona stik mengambang (x < 368 dan y > 171). Pemain maju ke tepi sumur
dan yaw tetap 2.11564. Seretan balik mengubah yaw menjadi 3.57996.
Pada gambar 83–85 sebelum perbaikan, badan berhenti di
(20.77888, 2.97478, 12.78094). Kamera membidik 1,35 unit di atas
badan, `h_offset` nol dan `zoom_t` 1.

Kedua arah mengenai kotak tabrakan sumur yang berpusat di
(21.4, 4.11719, 11.2), pada sisi z = 12.4. Permukaan tanah di bawah
kamera sekitar y = 3.02. Kode lama mengurangi jarak kena sebesar 0,55
lalu memaksakan minimum 1,15. Akibatnya kamera melewati sisi sumur
pada kedua arah. Rotasi berfungsi, tetapi batas yang sama berlaku
lagi setiap bingkai sampai pemain menjauh.

Waktu antar-event memengaruhi jarak jalan. Pada satu ulangan, badan
berhenti di x = 22.13466, z = 13.23432. Untuk pasangan gambar di atas,
sesuaikan jeda dua langkah terakhir seretan stik dari 0,58 ke 0,38
detik per langkah dengan titik ujung dan waktu tahan 0,88 detik tetap.
Posisi badan serta kedua arah bidik di gambar 83–85 kemudian sama
persis pada kedua build. [Orbit diam di B](shots-kamera/b-k.png) dan
[putaran kedua](shots-kamera/b-ko.png) juga menguji kedua arah itu
setelah muat ulang.

| Bingkai | Yaw / pitch efektif (rad) | Jarak kena arah awal | Jarak ke bidikan | Posisi kamera (x, y, z) |
|---|---|---|---|---|
| 83–84 sebelum | 2.11564 / 0.6784 | 0.944 | 1.15 | 21.545, 5.046, 12.317 |
| 85 sebelum | 3.57996 / 0.5776 | 0.502 | 1.15 | 20.370, 4.953, 11.909 |
| 83–84 sesudah | 2.11564 / 1.2784 | 0.944 | 9.50 | 23.121, 13.422, 11.362 |
| 85 sesudah | 3.57996 / 1.5400 | 0.502 | 9.50 | 20.655, 13.820, 12.516 |

Kamera menyapu jalur dengan bola berjari-jari 0,22 unit. Jika ruang
kurang dari 5 unit, kamera menguji sudut lebih tinggi per 0,2 radian
hingga 1,54. Sudut masukan tetap tersimpan sehingga kamera kembali
ke sudut pemain saat bebas. Di sisi dinding yang rapat, kamera
bisa melihat hampir tegak dari atas. Saat cubit dan mode Dewa, titik
bidik bisa berada di bawah bukit. Awal sapuan dijaga di atas tanah
agar tanah tidak menarik kamera ke bawah saat zoom.

## Matriks Web

Mulai di depan rumah A (x = −12.95, z = −4.065) dan di sumur B
(x = 20.77888, z = 12.78094). Atur jam salinan uji ke 08.30 atau
20.30. Di setiap lokasi uji orbit Karakter tanpa berjalan, kembali
ke sudut semula, cubit keluar, masuk Dewa lewat Jeda → Semua fitur,
putar dan cubit masuk. Mode Dewa mencakup seluruh pulau dari kedua
lokasi. Gunakan dua titik sentuh CDP pada y = 137, jangkar x = 381
dan jari kedua antara x = 426 dan 590. Periksa perubahan `zoom_t`
sebelum menerima gambar. Ulangi cubitan yang tidak sampai ke kanvas
di sesi Chromium baru dengan emulasi sentuh aktif.

| Lokasi | Karakter | Orbit | Balik | Cubit keluar | Dewa | Orbit | Cubit masuk |
|---|---|---|---|---|---|---|---|
| A pagi | [Dekat](shots-kamera/a-k.png) | [Putar](shots-kamera/a-ko.png) | [Kembali](shots-kamera/a-kr.png) | [Jauh](shots-kamera/a-kp.png) | [Pulau](shots-kamera/a-d.png) | [Putar](shots-kamera/a-do.png) | [Dekat](shots-kamera/a-dp.png) |
| B pagi | [Dekat](shots-kamera/b-k.png) | [Putar](shots-kamera/b-ko.png) | [Kembali](shots-kamera/b-kr.png) | [Jauh](shots-kamera/b-kp.png) | [Pulau](shots-kamera/b-d.png) | [Putar](shots-kamera/b-do.png) | [Dekat](shots-kamera/b-dp.png) |
| A malam | [Dekat](shots-kamera/a-malam-k.png) | [Putar](shots-kamera/a-malam-ko.png) | [Kembali](shots-kamera/a-malam-kr.png) | [Jauh](shots-kamera/a-malam-kp.png) | [Pulau](shots-kamera/a-malam-d.png) | [Putar](shots-kamera/a-malam-do.png) | [Dekat](shots-kamera/a-malam-dp.png) |
| B malam | [Dekat](shots-kamera/b-malam-k.png) | [Putar](shots-kamera/b-malam-ko.png) | [Kembali](shots-kamera/b-malam-kr.png) | [Jauh](shots-kamera/b-malam-kp.png) | [Pulau](shots-kamera/b-malam-d.png) | [Putar](shots-kamera/b-malam-do.png) | [Dekat](shots-kamera/b-malam-dp.png) |

Keempat rangkaian memperlihatkan jalan di depan pemain, termasuk
sesudah putar balik tanpa berjalan. Cubit dari Karakter mengubah
`zoom_t` dari 1 ke sekitar 0,564. Dari Dewa nilainya naik dari 0 ke
sekitar 0,563. Seluruh 40 PNG dibuka dan diperiksa satu per satu.

## Pemeriksaan Godot 4.8

Jalankan dari `godot-diorama/` dengan data terpisah untuk tiap suite.

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy \
  --path . --script res://tests/test_camera_rig.gd
```

Semua 15 suite keluar 0. Hitung baris PASS dan periksa log untuk
FAIL, ERROR, SCRIPT ERROR dan peringatan. Total **473 lulus**.
Enam dari 13 pemeriksaan pertama regresi kamera gagal pada kode lama.
Tambahan satu tes cubit dan 16 sudut Dewa menangkap masalah sapuan
dari bawah tanah pada iterasi awal perbaikan.

| Suite | Lulus | Suite | Lulus | Suite | Lulus |
|---|---:|---|---:|---|---:|
| test_camera_rig | 30 | test_input | 58 | test_modes_0100 | 23 |
| test_grid_work | 47 | test_world_pick | 29 | test_paket_b | 32 |
| test_audit_0130 | 58 | test_settings_0102 | 10 | test_ui_090 | 85 |
| test_pohon_crash | 8 | test_market_stalls | 25 | test_architecture | 23 |
| test_action_sheet | 11 | test_market_ui | 23 | test_ux_0111 | 11 |

Probe headless terpisah menempatkan pemain 0,381 unit di luar tengah
tiap sisi 26 kotak bangunan. Uji 36 yaw dengan langkah 10° dan tiga
nilai `pitch_extra` (−0,42, 0 dan 0,42). Dari 11.232 kombinasi, jarak
terpendek ke bidikan 5,010 unit. Semua sinar bidikan ke kamera bebas
pada layer dunia dan posisi kamera setidaknya 1,15 unit di atas tanah.

**Batas uji.** Sapuan mengandalkan collider dunia. Probe geometris
tidak menguji setiap piksel dekorasi atau seluruh lintasan gerak.
Impor dan ekspor Web juga berhasil di proyek tanpa probe. Log ekspor
menyebut ADB tidak terhubung saat keluar. Tidak ada pengujian Android,
pengukuran FPS HP, APK atau rilis.
