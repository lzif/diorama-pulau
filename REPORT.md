# Diorama Pulau 0.14.0 · Poles badan dan APK

[Unduh APK arm64](https://github.com/lzif/diorama-pulau/releases/download/v0.14.0/diorama-pulau-tes-v0.14.0.apk) · [GitHub Release v0.14.0](https://github.com/lzif/diorama-pulau/releases/tag/v0.14.0)

**Box-verified di Linux. Android fisik belum terverifikasi.** Diorama Tes menggunakan paket terpisah `id.luki.dioramapulau.poles`, versi `0.14.0`, kode 37, hanya `arm64-v8a`. Simpan karakter di slot 001 sebelum memilih mode Pulau dengan karakter sendiri.

## Perbandingan visual

Panel berlabel di [shots-poles](shots-poles/) menampilkan `ee09821` di kiri dan hasil poles di kanan. Panel badan memakai pose istirahat dan kamera ortografis 22° yang sama. Gambar Studio memperlihatkan perubahan pose sekaligus sudut kamera. Beberapa panel memuat ketelanjangan karakter dewasa bergaya anime.

| Aspek | Hasil dan selisih tersisa |
| --- | --- |
| Kurva | Pada [Naia](shots-poles/naia-dalam.png) dan [Kirana](shots-poles/kirana-dalam.png), peralihan pinggang ke pinggul dan paha lebih penuh. Lengan bawah lebih berisi. Kontur bahu masih tampak terpisah dari badan dan lekuk lutut agak tajam. |
| Kulit | Kilap putih pada bahu, lengan dan kaki berkurang. Gradasi hangat membuat volume lebih terbaca. Wajah Naia masih lebih pucat daripada leher dan lengan. |
| Tangan | [Jari Naia](shots-poles/naia-tangan.png) dan [Kirana](shots-poles/kirana-tangan.png) lebih tebal dan mudah dibedakan. Pangkal jari masih kaku, ruas kurang terbentuk dan kuku tampak runcing dari dekat. |
| Pose | [Studio](shots-poles/creator.png) dan [Busana](shots-poles/busana.png) kini memperlihatkan tumpuan asimetris, siku sedikit menekuk dan seluruh sepatu. Pose Kirana masih cukup simetris. Tangkapan diam belum membuktikan kelancaran gerak. |

Koreksi akhir hanya menyentuh bentuk pergelangan Naia. Kulit sebelumnya menutupi sebagian [gelang dari depan](shots-poles/naia-Cuff0.png) dan [tali jam dari belakang](shots-poles/naia-Watch180.png). Dua panel detail ini membandingkan hasil poles awal di kiri dengan koreksi akhir di kanan. Keduanya terlihat utuh pada sudut uji. Kamera Pulau juga menyesuaikan posisi pemain saat membuka Bangun, Kuasa dan pasar.

## Riwayat dan bukti CI

- Basis induk `ee09821866e7f5468ca663db434ec4c23be8d7b6`. Commit awal `ceafc66`, `6ce5de8` dan `ea9568fc7d98ee48ff7e4114c75c2ded53ab41d3` sudah masuk. [CI ea9568f](https://github.com/lzif/diorama-pulau/actions/runs/51809041581) hanya menjalankan regresi.
- HEAD `lane/e-poles-badan-apk` dan tag `v0.14.0` sama-sama menunjuk ke `4b2d63fbca3e93beb08ba29ac4d923ca59168ecf`. [Godot Mobile pada SHA rilis](https://github.com/lzif/diorama-pulau/actions/runs/51810253597) lulus dengan 47 tes grid, nol kegagalan slider dan busana kedua karakter, serta [artefak APK](https://github.com/lzif/diorama-pulau/actions/runs/51810253597/artifacts/17858148179).
- Merge ke `lane/e-iki-overhaul` menghasilkan `d3c2049d13f2b81851121f7953017815344e82c6`. Isi tree sama dengan SHA rilis. [CI merge](https://github.com/lzif/diorama-pulau/actions/runs/51810379634) lulus. Remote induk memuat `ea9568f`. Tidak ada merge ke `main`.

## Verifikasi paket

1. CI mengekspor preset Android Tes dengan `--export-release`. SHA-256 APK tanpa tanda tangan cocok dengan log CI, `7d3b1f6d3a3a52aa928a9d06863c6359fdb7c39318391c78c9726a4673de0f4a`.
2. APK ditandatangani di box dengan kunci tes lokal. Seluruh 470 entri asal identik. Verifikasi tanda tangan v2 dan v3 serta pemeriksaan zipalign 16 KiB lulus. Unduhan ulang dari tautan publik berukuran 49.713.064 byte dan cocok dengan SHA-256 rilis `03f20e1ffe0005eb469b1ee6cbe716e3e518f40057395297dd969518b4ba2f75`.
3. Manifest memakai `res/mipmap-anydpi-v26/icon.xml`. Ikon adaptif memuat latar, latar depan dan monokrom dengan 15 WebP untuk lima kepadatan. `aapt2` memperingatkan referensi `themed_icon.xml` yang tidak ada. Log ekspor menunjukkan Godot menyalin isinya ke `icon.xml` yang dipakai aplikasi.
4. Godot 4.8 Vulkan Mobile di Linux membuka tiga mode dan kembali ke menu tanpa kegagalan. Uji terpisah atas aset hasil ekstraksi APK memuat `res://naia/tes.tscn` dan enam kombinasi karakter serta busana. Instalasi, ikon launcher, tombol Kembali, input sentuh dan performa di HP belum diuji.

LANE_DONE
