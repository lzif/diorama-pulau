# Diorama Pulau · 0.13.0 (code 36)

## Android Tes 0.30.0 (53) · 25 Desember 2026

- [Bangun](godot-diorama/README.md#kendali) menambah jalan tersambung
  dengan bonus langkah 50% dan biaya rute A* sesuai kecepatan,
  jembatan kayu 6 m di ceruk barat dermaga dan lentera malam.
  Skema save tetap 10. Bentuk ceruk memakai delta tinggi yang sudah ada.
- Pindah mengganti model asal dengan garis emas. Pustaka potret
  menampilkan tiga entri per halaman. Pemeriksaan Vulkan Mobile
  390×844 di Linux mencakup pratinjau, penolakan dan hasil.
- Uji jalur memeriksa fisika pemain, penyeberangan warga, dua daratan
  terputus, bongkar, riwayat, simpanan, lelah dan tombol Pustaka.
  Instalasi pembaruan, retensi data, sentuhan dan performa HP fisik
  masih perlu diuji.

## Android Tes 0.25.0 (48) · 25 Desember 2026

- Jeda → Kisah menyatukan Janji Seporsi dan jejak panduan dengan
  Kronik, Gelar dan Faksi. Enam gelar mengikuti tokoh aktif. Saat
  gelar terbuka, pemberitahuan muncul tanpa menjeda permainan.
  Skema save tetap 10. Uji jurnal membandingkan keempat halaman
  sebelum dan sesudah muat ulang.
- Sangga memperlebar pijakan dan mengubah arah lutut serta sepatu.
  Uji adegan memeriksa celah kaki di arah utama dan orbit ±30°
  pada Rayu, Gesek dan Reda. Panel diperiksa di Vulkan Mobile Linux
  390×844 dan 360×640. Pengujian HP fisik masih diperlukan.

## Android Tes 0.24.0 (47) · 25 Desember 2026

- [Bangun → Area](godot-diorama/README.md#kendali) mendukung seret
  kotak atau dua ketukan. Salin, pindah dan hapus memeriksa seluruh
  kelompok sebelum mengubah dunia. Pindah dan hapus khusus milik pemain.
  Biaya, putaran dan alasan penolakan tampil di atas tombol. Urungkan
  dan Ulangi memulihkan seluruh transaksi. Skema save tetap 10.
- Katalog potret lebih pendek. Pustaka memuat lima entri per halaman
  pada 390×844 dengan konfirmasi hapus terpisah. Tampilan Vulkan Mobile
  diperiksa pada Linux, termasuk pilihan campuran, penolakan, hasil,
  putaran dan pemakaian kembali template.
- Godot 4.8 Linux lulus 29 pemeriksaan area, 15 template, 13 riwayat,
  42 diagonal, 40 penempatan, 22 panel, 13 rangkaian, 13 navigasi pagar,
  49 kerja, 8 menu Pulau, 106 kelanjutan save dan 72 audit.
  Instalasi pembaruan, retensi progres, sentuhan dan performa pada
  Android fisik masih perlu diuji.

## Android Tes 0.23.0 (46) · 25 Desember 2026

- [Bangun](godot-diorama/README.md#kendali) bisa menyalin lewat ketuk
  satu bangunan atau hingga empat ruas pagar tersambung. Pustaka lokal
  menyimpan 24 bentuk bernama, terpisah dari save skema 10.
  Pratinjau membedakan sirap, pintu, jendela dan kusen saat valid
  maupun terhalang. Panel menyebut alasan penolakan.
- Godot 4.8 Linux lulus 15 pemeriksaan template, 42 diagonal,
  40 penempatan, 22 lembar aksi, 13 riwayat, 13 rangkaian pagar,
  49 kerja, 8 menu Pulau, 106 kelanjutan save dan 72 audit. Sebelas tangkapan
  Vulkan Mobile 390×844 diperiksa. Seleksi area belum tersedia.
  Uji instalasi, keyboard, sentuhan dan retensi progres di Android
  fisik masih terbuka.

## Android Tes 0.22.0 (45) · 25 Desember 2026

- [Rilis dan migrasi](godot-diorama/README.md#pembaruan-apk-tes-dan-progres)
  memakai sertifikat Tes v0.21.0 lewat dispatch workflow Mobile pada main.
  Verifikasi lokal menghasilkan APK v0.21.0 identik dari artefak unsigned.
  Penandatanganan dipatok ke Build Tools 36.0.0 setelah dispatch pertama
  gagal dengan pilihan tool otomatis. Jalur v0.20.0 berbeda sertifikat
  dan belum punya migrasi save.
- Panel riwayat potret 390×844 memuat lima tombol setinggi 53 piksel
  dengan sela sekitar 9 piksel. Petunjuk keyboard disembunyikan di
  potret dan layar sentuh. Tapak valid biru, penolakan merah.
- Urungkan dan Ulangi mencakup tanam, tebang dan bongkar. Skema save
  tetap 10. Godot 4.8 Linux lulus 38 pemeriksaan penempatan, 49 kerja,
  35 diagonal dan 106 kelanjutan save. Uji pembaruan di atas v0.21.0,
  retensi progres, sentuh dan render pada Android fisik masih terbuka.

## Riwayat dan salinan Bangun · 25 Desember 2026

- Android Tes 0.21.0 (44) menambahkan Urungkan, Ulangi dan Salin
  untuk pagar dan tujuh bangunan. Satu pemasangan memulihkan seluruh
  lompatan waktu beserta stok, saksi, rute dan keadaan desa. Simpanan
  tetap skema 10. Riwayat hingga delapan langkah hanya di memori.
  Lihat [kendali](godot-diorama/README.md#kendali).
- Godot 4.8 Linux meluluskan 13 pemeriksaan riwayat, 34 diagonal,
  28 penempatan dan 72 audit. Dalam 12 tampilan Vulkan 390×844,
  dua ruas memerlukan 6 kayu, 90 menit dan lelah +16. Urungkan
  memulihkan 10 kayu pukul 08.00, Ulangi menyisakan 4 pukul 09.30.
  Uji pembaruan, rendering dan sentuh Android fisik masih terbuka.

## Penempatan dan akses bangunan · 25 Desember 2026

- **Bangun** menampilkan model tujuh struktur, arah depan, tapak,
  sudut, stok dan biaya. Ketuk atau seret, putar 90° lalu pasang.
  Konfirmasi dan akhir kerja memeriksa tapak lagi. Save skema 10
  menyimpan putaran nonnol saja. Bangunan lama menghadap arah semula.
- A* mengantar warga ke sisi masuk rumah, bengkel, pasar, kuil dan
  sumur. Saat terhalang, warga beralih ke pelataran atau pusat desa
  dan mencoba lagi setelah 45 tick. Langkah menghindar bisa menyamping.
- Godot 4.8 Linux meluluskan 25 pemeriksaan penempatan, 16 akses,
  60 dialog, 51 pengikut dan 106 pemulihan. [Audit 390×844](UIUX-POLISH-AUDIT.md#ronde-kelima)
  dan [kendali](godot-diorama/README.md#kendali) mencatat hasil dan cara mencoba.
  Versi Tes 0.20.0 dari main tetap. Uji Android fisik dan perbaikan
  jurnal, cerita serta gelar masih terbuka.

## Rangkaian pagar · 25 Desember 2026

- Di **Bangun → Pagar → 2 titik**, pilih **+ Ruas** untuk mengunci
  belokan. **Urung** menghapus ruas terakhir. **Pasang** membayar
  hingga empat ruas sekaligus dan mempertahankan ujung terakhir untuk
  disambung. **Selesai** kembali bermain. Lihat [panduan](godot-diorama/README.md)
  dan [audit portrait](UIUX-POLISH-AUDIT.md#ronde-keempat).
- Seluruh draf diperiksa lagi saat kerja selesai. Satu penghalang
  membatalkan biaya untuk semua ruas. Draf hanya di memori, setiap
  ruas jadi memakai record pagar skema 10. Versi dan APK tetap.
- Godot 4.8 stable di Linux meluluskan 13 pemeriksaan rangkaian,
  28 pemeriksaan diagonal dan sentuhan, serta 13 pemeriksaan rute.
  Bandingkan 12 gambar dasar dengan 21 gambar hasil 390×844.
  [Workflow Bangun](.github/workflows/bangun.yml) menguji enam suite
  terkait saat berkas yang dipantau berubah di main atau branch lane D.
  Uji Android fisik masih terbuka.

## Pagar dua titik dan celah sempit · 25 Desember 2026

- Pilih **Bangun → Pagar → 2 titik**. Ketuk kedua ujung atau seret,
  tempel ke tiang lama, lalu cek arah, panjang dan biaya. Gerak atau
  batal sebelum selesai tidak memakan kayu. Putar 90° tetap tersedia.
- Tiang, rel, collider, pratinjau dan save memakai arah yang sama.
  Skema 10, versi 0.13.0 dan code 36 tetap. Tidak ada rilis baru.
- Warga memeriksa seluruh langkah terhadap pagar dan memakai celah
  yang cukup lebar di antara sel. Kartu Kuasa dan Bangun diperbesar di
  portrait tinggi. Kamera naik bertahap ketika terhalang.
- Godot 4.8 stable di Linux meluluskan 34 dari 34 suite dengan data
  terpisah. Uji pagar mencakup dua ketukan, seret, save lama, 1.800
  rute pada 180 arah, celah 1,20 m dan jalan keluar dari sudut diagonal.
  [Audit, bukti 390×844 dan batas tersisa](UIUX-POLISH-AUDIT.md#ronde-ketiga).
  Uji perangkat Android masih terbuka.

## Kamera, HUD dan rute warga · 25 Desember 2026

- Di dekat sumur dan rumah Desa B, kamera naik untuk membuka pandangan.
  Sudut pilihan pemain kembali saat jalan bebas. Preset Dewa menjaga
  garis pantai tetap terlihat pada layar tegak, termasuk saat berputar.
- Di portrait tinggi, Jeda, aksi cepat, jam dan kartu lebih besar.
  Pengingat janji berbagi lebar jam. Panduan dan kabar punya kolom sendiri.
- Pagar mendatar dan tegak menutup sel sesuai arah. Jalur lama yang
  memotong pagar baru dihitung ulang. Setelah dibongkar, sel bisa dilalui lagi.
  Struktur lain tetap memakai radius. Saat itu pagar masih dua sumbu.
- Godot 4.8 stable di Linux meluluskan 33 suite dengan data baru per
  suite. Periksa juga 17 pasang gambar 390×844 serta ekspor Web di
  Chromium 156 dari Jeda sampai Dewa dan kembali ke karakter.
- [Audit ronde kedua](UIUX-POLISH-AUDIT.md#ronde-kedua) memuat cara uji,
  batas grid, dan pemeriksaan di perangkat yang masih diperlukan.

## Penempatan pagar · 25 Desember 2026

[Audit UI dan bukti 390×844](UIUX-POLISH-AUDIT.md). Putar pagar sebelum
memasang. Sambungkan lurus atau siku. Periksa warna, alasan dan stok kayu.
Arah tersimpan dalam skema 10. Lembar aksi dan Jeda menyesuaikan layar
portrait tinggi. Uji sentuh, inset, teks kecil dan Vulkan di HP masih terbuka.
Tindak lanjut kamera dan HUD tercatat di ronde kedua.

## Badan Naia dan Kirana · 23 Desember 2026

[Fase 5](FASE-5-BADAN.md) memakai satu badan dewasa untuk dua rig. Tab
[Busana](shots-badan/creator.png) memilih Lengkap, Pakaian dalam atau
Telanjang. Album v1 menyimpan pilihan ini bersama morph. Saat dibuka
lagi, creator memulihkan slot terakhir yang berhasil disimpan atau
dimuat. Uji simpan, perpindahan empat karakter, restart dan
[Plaza](shots-badan/plaza.png) lulus di Godot 4.8 Linux. Bukti tampak
depan, samping 90° dan belakang untuk semua kombinasi serta foto dekat
anatomi tersedia di laporan. Android belum terverifikasi tanpa HP fisik.

## Kirana · Karakter kedua · 23 Desember 2026

Ronde kepala sesudah `34e01f7` memperbaiki bob, poni, rahang, kelopak,
iris, perona, jepit, anting, kerah dan kompas. Rasio lebar rambut atas
terhadap pipi turun dari 1,86 menjadi 1,56. Acuan sekitar 1,57. Belum
identik 1:1. Lihat [rasio dan selisih per panel](FASE-4-KARAKTER2.md#kepala-kirana)
dan [Naia berdampingan dengan Kirana](shots-kirana-kepala/creator-naia-kirana.png).
Render Godot 4.8 dan tiga perpindahan preset lulus di Linux 960 × 540.
Uji lengkap terakhir pada 4.2. Hak bot tidak diubah. Android belum
terverifikasi tanpa HP fisik.

[Fase 4](FASE-4-KARAKTER2.md) menambahkan Kirana ke [pemilih karakter](shots-karakter2/creator.png)
di samping Naia, Laras dan Suri. Model, rig, rambut dan busana Kirana terpisah.
[Depan](shots-karakter2/body-front.png), [profil kepala](shots-karakter2/head-left.png)
dan [belakang](shots-karakter2/body-back.png) direkam dari Godot.
Uji perpindahan preset, 15 slider, modul, warna, ekspresi, pose, album
dan restart lulus di Linux. Penilaian visual dan peringatan saat keluar
dari dunia ada di laporan. Android belum terverifikasi tanpa HP fisik.

## Naia · Profil wajah · 23 Desember 2026

[Fase 3](FASE-3-PROFIL.md) membandingkan [profil awal](shots-naia-3/before-detail.png)
dan [profil baru](shots-naia-3/detail.png) pada kamera 90° yang sama.
Hidung lebih kecil, garis bibir lebih panjang, pipi lebih tirus dan
dagu maju dengan rahang menyapu ke leher. Kesembilan slider wajah
lulus uji minimum, default, maksimum dan reset di Godot. [Naia, Laras
dan Suri](shots-naia-3/presets.png) tetap memakai preset semula.
Android belum terverifikasi tanpa HP fisik.

## Playtest Web · 23 Desember 2026

[Hasil dan matriks 94 gambar](PLAYTEST-WEB-2026-12-23.md) dari
621 detik bermain aktif di Chromium. Semua 18 klik Jeda tepat sasaran
pada susunan awal dan setelah pintasan berubah. Pertahankan input dan
HUD. Sepuluh suite terkait lulus dengan 361 pemeriksaan. Barter dua
arah, lapar 100, makan dari tas dan dari lumbung teruji. Krisis stok
desa tidak terlihat. Temuan visual saat itu ada di alun-alun Desa B.
[Kamera terlalu dekat](PLAYTEST-WEB-2026-12-23.md#blocker-visual-terbuka)
sampai karakter bergerak. Lihat gambar 83–86 untuk reproduksi.

## Audit 21 Desember 2026

[Tiket T1–T11](TIKET-AUDIT-2026-12-21.md) dan [peta 42 tindakan](DESAIN-UI-090.md).

- Sapaan awal hanya Bicara. Panduan enam tahap mengikuti tindakan yang
  sudah dilakukan. Abaikan tersimpan. Semua fitur tersedia dari Jeda
  sejak awal, tanpa Debug di menu pemain.
- Pratinjau upah, biaya, saksi, utang dan kerusakan permanen tersedia
  sebelum menyetujui tindakan. Makan dari tas dan lumbung memerlukan
  pilihan pemain. Lapar tetap melemahkan badan. Selama ada makanan yang
  bisa dipakai, lapar saja tidak membunuh pemain yang diam.
- Krisis berakhir saat stok desa mencapai 22 pangan. Pasar, ransum,
  Janji Seporsi dan pesta memakai persediaan nyata. Peti dari save
  lama tetap bisa dibongkar. Skema simpanan tetap 10.
- Titik bangun mengikuti seretan sampai Pasang, termasuk sambungan
  pagar dan jeda. Boot memakai ilustrasi dan nama Diorama Pulau.

## Pemeriksaan 0.13.0

Godot 4.8 stabil di Linux, 30 suite dan 1.376 pemeriksaan lulus,
termasuk 58 di `test_audit_0130.gd`. Log diperiksa juga untuk kesalahan
skrip. [Uji browser](WEB-TEST.md) dilengkapi matriks Vulkan Mobile
1280×720 di Linux. Semua 85 gambar diperiksa satu per satu.
Sebanyak 62 gambar Vulkan, 23 gambar browser dan rekap suite ada dalam artefak
`shots-0130.zip`. Skrip `tests/capture_views.gd` dan
`tests/capture_promises.gd` menghasilkan ulang bagian Vulkan.

Kunci permanen rilis tidak tersedia di box ini. APK bertanda tangan,
pemeriksaan sertifikat dan pembaruan di perangkat Android belum diuji.
Preset disiapkan untuk 0.13.0 dengan versionCode 36.

---

# Arsip 0.11.0 (code 32)

## Pasar Dua Desa

[Rencana](PASAR-0.11.0.md) selesai. [Aturan barter](godot-diorama/README.md)
dan [peta 45 tindakan](DESAIN-UI-090.md) memuat harga serta aturan sentuh.
Format simpanan dunia tetap di skema 9.

- Kedua lapak satu desa berbagi stok. Kabar pedagang dan panji gandum memakai harga yang sama dengan kartu. Menjual pangan saat krisis ikut memenuhi tiga bantuan desa bersama Bantu Kerja.
- Sebelas tindakan lama tetap meminta tahan 0,8 detik. Membeli pangan juga meminta tahan jika pembelian itu menurunkan persediaan melewati ambang pesta yang sedang disiapkan. Saat jari diangkat, perubahan harga, risiko atau sasaran membatalkan transaksi tanpa biaya.
- Perdagangan pagi memperhitungkan kayu yang dibayar pembeli dan ruang gudang penjual di kedua arah. Kronik mencatat kiriman penting saat pangan menipis.
- Jam, panduan dan kabar punya ruang terpisah. Harga dan penanda tahan muat di kaki kartu. Panel cepat memakai ulang tombol selama susunan dan warnanya tetap. Animasi barter memperlihatkan barang dan pembayaran, dengan hasil tertulis di bawah jam atau panduan.
- Bar status, kerja dan waktu tahan menggambar lebar isinya sesuai nilai. Di Android, ketiganya sebelumnya bisa tampak penuh sejak awal.
- Loop suara menyertakan sampel pertama setelah ujung putaran untuk interpolasi. Batas waktu loop tetap.

## Verifikasi

Godot 4.8 stabil di Linux menjalankan 26 suite dengan direktori data terpisah.
Seluruh 1.219 pemeriksaan lulus, termasuk 152 di empat suite pasar dan dagang.
Uji tambahan 30 hari dengan masing-masing desa sebagai penjual menyisakan 25
warga hidup pada kedua skenario, tanpa stok negatif. Uji 240 frame waktu
nyata dengan tiga loop aktif dan pelepasan scene selesai bersih.

Untuk mengulang dari direktori `godot-diorama`, sertakan pemeriksaan log.
Kesalahan skrip bisa memotong eksekusi meski proses keluar dengan kode nol.

```sh
set -e
logs="$(mktemp -d)"
for suite in tests/test_*.gd
do
    log="$logs/$(basename "$suite").log"
    XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --script "res://$suite" >"$log" 2>&1
    if grep -E 'SCRIPT ERROR:|^ERROR:|^FAIL[: ]' "$log"
    then
        exit 1
    fi
    tail -1 "$log"
done
```

Renderer Mobile Vulkan dengan llvmpipe dan Xvfb menghasilkan 25 gambar
1280 × 720 dan tujuh tampilan tambahan untuk panduan dan pasar di 1080 × 540.
Pemeriksaan mencakup tiga ukuran UI, dua kamera, tiga waktu, mode, harga
ganda dan lembar pesta. Susunan 204 tapak sama dengan 0.10.2, tanpa tumpang
tindih. Gunakan direktori data baru untuk mengambil gambar.

```sh
shots="$(mktemp -d)"
echo "$shots"
XDG_DATA_HOME="$(mktemp -d)" godot --path . --rendering-method mobile \
    --resolution 1280x720 --fixed-fps 30 --script tests/capture_views.gd -- "$shots"
```

## Android

APK arm64-v8a memakai sertifikat rilis 0.10.2. Verifikasi v2, v3 dan
`zipalign -c -P 16 4` lulus. Uji di Android 14 dengan translasi ARM64
memasang code 32 di atas APK resmi code 31 tanpa menghapus data.

APK lama berhenti pada thread audio di lingkungan uji. Simpanan pengujian
dibuat dengan code 31 yang hanya diberi sampel tambahan di ujung loop,
lalu APK resmi dipasang kembali sebelum pembaruan. Tahap panduan sesudah
Bicara terbawa. Upah Bantu Kerja dari lapak dan sumur dipakai untuk berdagang di desa A.
Di APK akhir, bar menampilkan Badan 100, Lapar 82 dan Lelah 65 sesuai
angka di Jeda. Menjual dari lembar dan membeli dari panel cepat
mengembalikan stok dari 70 pangan dan 24 kayu ke jumlah semula.
Tas kembali berisi 2 pangan dan 0 kayu. Setelah aplikasi dibuka ulang,
stok, isi tas dan jam permainan seusai barter terbaca kembali.

## Batas pengujian

Layanan ActivityManager di emulator sempat macet sebelum proses game
dimulai dan saat permintaan penghentian lewat adb. Pengawas Android
memulai ulang layanan sistem. Uji langsung di HP untuk suara, FPS, sentuhan bersamaan di tepi layar
dan perpindahan aplikasi saat menahan masih terbuka. `aapt2` memberi
peringatan referensi ikon bertema pada kedua APK. Menutup paksa proses
headless dengan `--fixed-fps` dan `--quit-after` juga memberi peringatan
enam objek audio saat keluar. Uji waktu nyata dengan pelepasan scene
serta seluruh suite selesai tanpa peringatan itu.
