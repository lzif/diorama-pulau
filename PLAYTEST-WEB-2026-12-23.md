# Playtest Web · 23 Desember 2026

Uji 0.13.0 (36) dari `b0944c6` di Chromium 156.0.8078.73, Linux,
WebGL2 Mesa llvmpipe. Ekspor Web release Godot 4.8 stable tanpa thread,
sajikan dari `127.0.0.1:8901`. Gunakan mouse lewat Chrome DevTools
Protocol di game yang berjalan. Jangan tarik kesimpulan soal FPS,
sentuhan atau penyimpanan Android dari sesi ini.

**Hasil utama** · Dalam 621 detik bermain aktif, semua 18 klik Jeda
mencapai tujuan. Satu [blocker kamera](#blocker-visual-terbuka) ditemukan
pada build ini dan [diperbaiki setelah uji](KAMERA-DESA-B.md).
Lihat [rasa bermain](#rasa-bermain), [temuan UX](#temuan-ux-dan-batas-uji)
dan [matriks 94 gambar](#matriks-gambar).

## Klik Jeda

**9/9 pada susunan awal, 9/9 pada pintasan, 0/18 masuk Diri.** Perlakukan gejala lama sebagai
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

### Ulangi saat pintasan berubah

Ukur ulang isi tombol saat [Bangun memenuhi baris](shots-web-playtest/43-jeda-lanjut.png)
setelah memperoleh kayu, lalu saat [dua pintasan berdampingan](shots-web-playtest/54-dua.png)
dekat kuil. Kotak tunggal (392,270)–(772,300) berubah menjadi
(392,270)–(577,300) dan (587,270)–(772,300). Titik tengah lama
jatuh di sela kedua tombol. Hindari memakai ulang koordinat setelah
susunan berubah.

| Detik | Pintu di Jeda | Klik (x,y) | Hasil dan bukti |
|---:|---|---|---|
| 407,2 | Bangun tunggal 1 | 582,285 | [Katalog 1/3](shots-web-playtest/44-langsung-1.png) |
| 413,4 | Bangun tunggal 2 | 582,285 | [Katalog 1/3](shots-web-playtest/45-langsung-2.png) |
| 419,9 | Bangun tunggal 3 | 582,285 | [Katalog 1/3](shots-web-playtest/46-langsung-3.png) |
| 525,0 | Kuasa kanan 1 | 680,285 | [Ritual tersedia](shots-web-playtest/55-kuasa.png) |
| 532,9 | Kuasa kanan 2 | 680,285 | [Ritual tersedia](shots-web-playtest/56-kuasa.png) |
| 540,7 | Kuasa kanan 3 | 680,285 | [Ritual tersedia](shots-web-playtest/57-kuasa.png) |
| 548,5 | Bangun kiri 1 | 485,285 | [Katalog 1/3](shots-web-playtest/58-bangun.png) |
| 554,5 | Bangun kiri 2 | 485,285 | [Katalog 1/3](shots-web-playtest/59-bangun.png) |
| 560,1 | Bangun kiri 3 | 485,285 | [Katalog 1/3](shots-web-playtest/60-bangun.png) |

Sebagai pembanding, klik Diri (484,201) pada detik 700,3 di
[Jeda Desa B](shots-web-playtest/69-kondisi.png).
[Lembar Diri](shots-web-playtest/70-diri.png) menawarkan Makan, Tidur
dan Makan di Lumbung. Ketiga isi ini berbeda jelas dari hasil 18 klik.

<a id="blocker-visual-terbuka"></a>

## Blocker visual pada build awal

Uji ulang di Web sudah lulus. [Lihat pengukuran dan gambar sesudah
perbaikan](KAMERA-DESA-B.md). Seretan dari (339,206) pada langkah 1
menggerakkan stik mengambang. Seretan balik pada langkah 3 memutar kamera.

**Kamera karakter menutup pandangan di alun-alun Desa B.** Ulangi dari
[posisi sesudah memberi Putri pangan](shots-web-playtest/82-beri.png),
hari 2 pukul 08.05. Gunakan koordinat kanvas 800×450 dan sensitivitas
Biasa. Durasi seret bergantung pada pemrosesan input di box.

1. Seret stik (87,362) → (42,388), tahan 0,88 detik lalu lepas.
   Seret kamera (339,206) → (521,222).
2. Lihat [08.28](shots-web-playtest/83-kamera.png) dan
   [08.35](shots-web-playtest/84-kamera.png). Tudung memenuhi
   tengah layar. HUD tetap terlihat, jalan dan sasaran tertutup.
3. Seret balik (527,226) → (351,208). [08.49](shots-web-playtest/85-putar.png)
   menampilkan wajah dari sangat dekat. Mengubah arah saja belum cukup.
4. Seret stik (87,362) → (112,313), tahan 0,88 detik dan lepas.
   [08.58](shots-web-playtest/86-geser.png) menunjukkan jalan kembali terlihat.

Catat satu kejadian ini untuk pemeriksaan jarak kamera dekat penghalang.
Jangan simpulkan penyebab dari gambar saja. Temuan dipertahankan dengan
bukti karena melibatkan pandangan 3D dan jalur render dikerjakan terpisah.

## Rasa bermain

Gunakan menit bermain aktif di bawah. Urutan lengkap juga mencakup
waktu membaca kartu dan memeriksa Jeda di antara rentang aktif.

| Menit | Pengalaman di layar |
|---|---|
| 0–1 | Satu tombol Bicara membuat pembuka mudah diikuti. Danu beranjak, lalu tawaran mengarah ke lapak. Upah 1 pangan, 45 menit, lelah +9 dan lapar +5 cukup untuk memutuskan. Gerak untuk batal terlihat selama kerja. |
| 1–2 | Makan menghabiskan upah. Panduan segera bicara soal barter sementara tas kosong. Menyusuri tepi desa untuk mencari kayu lebih membantu. Kata Hancurkan terasa berat sampai kartu menjelaskan pohon hilang permanen dan ada saksi. |
| 2–3 | Kembali melewati sumur membutuhkan sedikit memutar. Panel Rumah masih terpilih tepat di depan lapak. Ketuk tenda untuk membuka harga. Beli → jual → beli mudah diperiksa karena tas dan gudang berubah berlawanan. Desa berpindah dari 71 pangan dan 24 kayu ke 69 dan 25, kembali ke 71 dan 24, lalu 69 dan 25. |
| 3–4 | Kerja kedua membawa tas ke 3 pangan dan lelah ke 88. Beri Sari satu, bayar satu untuk tidur. Sesudah bangun, Ratri mengingat pohon yang ditebang. Konsekuensi terasa lebih jelas di percakapan ini daripada di Kronik yang tadi kosong. |
| 4–5 | Kamera Dewa membantu mencari kuil. Memilihnya dari jauh menampilkan syarat jarak. Berjalan mendekat memunculkan pintasan Kuasa dan membuat Ritual tersedia. Keluar ke pantai malam, peringatan lapar tetap terbaca. |
| 5–6 | Jalur gelap di antara desa lebih sulit dibaca daripada alun-alun yang diterangi lampu. Lingkaran kaki dan penanda sasaran membantu menjaga arah. Angka lapar naik dari 87 ke 93. |
| 6–7 | Tiba di Desa B dengan lapar 97. Pukul 23.27 badan 98, lapar 100, tas 1 pangan. Diri memisahkan biaya makan dari tas dan lumbung. Pilih tas. Pukul 23.41 lapar 46, tas kosong, stok B tetap 41. Menginap kemudian membuat utang yang sudah diperingatkan. |
| 7–8 | Putri butuh bekal. Sesudah Bicara sasaran berubah ke Rumah, sehingga Janji Seporsi tidak jadi dibuat. Kerja di lapak B memberi 1 pangan. Cari Putri lagi dan berikan upah tersebut. Pesan menyebut nama penerima dan lapar −18. |
| 8–9 | Dekat sumur, tudung menutup jalan sampai karakter bergerak. Saat lapar 83, Lihat Makan di Lumbung menawarkan biaya 0,36 pangan desa untuk lapar −42. Pesan hasil menegaskan tas tetap utuh. |
| 9–10 | Ikuti garis pantai sampai perahu dan dermaga. Di sini layar lebih lapang. Muncul Lihat pilihan lahan, tetapi tujuan tombol itu kurang jelas di tepi air. Kembali ke desa membuat arah mudah dikenali lewat sumur dan tenda bergaris. |

Hitung konservatif **621 detik (10 menit 21 detik)** saat dunia
berjalan, termasuk berjalan, mengamati perubahan kondisi dan memutar
kamera. Ambil selisih waktu input dan tangkapan layar di box, tanpa
mengonversi menit simulasi atau waktu tidur. Gunakan detik sejak
navigasi sebagai acuan, sama dengan tabel klik. Sisihkan pemuatan,
Jeda, kartu yang membekukan waktu dan beberapa sela pendek di antaranya.
Rentang yang dihitung adalah 20–35, 45–65, 89–103, 185–247, 257–313,
323–332, 342–351, 363–380, 423–432, 465–516, 567–694, 720–743,
756–780, 790–855 dan 865–985.

## Temuan UX dan batas uji

- **Tahan pratinjau upah, tidur dan makan.** Biaya muncul sebelum
  keputusan. Di Desa B, kartu tidur menyebut utang +2 ke pemilik dan
  pesan bangun mengonfirmasi utang. Besar utang sesudahnya tidak diukur.
- **Pindahkan alasan jeda kerja ke Lihat upah di panel cepat.** Di
  gambar 05 tombol redup dan klik tidak bereaksi. Gambar 25 dan 38
  baru memperlihatkan sisa waktu. Hindari membuat pemain menebak
  apakah lokasi, persediaan atau waktu yang menghalangi.
- **Pindahkan petunjuk barter ke saat punya modal.** Gambar 25
  mengajak barter tepat setelah bekal habis. Arahkan ke sumber kayu
  atau kerja dulu agar langkah berikutnya bisa dilakukan.
- **Tahan peringatan pohon, buang perbedaan istilah untuk aksi sama.**
  Panduan menyebut kayu, kartu menyebut Hancurkan Pohon, bilah kerja
  menyebut Nebang pohon. Pertahankan akibat permanen dan saksi karena
  ingatan Ratri memberi bukti setelahnya.
- **Tinjau pergantian sasaran otomatis.** Rumah masih terpilih di
  depan lapak dan panel Putri berubah sesudah Bicara (76–78).
  Usulkan penanda pergantian yang jelas sebelum tindakan berikut.
  Menahan di posisi tombol lama tidak menghasilkan janji. Jangan
  hitung sebagai pengujian janji sampai selesai.
- **Rapikan nama di Faksi.** Gambar 23 menampilkan
  `keluarga-kepala-desa` dan utang di baris berikutnya. Buang tanda
  hubung internal di label pemain agar hubungan empat angka terbaca
  sebagai satu kelompok. Teks tetap utuh.
- Krisis pangan desa tidak terlihat. Bedakan lapar karakter 100 dari
  krisis stok desa. Jangan paksa krisis lewat debug. Biarkan seluruh
  usulan di atas sebagai catatan dalam lingkup playtest.

## Matriks gambar

Buka [folder PNG bernomor](shots-web-playtest/). Setiap nomor di bawah
menunjuk satu tangkapan 800×450. Periksa judul, teks, tombol dan batas
panel pada gambar penuh. Seluruh gambar sudah dibuka satu per satu.
Tidak terlihat teks terpotong, tabrakan panel atau tombol hilang pada
keadaan yang direkam. Blocker kamera dicatat terpisah di atas.

| Nomor | Keadaan yang terlihat |
|---|---|
| 01–05 | Danu pagi, sesudah Bicara, Lihat upah, progres Bantu Kerja, tas dan lapak |
| 06–07 | Beranda Jeda dan Semua fitur |
| 08–12 | Tiga halaman Bangun dan dua halaman Kuasa |
| 13–20 | Pengaturan, pengulangan tiga pintu dan Lanjut |
| 21–23 | Kronik tanpa catatan, Gelar kosong, reputasi Faksi |
| 24–27 | Stik, Makan, eksplorasi pagi, pinggir desa |
| 28–31 | Risiko pohon, tebang, petunjuk kayu dan sumur |
| 32–35 | Pasar A sebelum transaksi, beli, jual, beli lagi |
| 36–40 | Tawaran baru, upah, Sari, Beri Pangan dan lelah 88 |
| 41–47 | Biaya tidur, sore, pintasan Bangun dan ingatan Ratri |
| 48–54 | Kamera Dewa, kuil jauh, Jeda, kembali ke karakter, jalan sore, kuil dekat, dua pintasan |
| 55–61 | Kuasa dan Bangun dari pintasan berdampingan, kembali ke kuil |
| 62–68 | Pantai malam, jalan antar desa, lapar 82 sampai 99 |
| 69–72 | Lapar 100, Diri, makan terakhir, lapar 46 |
| 73–78 | Pergantian hari, tidur dengan utang, Putri dan pergantian sasaran |
| 79–82 | Lapak B, upah dari tas kosong, bertemu Putri lagi dan memberi makan |
| 83–86 | Kamera terlalu dekat, putar balik, pulih dengan berjalan |
| 87–89 | Biaya makan, konfirmasi lumbung B dan tepi ladang |
| 90–94 | Pesisir, dermaga, kembali ke Desa B, pantai dan Jeda akhir hari 2 pukul 13.17 |

## Verifikasi dan ruang disk

- Impor dan ekspor Web release berhasil. Ambil hanya entri
  `web_nothreads_release.zip` dari arsip resmi lewat permintaan rentang
  byte dan cocokkan CRC agar arsip penuh 1,35 GB tidak memenuhi disk.
  Log menyebut daemon ADB tidak terhubung saat keluar. Ekspor Web
  termuat di Chromium. Tidak ada build atau tes Android.
- Navigasi mulai 01.06.15 UTC, tangkapan akhir pada detik 994,2.
  Viewport sempat kembali ke 820×457 setelah koneksi kontrol awal
  ditutup, termasuk saat Bicara pertama. Kunci kembali 800×450
  sebelum Lihat upah dan seluruh uji Jeda. Ambil ulang gambar 02
  setelah ukuran dikunci. Gunakan satu sesi tanpa ubahan status debug.
- Jalankan Godot headless dengan audio Dummy dan direktori data
  terpisah per suite. **361 pemeriksaan lulus, 10 suite keluar 0**.
  Periksa log untuk FAIL, ERROR dan SCRIPT ERROR. Tidak ada kegagalan.
  Probe kotak kontrol semula memperingatkan enam objek saat keluar.
  Ulangi memakai `Ui.release_scene` agar mixer sempat selesai.
  Koordinat tetap sama dan peringatan hilang.
- Periksa dimensi dan integritas 94 PNG, tautan lokal, serta waktu
  dan koordinat 18 baris terhadap log input. Gambar berjumlah
  27.005.316 byte. Berkas terbesar yang ditambahkan adalah
  [04-bantu.png](shots-web-playtest/04-bantu.png), 424.010 byte.
- Disk bebas awal 918.618.112 byte (877 MiB menurut `df -h`).
  Bersihkan cache transformasi Gradle yang bisa dibuat ulang sebelum
  ekspor dan cache profil Chromium uji setelah sesi. Disk bebas akhir
  sekitar 1,20 GB (1,12 GiB). Tidak ada direktori proyek lain yang
  dibersihkan.

| Suite | Lulus | Suite | Lulus |
|---|---:|---|---:|
| test_input | 58 | test_market_ui | 23 |
| test_modes_0100 | 23 | test_market | 57 |
| test_audit_0130 | 58 | test_market_stalls | 25 |
| test_action_sheet | 11 | test_ui_090 | 85 |
| test_settings_0102 | 10 | test_ux_0111 | 11 |
