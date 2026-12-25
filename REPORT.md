# Integrasi main · Diorama Pulau Tes 0.18.0

## Merge dan konflik

Setelah fetch, `origin/lane/e-iki-overhaul` cocok dengan `8092c9df3044dc35a371f92b46ffaa7a2871767d` dan `origin/main` dengan `34a329bd030b4ed2dfc97fbaafe5a997a2159fe4`. Branch `lane/e-integrasi-main` dibuat dari yang pertama. Merge [f0d2ee4](https://github.com/lzif/diorama-pulau/commit/f0d2ee42bab4e7e6dc2a2166e5402f24c7cc0ac6) memiliki kedua induk tersebut dalam urutan itu. Basis bersama `1139a79`.

**Nol konflik teks.** Git menggabungkan lima berkas bersama secara otomatis. Tidak ada pemilihan satu sisi secara menyeluruh.

| Berkas bersama | Hasil yang dipertahankan |
| --- | --- |
| PROGRESS.md dan godot-diorama/README.md | Catatan kedua jalur tetap ada. |
| scripts/camera_rig.gd | Jarak aman, sudut dan bidang pandang Bangun dari main serta offset panel bawah dan samping dari E. |
| scripts/main.gd | Input, konfirmasi, biaya, pembatalan dan kelanjutan pagar dari main serta pembingkaian Kuasa dari E. |
| scripts/main_feedback.gd | Penempatan pagar dari main dan petunjuk tanpa sebutan tudung hijau untuk avatar slot dari E. |

Tidak ada perubahan manual pada gameplay, aset, rig atau adegan. Penyesuaian integrasi meliputi pemicu kedua workflow, versi preset Android Tes dan pemeriksaan versi CI, tes lintas mode, laporan dan bukti visual. Preset Android biasa tetap terpisah. Tidak ada autoload baru. Skema dunia tetap 10. Pagar menyimpan fence_dx dan fence_dz bila perlu, dengan dukungan pagar horizontal lama dan fence_vertical. Album karakter tetap terpisah dari save dunia.

## Hasil lokal

- Godot 4.8 stable, data uji terisolasi. Impor, menu Tes, adegan mandiri, 36 skrip tests/test_*.gd dan naia/test_chain.gd lulus. Termasuk 177 pemeriksaan simulasi, 28 diagonal, 13 rangkaian dan 13 navigasi. Uji A* mencakup 1.800 rute tanpa menyentuh rel atau tiang, jalan memutar, celah dan tujuan tertutup.
- Tes baru [test_menu_pulau.gd](godot-diorama/tests/test_menu_pulau.gd) lulus 8 pemeriksaan. Buka Sangga, kembali, bangun dua ruas lewat sentuhan di Pulau dengan karakter slot 001, tutup Bangun, kembali ke adegan lalu buka Pulau biasa. Kamera berpindah tanpa sisa sentuhan. Kedua ruas termuat dari disk dengan arah dan penghalang navigasi yang tepat.
- Vulkan Mobile dengan llvmpipe di Xvfb lulus di 390×844 dan 844×390. Empat pose, fase, pergantian pose, busana, tempo, jeda, orbit, cubit, pemulihan sudut dan keluar diuji. Uji potret juga membuka Studio, Plaza, Pulau dan slot 001.
- Pada uji visual tambahan, simulasi yang dibekukan menyisakan peringatan lama setelah uji pembatalan. Saya mengulang dengan simulasi aktif. Mengambil koordinat segera setelah memindahkan pemain menghasilkan 3,75 m dan tujuh kegagalan pada perbandingan terhadap posisi tetap. Setelah menunggu 25 frame agar kamera stabil sebelum memproyeksikan titik, hasilnya 3,76 m dan seluruh 24 pemeriksaan lulus tanpa mengubah kamera atau toleransi. Tangkapan akhir memakai simulasi aktif dan waktu kerja dipercepat melalui skrip uji.

## Penilaian visual

Saya membuka hasil render langsung pada lebar HP.

- [Ghost diagonal](cek/integrasi-main/ghost.png) memperlihatkan kedua cincin ujung, panjang 3,76 m dan sudut 29°. Panel biaya serta tombol Pasang tidak menutupi rel. Label status kiri atas kecil dan agak kabur.
- [Rangkaian](cek/integrasi-main/run.png) membedakan pagar kayu, ruas terkunci kuning dan ujung hijau. Ruas pendek di kanan tampak rapat dari sudut ini. [Dua ruas terpasang](cek/integrasi-main/placed.png) menyisakan 4 kayu. [HUD setelah Selesai](cek/integrasi-main/hud.png) kembali menampilkan analog dan aksi. Lingkaran efek sempat melintasi pagar.
- [Peluk](cek/integrasi-main/peluk.png), [Rangkul](cek/integrasi-main/rangkul.png), [Tatap](cek/integrasi-main/tatap.png) dan [Sangga](cek/integrasi-main/sangga.png) menampilkan dua wajah serta kaki dalam bingkai Penuh. Pada Rangkul tangan bertemu dekat gelang. Di Sangga tangan belakang tersembunyi dan siluet kaki berdekatan. [Kontrol lanskap](cek/integrasi-main/kontrol-lanskap.png) berada di kanan, terpisah dari tubuh. Dalam potret tombol berada di atas dan bawah. Tidak terlihat panel menutup wajah pada sampel ini.

Pengujian memakai input sintetis. Instalasi, launcher, sentuhan fisik, performa dan perilaku di berbagai GPU Android belum diuji di HP.
