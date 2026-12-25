# Diorama Pulau · Integrasi Naia dan Kirana

**Diuji di Linux dengan Godot 4.8 stable. Belum terverifikasi di HP Android fisik.** Adegan ini memakai dua karakter dewasa bergaya anime. Galeri memuat ketelanjangan.

## Integrasi

- Branch `lane/e-integrasi-sistem` berangkat dari `lane/e-iki-overhaul` di `1f10d65bb6bd4ff7f3a7e79ffdfab3d4f22560e5`.
- Saat mulai, `origin/main` menunjuk ke `1139a79e4e3d84c5f083a9562745aab9636bc17a`. Merge `5d4a1c24a54dc573fffa581b9f4da803a3c607b0` mempertahankan kedua catatan di `PROGRESS.md`, satu-satunya konflik. Kamera, HUD, pratinjau bangunan, putaran dan navigasi pagar tergabung otomatis. Perubahan adegan berada di menu Tes dan direktori `naia/duet`.
- [CI integrasi](https://github.com/lzif/diorama-pulau/actions/runs/51812242858) lulus di `91b0943ffcd7fed67d2d201a536daa6237b9168b` sebelum merge.
- Merge ke `lane/e-iki-overhaul` menghasilkan `eba57980217567758317f56e4de99da3878022d7`. [CI merge](https://github.com/lzif/diorama-pulau/actions/runs/51812427579) lulus. Tidak ada push ke `main`. Laporan menyusul dalam commit dokumentasi agar bisa mencantumkan SHA merge.

## Cara main

1. Buka Diorama Tes atau jalankan `godot res://naia/tes.tscn` dari `godot-diorama`. Di [menu](shots-integrasi/390x844/menu.png), pilih **Adegan intim 18+ · Naia & Kirana**. Keduanya mulai dengan busana lengkap.
2. Ketuk [Rayu](shots-integrasi/390x844/rayu.png), [Gesek](shots-integrasi/390x844/gesek.png) atau [Reda](shots-integrasi/390x844/reda.png). Setiap fase berulang sampai diganti. **−** dan **+** mengatur tempo 0,5× sampai 2×. Ketuk angka tempo untuk kembali ke 1×. **Jeda** menghentikan gerak. **Lanjut** atau pilihan fase menjalankannya lagi.
3. Seret mendatar untuk mengorbit, seret vertikal untuk mengubah elevasi, dan cubit untuk mengatur jarak. Di komputer gunakan seret dan roda tetikus. Tombol **Sudut** berpindah dari Penuh ke [Dekat](shots-integrasi/390x844/dekat.png), [Wajah](shots-integrasi/390x844/wajah.png), [Sisi](shots-integrasi/390x844/sisi-20.png) dan kembali ke Penuh. Kamera tetap aktif saat [jeda](shots-integrasi/390x844/jeda.png).
4. Ketuk nama masing-masing untuk menggilir Lengkap, Pakaian dalam dan Telanjang [secara terpisah](shots-integrasi/390x844/campur.png). Pilihan berlaku selama adegan dan tidak menimpa album. Ketuk **Keluar** atau Kembali untuk memilih mode lain.

## Gerak dan hasil visual

Kirana memeluk Naia dari belakang. Kedua karakter mengikuti ritme yang sama untuk ayunan, tekanan pinggul, tekukan lutut dan respons tubuh dengan jeda kecil antara pasangan. Napas dan kedipan punya waktu masing-masing. Fase dan tempo mengubah amplitudo, kelopak dan bentuk mulut. Posisi kaki dan tangan dihitung dari panjang tulang pada kedua rig. Jarak pinggul memperhitungkan busana.

Saya membuka dan memeriksa [galeri 390×844](shots-integrasi/390x844/), termasuk Studio, Plaza, kedua mode Pulau dan tiga sampel gerak dari samping. Teks yang semula buram, lengan terangkat yang membuat bahu tampak lepas, pijakan Kirana yang bergeser serta wajah yang tertutup rambut sudah dikoreksi. Periksa juga [360×740](shots-integrasi/360x740.png), [430×932](shots-integrasi/430x932.png) dan [844×390](shots-integrasi/844x390.png).

Versi ini memiliki satu pose dasar dengan tiga variasi gerak. Kontak memakai target tulang dan jarak perkiraan. Jari belum menggenggam secara mandiri, telapak kadang sedikit melayang, dan sebagian rambut, lengan atau kain masih dapat beririsan saat dilihat dekat. Dari belakang, rambut Naia dapat menutup wajah Kirana. Garis bahu dan lipatan pinggul kadang terlihat tajam. Cuplikan diam tidak mengukur kelancaran di perangkat.

## Pengujian

- Godot headless dengan data terpisah untuk 33 suite `tests/test_*.gd` dan `naia/test_chain.gd`. Pada putaran awal, satu pemeriksaan sapaan warga di `test_ui_090.gd` gagal. Empat pengulangan terpisah lulus 85/85 tanpa perubahan kode sapaan. Putaran penuh terakhir meluluskan semua 34 skrip tanpa pesan ERROR.
- Vulkan Mobile melalui llvmpipe dan Xvfb meluluskan `naia/figure_review.gd` untuk Naia dan Kirana. Tiga kondisi busana dan slider badan diuji untuk keduanya.
- `naia/duet/review.gd` lulus di empat ukuran galeri. Tes menyuntikkan input sentuh, memeriksa batas tombol, fase, perubahan ekspresi, tumpuan empat kaki dalam toleransi 1 cm pada 48 sampel, kamera, tempo, jeda, pergantian busana, keluar dan masuk ulang. Untuk mereproduksi galeri lengkap, gunakan direktori data tes tersendiri dan jalankan `godot --rendering-method mobile --rendering-driver vulkan --resolution 390x844 -s res://naia/duet/review.gd -- /tmp/galeri-duet all` dari proyek.
- Workflow Godot Mobile memeriksa impor, menu, grid, kedua karakter, adegan 390×844 dan ekspor Android Tes arm64. Instalasi, sentuhan nyata, inset layar, tombol sistem dan kinerja Android belum diuji.

LANE_DONE
