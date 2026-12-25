# Diorama Tes 0.15.0 · Adegan Naia dan Kirana

[GitHub Release v0.15.0](https://github.com/lzif/diorama-pulau/releases/tag/v0.15.0) · [Unduh APK Android arm64](https://github.com/lzif/diorama-pulau/releases/download/v0.15.0/diorama-pulau-tes-v0.15.0.apk) · [Galeri cek](cek/duet/)

**18+** Kedua karakter adalah perempuan dewasa bergaya anime. Adegan dan sebagian gambar memuat ketelanjangan. **Android fisik belum terverifikasi.**

SHA-256 APK, cocok antara berkas lokal dan digest lampiran GitHub

`f08c7cac5f760f8c6a44a5fcd1a86d1d79a20e6bd349a13e83066a131a22a585`

## Cara mencoba

Buka **Adegan intim 18+** di Diorama Tes. Naia dan Kirana mulai dengan busana lengkap. Ketuk tombol **Peluk ›** di tengah atas untuk beralih ke **Rangkul ›**. Ketuk lagi untuk kembali, termasuk saat langkah belum selesai. Pergantian pose melanjutkan gerak jika sedang jeda.

- **Peluk** mempertahankan pelukan dari belakang. Naia menaruh tangan pada tangan Kirana di pinggang dan mengangkat tangan lainnya ke dekat tulang selangka.
- **Rangkul** menempatkan mereka berdampingan. Satu lengan Kirana merangkul bahu Naia, lengan Naia melingkari pinggang Kirana dan tangan luar bertemu di depan.
- Kedua pose memakai **Rayu**, **Gesek**, **Reda**, tempo 0,5–2×, jeda, busana per karakter, orbit, cubit dan empat sudut. Pergantian pose mempertahankan fase, tempo, busana, pilihan sudut serta koreksi orbit dan zum.

## Galeri dan penilaian

| Pose | Rayu | Gesek | Reda | Gerak | Sudut |
| --- | --- | --- | --- | --- | --- |
| Peluk | [PNG](cek/duet/rayu.png) | [PNG](cek/duet/gesek.png) | [PNG](cek/duet/reda.png) | [6 frame](cek/duet/gerak-peluk.png) | [Dekat](cek/duet/dekat.png) · [Wajah](cek/duet/wajah.png) · [Sisi](cek/duet/sisi-20.png) |
| Rangkul | [PNG](cek/duet/rangkul-rayu.png) | [PNG](cek/duet/rangkul-gesek.png) | [PNG](cek/duet/rangkul-reda.png) | [6 frame](cek/duet/gerak-rangkul.png) | [Dekat](cek/duet/rangkul-dekat.png) · [Wajah](cek/duet/rangkul-wajah.png) · [Sisi](cek/duet/rangkul-sisi.png) |

Saya memeriksa keenam kombinasi, sudut dekat dan [peralihan Peluk ke Rangkul](cek/duet/alih.png). Peralihan berlangsung 1,65 detik. Kaki melangkah bergantian, siku mengikuti lintasan melengkung dan kamera mengikuti posisi pasangan. Pada sampel ini gerak berlanjut tanpa lompatan besar atau busana berganti sendiri.

- **Wajah dan rambut.** Poni belah Kirana, putaran leher dan sudut Sisi yang baru membuat kedua wajah terbaca di enam gambar fase. Mata kadang tertutup karena ekspresi. Ujung rambut Naia masih bersinggungan dengan tangan dekat bahu. Orbit bebas dari belakang bisa menutup salah satu wajah.
- **Kontak.** IK dua ruas memakai sasaran telapak dan orientasi permukaan. Kedua rig berakhir di pergelangan. Shader membengkokkan jari beserta kuku sesuai fase, tanpa kontrol ruas per jari. Tangan di bahu dan pertemuan telapak lebih meyakinkan dari depan. Sebagian ujung jari tampak kaku atau sedikit terangkat, terutama di atas sarung tangan dan gelang. Kontak memakai perkiraan bentuk permukaan. Celah atau penetrasi kecil masih mungkin terjadi.
- **Anatomi dan kain.** Setelah pemeriksaan awal, saya mengubah arah tekuk lutut Kirana, lebar dan ayunan rok Naia, jarak tangan serta lintasan siku. Lutut yang semula memotong rok tidak tampak menembusnya di sampel Sisi terakhir. Lipatan siku masih tajam saat lengan ditekuk rapat. Pertemuan lengan dalam, bahu dan kain di tengah langkah masih bisa beririsan. Urutan tampilan permukaan opak tetap memakai uji kedalaman. Tidak ada simulasi tumbukan kain atau rambut.

## Bukti pengujian

- Dari `lane/e-iki-overhaul` di `7d3ac257ba58cfc17579d4b9cc8dcfc3a77bd21b`, branch `lane/e-adegan-ronde2` lulus [CI Godot Mobile](https://github.com/lzif/diorama-pulau/actions/runs/51814571750) tepat pada `024cee2b2682e9228026bbd890ef86092cca84af` sebelum merge. Langkah unggah artefak CI dilewati.
- Merge langsung tanpa konflik ke `lane/e-iki-overhaul` menghasilkan `84b4d61f1e409b510338da96974f426320d993c7`, juga target tag `v0.15.0`. Isi pohon Git identik dengan head yang diuji dan dipakai membangun APK. [CI merge](https://github.com/lzif/diorama-pulau/actions/runs/51814767663) lulus dalam 1 menit 45 detik. Laporan disusulkan sebagai commit dokumentasi.
- Godot 4.8 stable di Linux meluluskan 33 skrip `tests/test_*.gd` dan `naia/test_chain.gd` secara headless dengan data terpisah. Tidak ada pesan ERROR di 34 log. Vulkan Mobile di Xvfb dengan llvmpipe meluluskan `naia/figure_review.gd` untuk kedua model dan `naia/duet/review.gd` pada 390×844. Uji 844×390 juga lulus sebelum penyesuaian terakhir lutut Kirana.
- Uji duet mencakup sentuhan, fase, tempo, jeda, dua arah transisi, pembalikan saat melangkah, visibilitas busana campuran, batas tombol, kamera, pijakan dan ekspresi. Dalam uji galeri 390×844, perpindahan sendi terbesar per 1/60 detik adalah 2,12 cm dibulatkan ke atas. Galat telapak ke target IK di pose menetap kurang dari 0,001 mm. Angka ini hanya mengukur kecocokan dengan target matematis. Jarak sebenarnya ke kulit atau kain tidak diukur.
- Untuk mengulang galeri dari `godot-diorama` dengan layar Vulkan, jalankan `godot --audio-driver Dummy --rendering-method mobile --rendering-driver vulkan --resolution 390x844 -s res://naia/duet/review.gd -- /tmp/cek-duet gallery`.

## APK dan batas verifikasi

Ekspor release **Android Tes** berukuran 49.748.284 byte, paket `id.luki.dioramapulau.poles`, versionName `0.15.0`, versionCode `38`, hanya `arm64-v8a`, tanpa flag debuggable. Versi menu memakai override fitur `poles`. Versi preset Android utama tetap. Tanda tangan v2 dan v3 lulus `apksigner verify`. Sertifikat sama dengan APK Tes 0.14.0.

`aapt2` menunjuk ke `res/mipmap-anydpi-v26/icon.xml` dengan background, foreground dan monochrome. Semua 25 berkas mipmap identik dengan rilis sebelumnya. Ada peringatan referensi tambahan `themed_icon.xml` yang tidak tersedia. Aset hasil ekstraksi APK membuka `naia/tes.tscn` versi 0.15.0 dan menjalankan dua pose × tiga fase di Godot Linux. Instalasi, ikon di launcher, kontrol sentuh, tombol sistem dan kinerja Android fisik belum diuji.

Pemakaian poin weekly tidak terbaca di lingkungan ini. Tidak ada subagent atau penghapusan cache untuk build.

LANE_DONE
