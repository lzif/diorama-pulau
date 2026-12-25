# Audit UI dan penempatan pagar · 25 Desember 2026

Gunakan `lane/d-uiux-polish` dari `main` (`9f76f31016944d29d72fb0d896e0ca8f0194319f`).
Katalog Bangun, pemasangan pagar, seret dan konfirmasi sudah ada di sana dan
di `lane/e-iki-overhaul` (`ee09821866e7f5468ca663db434ec4c23be8d7b6`).
Pisahkan perubahan ini dari pengerjaan karakter. Pertahankan versi 0.13.0 dan skema 10.

## Acuan keputusan

- **W** · [WorldBox – The Best Sandbox God Simulator Game](https://www.superworldbox.com/).
  Pertahankan kesempatan mengamati penduduk saat membangun dan pisahkan kuasa
  yang merusak dari kerja karakter. Situs menjelaskan penciptaan, pengamatan
  dan kehancuran. Pembagian menu merupakan keputusan lokal.
- **F** · [Controls – Factorio Wiki, Basic interaction](https://wiki.factorio.com/Controls).
  Ambil rotasi benda yang masih di kursor, pembatalan dan pemisahan
  pratinjau dari pembangunan. Pakai tombol sentuh. Tolak pembangunan paksa
  karena dapat menyingkirkan penghalang tanpa keputusan terpisah.
- **O** · [OpenTTD – Building tracks, Using the Autorail tool](https://wiki.openttd.org/en/Manual/Building%20tracks).
  Ambil pratinjau arah sepanjang seretan. Tolak pemasangan otomatis saat
  jari lepas karena pemain masih perlu memeriksa kayu, waktu dan lokasi.
  Pilih siku dari dua segmen agar tiap biaya tetap eksplisit.

## Urutan perbaikan ronde pertama

Baca P0 sebagai penghalang pemasangan, P1 sebagai risiko salah baca atau salah sentuh,
P2 sebagai perbaikan berikutnya. Usaha relatif terhadap satu perubahan lokal.
Gunakan “lokal” untuk temuan dari kode dan gambar proyek sendiri.

| Prioritas | Permukaan dan dampak awal | Tindakan | Usaha | Acuan | Status |
|---|---|---|---|---|---|
| P0 | Pagar hanya menyambung pada X. Jalur tidak bisa membelok. | Putar 90°, tempel lurus atau siku, simpan arah dan putar collider. | Sedang | F, O | Dikerjakan |
| P0 | Kartu ikut terkunci saat titik awal terhalang. Pemain sulit menemukan cara memindahkannya. | Izinkan memilih pagar jika bekal dan tenaga cukup. Kunci Pasang sampai titik sah. | Kecil | O | Dikerjakan |
| P0 | Kotak transparan kurang menunjukkan arah dan konfirmasi kecil. | Tampilkan bilah pagar transparan, sudut, alasan atau status siap, biaya dan tiga tombol terpisah. | Sedang | F, O | Dikerjakan |
| P1 | Bangun dan Kuasa memadatkan empat kartu sejajar di 390 px. | Susun 2×2 pada layar tinggi. Sisakan ruang analog saat Bangun, jaga peringatan tahan di Kuasa. | Sedang | W, lokal | Dikerjakan |
| P1 | Jeda, Semua fitur dan Pengaturan menutupi wajah. | Tempatkan panel di atas pemain. Pertahankan urutan, pintasan dan Lanjut. | Kecil | Lokal | Dikerjakan |
| P1 | Tas kosong dan kurang kayu mudah terlewat. | Pertahankan petunjuk pohon dan jumlah kekurangan pada kartu. Tampilkan stok saat memutar. | Kecil | Lokal | Dikerjakan |
| P1 | Kamera Bangun dapat memotong ujung pagar di samping badan. | Lebarkan sudut pandang saat Bangun di layar sempit. Pertahankan seret untuk memindahkan titik. | Kecil | O | Dikerjakan |
| P1 | Sasaran warga, dialog, biaya dan Diri memakai huruf kecil. | Perbesar lembar bersama. Uji teks panjang dan nama warga pada HP. | Sedang | Lokal | Dikerjakan sebagian, batas keterbacaan |
| P1 | HUD jelajah, jam, Jeda kecil dan tombol halaman masih rapat. | Ukur jangkauan jempol, inset dan ukuran huruf pada perangkat sebelum mengubah HUD tetap. | Sedang | Lokal | Nanti |
| P1 | Kamera Dewa memotong sisi pulau di portrait. Kamera dekat bangunan dapat terdesak di Desa B. | Uji batas pantai dan [reproduksi alun-alun](PLAYTEST-WEB-2026-12-23.md#blocker-visual-terbuka) terpisah. | Besar | W | Batas kamera |
| P2 | Kabar berhasil dan angka kayu melayang mudah terlewat. | Pertahankan kabar, cincin dan perubahan stok. Uji durasi saat kabar berturut-turut. | Kecil | Lokal | Nanti |
| P2 | Kronik kosong sudah memberi alasan tetapi panel lama menyita separuh layar. | Gunakan ukuran Jeda baru dan pertahankan petunjuk catatan pertama. | Kecil | Lokal | Dikerjakan |

## Periksa bukti

Bandingkan gambar Godot 4.8 Compatibility pada 390×844. Gunakan dunia uji
dengan waktu dan pose dibekukan untuk perbandingan. Berikan kayu di skenario
uji agar kartu bisa dipilih. Uji juga stok nol di ekspor Web.

| Sebelum | Sesudah | Periksa |
|---|---|---|
| [Jeda](shots-uiux/jeda-awal.png) | [Jeda](shots-uiux/jeda.png) | Wajah pemain bebas dari panel. |
| [Kotak](shots-uiux/pagar-awal.png) | [0°](shots-uiux/pagar.png) dan [90°](shots-uiux/putar.png) | Titik tetap, orientasi bilah berubah. Tombol sekitar 45 px, sebelumnya 21 px. |
| [Tidak sah](shots-uiux/kurang-awal.png) | [Kurang kayu](shots-uiux/kurang.png) | Periksa teks alasan, warna merah dan Pasang nonaktif. |
| Satu sumbu | [Siku](shots-uiux/sudut.png) | Cocokkan ujung pratinjau dengan segmen pertama. |

Telusuri `main.gd` untuk seret, validasi saat lepas dan akhir animasi.
Gunakan `sim_resolve.gd` dan `sim_sandbox.gd` sebagai sumber keputusan.
Pertahankan jalur `main_feedback.gd` → `fx_layer.gd` untuk ghost dan
`action_sheet.gd` untuk Pasang atau Batal. Pakai mesh `dynamic_view.gd`
tanpa collider selama pratinjau. Putar akar struktur beserta collider
di `world_sync.gd`. Anggap pagar lama mendatar bila `fence_vertical` tidak ada.

Jalankan `tests/test_audit_0130.gd` dengan direktori data baru. Periksa
biaya sekali setelah sukses, batal tanpa biaya, tapak silang, muat ulang
dan pembaruan selama tombol ditekan. Ronde pertama membatasi orientasi pada dua sumbu.
Siku memakai dua pemasangan. Saat ronde pertama, navigasi warga masih memakai radius struktur.
Jangan simpulkan performa Vulkan, sentuh fisik atau persistensi Android
dari Xvfb dan Chromium.

## Ronde kedua

Uji dari `054bb53` dengan Godot 4.8 stable. Tangkapan portrait memakai
390×844 dan renderer Mobile dengan llvmpipe di Xvfb. Posisi simulasi
dibekukan dengan fisika dunia tetap terdaftar.

| Prioritas | Temuan dan tindakan | Uji ulang |
|---|---|---|
| P1 | Di Desa B, jarak 1,15 membuat tudung memenuhi layar. Naikkan sudut bila garis dari badan atau dekat kaki terhalang. Pertahankan arah orbit. | `test_camera_mobile.gd` di (21, 13.25) menghadap sumur dan (28.42, 13.70) menghadap rumah. Periksa jarak aman dan pemulihan sudut sesudah berbalik. |
| P1 | Jarak Dewa semula berhenti di 201,5. Perhitungkan lebar layar dan batasi tarikan penghalang pada zoom dekat. | Proyeksikan 96 titik radius 56 sepanjang 16 arah di 390×844, 360×800 dan 360×900. |
| P1 | Perbesar HUD, Jeda dan navigasi kartu saat tinggi mencapai 1,6 kali lebar. Beri ruang untuk pengingat di bawah jam dan teks kartu warga serta Diri. | `test_action_sheet.gd` menguji sentuhan Jeda, status mendesak bersama janji, panduan, kabar, 42 aksi dan 12 penanda tahan. Ulangi halaman dengan inset 0 dan 80 unit kanvas. |
| P1 | Pagar di antara titik grid bisa dilewati. Ikuti orientasi, periksa rute saat pagar dipasang dan hapus hambatan lama saat menghitung ulang grid. | `test_fence_nav.gd` menguji kedua sumbu, tiga segmen, rute diagonal, tujuan terkepung dan pembongkaran. |

Pada akhir ronde kedua, grid 2 unit masih bisa menutup celah sempit. Bangunan lain memakai radius.
Saat itu pagar masih dua sumbu. Uji lagi di HP untuk sentuhan fisik, inset sistem,
teks kecil pada Kuasa dan Bangun, serta perubahan sudut dekat bangunan
bertumpuk. Durasi kabar berturut-turut dan angka kayu melayang masih terbuka.

## Ronde ketiga

Bandingkan `1139a79` dengan mode dua titik. Gambar 390×844 diambil
dengan Godot 4.8, Mobile Vulkan dan llvmpipe. Kamera dan simulasi
dikendalikan selama tangkapan. Rancangan sebelum perubahan hanya bisa
mendatar atau tegak. Gunakan titik tengah yang sama untuk membandingkan.

| Sebelum | Sesudah | Yang terlihat |
|---|---|---|
| [Bayangan](shots-uiux/ronde3/ghost-awal.png) | [Dua titik](shots-uiux/ronde3/ghost.png) dan [melebihi batas](shots-uiux/ronde3/invalid.png) | 3,76 m pada 29° memakai 4 kayu dan 60 menit. Pada 6,41 m, Pasang terkunci. Tudung sedikit menutupi bagian bawah rel. |
| [Mendatar](shots-uiux/ronde3/hasil-awal.png) | [Diagonal](shots-uiux/ronde3/hasil.png) | Tiang tegak dan rel mengikuti lereng. |
| [Memutar](shots-uiux/ronde3/celah-awal.png) | [Di celah](shots-uiux/ronde3/celah.png) dan [sesudah lewat](shots-uiux/ronde3/lewat.png) | Tujuan dari (1, 7) ke (1, 13). Pada z=10, celah 1,2 m kini dilalui di x=1. Sebelumnya warga memutar ke x=6. |
| [Kuasa](shots-uiux/ronde3/kuasa-awal.png) dan [Bangun](shots-uiux/ronde3/bangun-awal.png) | [Kuasa](shots-uiux/ronde3/kuasa.png) dan [Bangun](shots-uiux/ronde3/bangun.png) | Kartu lebih tinggi memberi ruang untuk uraian dan biaya. Kuasa menutupi kaki pemain. |

Ulangi `test_diagonal.gd` untuk dua ketukan, seret, batal, biaya,
pemeriksaan ulang, collider dan save. Vektor opsional `fence_dx` dan
`fence_dz` menghubungkan ujung pagar di skema 10. Jika vektor tidak
ada, gunakan `fence_vertical` seperti sebelumnya.

`test_fence_nav.gd` menyapu 180 arah, menguji belokan ke celah di sela
kolom grid dan jalan keluar dari sudut diagonal. Grid berjarak 0,5 m.
Rute langsung dan satu celah di antara dua pagar diperiksa terhadap
geometri aslinya. Rangkaian beberapa celah rapat masih bisa mengharuskan
jalan memutar. Struktur selain pagar masih memakai radius.

`test_camera_mobile.gd` memeriksa kenaikan bertahap di dua titik Desa B.
Jarak kamera masih dipangkas segera bila terhalang. Ulangi pada perangkat
untuk menilai gerakan, keterbacaan, inset, sentuhan dan beban GPU.

## Ronde keempat

Pada `d8c2025`, sentuhan ketiga memindahkan ujung kedua. Untuk membuat
siku pemain harus memasang, membuka katalog lagi dan membidik tiang kecil.
Rangkaian mengikuti [Rail planner Factorio](https://wiki.factorio.com/Rail_planner)
untuk meneruskan dari ujung terakhir dan [Autorail OpenTTD](https://wiki.openttd.org/en/Manual/Building%20tracks)
untuk memperlihatkan arah selama seretan. Di layar sentuh, angkat jari
untuk melihat garis tanpa membayar. Ketuk **+ Ruas** untuk menyimpan belokan.

Uji 390×844 di Linux, Godot 4.8 Mobile dengan llvmpipe. Periksa urutan ini
dari Bangun → Pagar → 2 titik dengan 12 kayu dan lelah 0.

| Langkah | Hasil yang terlihat |
|---|---|
| Buat ruas 2,27 m lalu kunci. | Warna berubah dari hijau kebiruan ke emas. Cincin tetap di titik lanjut. Total tetap 4 kayu dan 60 menit. |
| Tarik balik ke tiang pertama. | Ruas merah, teks menyebut ruas 2 dan 1, Pasang nonaktif. |
| Belok 1,88 m lalu 1,66 m. | Total 8 kayu, 120 menit dan lelah +24. Urung kembali ke dua ruas seharga 6 kayu. |
| Masuk Jeda lalu lanjut. | Pengaturan terjangkau. Rencana dan biaya bertahan. |
| Pasang tiga ruas. | Progres menggantikan petunjuk. Tombol Batal tetap terbuka. Saat selesai, tas berisi 4 kayu dan titik lanjut ada di tiang terakhir. |
| Seret lagi lalu urungkan. | Hanya draf baru hilang. Selesai menutup Bangun. |

Pratinjau mengambil hasil validasi HUD 4 Hz saat diam. Seret setelah
belokan pertama memeriksa paling cepat setiap 34 ms. Lepas, konfirmasi
dan akhir kerja memeriksa langsung. Satu pemasangan memperbarui grid
sekali. Batas empat ruas membatasi kerja validasi dan waktu simulasi yang
dimajukan sekaligus. Uji `test_fence_run.gd` untuk biaya, geometri dan
save, `test_diagonal.gd` untuk sentuhan dan pembatalan saat kerja.
Teks status lama di kiri atas masih kecil. Verifikasi keterbacaan,
sentuhan, inset dan waktu frame di Android fisik masih terbuka.

## Ronde kelima

Pada 390×844, kotak lama menyamarkan arah rumah. Orang yang berdiri
di tapak dan lereng curam masih bisa lolos. Cincin besar mengelilingi
rumah tanpa menunjukkan sisi yang dituju warga.

- **Bangun → Rumah** menampilkan model hijau kebiruan, batas tapak
  dan panah depan. Coba **Putar 90°** empat kali. Sudut di judul dan
  arah panah kembali ke awal. Saat katalog berganti ke konfirmasi,
  bingkai memberi ruang untuk puncak menara di bawah jam.
- Seret ke bengkel, ke pemain atau ke lereng. Warna merah lebih
  transparan agar penghalang terlihat. Alasan, biaya dan stok tetap
  terbaca, **Pasang** terkunci. Coba lagi dengan 3 kayu untuk melihat
  kekurangan 9 kayu. Batal lalu pilih kembali dengan 12 kayu.
- Pilih rumah saat warga pulang. Cincin emas ada di ambang. Jika
  tertutup tembok, cincin merah tetap terlihat di atas penghalang.
  Pilih warga untuk membaca **Akses tertutup** saat ia dialihkan.
  Saat hanya rute yang buntu, ambang bisa tetap kosong dan berwarna emas.

Pratinjau saat diam memakai siklus HUD 4 Hz. Selama seret, hanya aksi
terpilih yang diperiksa setiap 34 ms atau lebih. Angkat jari untuk
pemeriksaan langsung. Uji sentuhan, biaya dan save di `test_placement.gd`.
Uji keempat arah, dua desa, tembok dan pagar tertutup di `test_access.gd`.
Hasil pengamatan di Linux dengan renderer Mobile belum mengukur kinerja
atau keterbacaan pada ponsel Android fisik.
