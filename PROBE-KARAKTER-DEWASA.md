# Probe karakter dewasa stylized

Branch `lane/e-karakter-dewasa` dari `9f76f31` · 23 Desember 2026

**Layak dilanjutkan untuk view karakter. Usia belum terbaca di view dewa.**
Di alun-alun, tungkai yang lebih panjang, bahu lebih lebar dari kepala
dan garis pinggang yang lebih tinggi memberi kesan dewasa. Wajah masih
terasa muda, terutama pada pemain bertudung. Warna cat, sepatu, alas bundar
dan bentuk pahatan masih cocok dengan rumah dan sumur.

Di view dewa, lihat sumur di desa sebelah kiri. Orang hanya setinggi
beberapa piksel. Caping, tudung dan warna baju lebih mudah ditemukan pada
chibi. Pada malam hari di kedua versi, lampu dan atap lebih menonjol
daripada warga. Saya tidak akan mengandalkan proporsi tubuh untuk
menyampaikan usia atau profesi pada zoom ini.

## Perbandingan

Setiap PNG memuat dua frame asli 1280 × 720, chibi di kiri dan dewasa
di kanan. Label berada di luar frame. Klik gambar untuk memeriksa detail.

| Adegan | Pagi, 08.00 | Malam, 21.00 |
|---|---|---|
| Alun-alun A, view karakter | [Pagi](shots-karakter-dewasa/karakter-pagi.png) | [Malam](shots-karakter-dewasa/karakter-malam.png) |
| Pulau, view dewa | [Pagi](shots-karakter-dewasa/dewa-pagi.png) | [Malam](shots-karakter-dewasa/dewa-malam.png) |
| Pintu rumah A7 | [Pagi](shots-karakter-dewasa/pintu-pagi.png) | [Malam](shots-karakter-dewasa/pintu-malam.png) |

![Pendeta, petani, pemain, penjaga lumbung dan pedagang di alun-alun](shots-karakter-dewasa/karakter-pagi.png)

![Pemain di sebelah tangga rumah A7](shots-karakter-dewasa/pintu-pagi.png)

**Skala.** Dalam satuan lokal, dari sol ke puncak kepala tanpa aksesori
tingginya 1,50 + 0,37 × 0,48 − 0,086 ≈ 1,59. Dagu ke puncak kepala
0,718 × 0,48 ≈ 0,345. Rasionya **4,62 kepala**, dari sekitar 2,48 pada
chibi. Dengan tudung dan manik, figur dewasa sekitar 1,73 dari sol.
Daun pintu A7 setinggi 1,79 × 1,0647 ≈ 1,91 di tengah lengkung.
Masih ada ruang di atas tudung. Pemain berdiri di samping tangga, lebih
dekat ke kamera daripada pintu. Perbandingan ukuran memakai geometri
karena perspektif dan tinggi ambang memengaruhi jumlah piksel.

## Pose dan pemeriksaan visual

Saya membuka keenam pasangan dan ketiga gambar pose berikut. Pada gambar
akhir kepala tersambung, kaki menapak saat berdiri dan tangan terlihat
di luar badan. Tidak terlihat anggota badan menembus pakaian atau tanah.
Gerak menghindar awalnya membuat tangan masuk ke torso. Saat hantaman
kapak, sepatu juga turun melewati alas. Builder kini mengarahkan kedua
tangan ke depan dan mengoreksi tinggi kaki dari kemiringan sol.

| Bukti tambahan khusus dewasa | Dari kiri ke kanan |
|---|---|
| [Kerja](shots-karakter-dewasa/kerja.png) | Petani menabur, penjaga menghitung, kapak menghantam, pedagang menawarkan, tukang kayu bekerja |
| [Langkah](shots-karakter-dewasa/langkah.png) | Langkah petani, suap, angkat kapak, dekap, menghindar |
| [Sapa](shots-karakter-dewasa/sapa.png) | Mangkuk di tangan, sapa, awal ayunan, lompatan pesta, tidur |

Pemeriksaan tambahan dengan skrip sementara mengambil 120 fase per siklus
untuk jalan penuh, kapak, palu dan sekop. Pada 480 sampel, titik terendah
kedua sepatu ada di y 0,073–0,086 terhadap puncak alas 0,087. Ada sedikit
irisan sol dengan alas saat sepatu miring. Koreksi memakai pendekatan
ujung dan tumit, tanpa sendi lutut atau pergelangan. Gambar diam belum
membuktikan seluruh transisi bebas geser atau benturan.

## Cara ukur dan biaya gambar

Satu-satunya file kode yang berubah adalah
[`godot-diorama/scripts/character_factory.gd`](godot-diorama/scripts/character_factory.gd).
`ADULT := true` memilih varian probe untuk pemain dan warga. Ubah ke
`false` dan jalankan ulang untuk chibi. Keduanya berpakaian penuh.
Urutan acak, delapan sendi, warna identitas dan penanda profesi tetap.
Penyesuaian busana memakai transform skin supaya mata, alat, lampu dan
aksesori tetap mengikuti induknya.

- Godot 4.8 stable 6b1d9928d, Vulkan Mobile, llvmpipe LLVM 19.1.7,
  Xvfb, 1280 × 720, langkah waktu tetap 60 Hz. Setiap run memuat
  `main.tscn` dengan data baru dan `seed(123)`, satu pemain dan 24 NPC.
- Skrip pengambilan sementara membekukan proses permainan, menyembunyikan
  HUD dan menata lima figur di alun-alun. Enam NPC latar dipindah keluar
  bingkai dekat agar tidak menumpuk di lapak. Posisi dan arah sama pada
  kedua run. Hanya preset cahaya yang berganti antara pagi dan malam.
  Ini adegan untuk membandingkan bentuk, bukan rekaman jadwal warga.
- Yaw −0,74 rad, preset karakter dengan tambahan pitch −0,04 rad dan
  preset dewa standar. Detail pintu memakai titik kamera lokal rumah A7
  (−0,06, 1,74, 5,76) menghadap (−0,06, 1,07, 1,68), pemain di x 0,48
  dan z 2,40 lokal pada tinggi tanah. Transform kamera di log cocok untuk
  keenam pasangan. Isi RGB tiap panel cocok dengan frame sumber.
- Dua frame pemanasan, lalu empat sampel sesudah `frame_post_draw`
  per kondisi. Keempatnya identik dalam tiap kondisi. Draw call dan
  primitive berasal dari `Performance`, node dari `SceneTree.get_node_count()`.
  Angka berlaku untuk seluruh adegan yang ditata ini.

| Adegan | Draw call chibi → dewasa | Node chibi → dewasa | Primitive chibi → dewasa |
|---|---:|---:|---:|
| Karakter pagi | 130 → 130 | 706 → 706 | 430166 → 434606 |
| Karakter malam | 113 → 113 | 706 → 706 | 394720 → 398296 |
| Dewa pagi | 295 → 295 | 706 → 706 | 732986 → 741578 |
| Dewa malam | 295 → 295 | 706 → 706 | 732986 → 741578 |
| Pintu pagi | 63 → 63 | 706 → 706 | 293878 → 294686 |
| Pintu malam | 45 → 45 | 706 → 706 | 267142 → 267950 |

Draw call dan jumlah node tetap. Kenaikan primitive terbesar di view dewa
sekitar 1,17%. Biaya CPU koreksi pose dan waktu GPU perangkat belum diukur.

## Perkiraan redesign penuh

Saya memperkirakan **3 lane, 5–8 hari-orang** untuk mempertahankan gaya
sendi kayu kaku dan delapan profesi. Estimasi ini belum mencakup rig baru.

| Lane | File utama di godot-diorama | Pekerjaan dan risiko |
|---|---|---|
| Figur dan busana, 2–3 hari | `scripts/character_factory.gd`, `scripts/wardrobe.gd` | Tetapkan ukuran per sendi, bentuk ulang kerah dan rambut, perbesar ciri topi yang hilang di jarak jauh. Periksa rentang skala warga dan tinggi pintu terkecil. |
| Gerak dan pegangan, 2–3 hari | `scripts/npc.gd`, `scripts/player.gd`, `scripts/hand_props.gd` | Sesuaikan pose pada sumbernya, periksa tangan terhadap keranjang dan mangkuk, jangkauan alat, fase kontak, pergantian gestur, langkah di lereng dan pose terbaring. |
| Regresi dan ukur, 1–2 hari | `tests/test_figurines.gd`, `tests/test_models.gd`, `tests/capture_views.gd`, `tests/profile_lane_e.gd` | Otomatiskan batas sol dan jangkauan, ulangi matriks profesi, jam dan zoom serta ukur biaya pada perangkat sasaran. |

## Tes headless

**31 suite, 1.451 check lulus, 0 gagal.** Dari `godot-diorama`, jalankan
`godot --headless -s tests/test_nama.gd` untuk setiap `test_*.gd` dengan
`XDG_DATA_HOME` sementara terpisah. Semua skrip tes keluar dengan kode 0
dan log bersih dari error. Hitungan mengikuti ringkasan tiap suite,
kecuali `test_input` yang memakai baris PASS dan penanda ALL TESTS PASS.
Pengulangan dan pengukuran sol di atas tidak menambah total.

| Suite | Lulus | Suite | Lulus |
|---|---:|---|---:|
| `test_action_sheet` | 11 | `test_modes_0100` | 23 |
| `test_apprentice` | 41 | `test_paket_a` | 104 |
| `test_architecture` | 23 | `test_paket_b` | 32 |
| `test_audit_0130` | 58 | `test_pohon_crash` | 8 |
| `test_dialogue` | 60 | `test_promise_ui` | 30 |
| `test_festival` | 42 | `test_promises` | 61 |
| `test_figurines` | 33 | `test_resume` | 106 |
| `test_followers` | 51 | `test_settings_0102` | 10 |
| `test_grid_work` | 47 | `test_sim` | 177 |
| `test_input` | 58 | `test_succession` | 28 |
| `test_jatah` | 56 | `test_trade` | 47 |
| `test_landscape` | 8 | `test_ui_090` | 85 |
| `test_market` | 57 | `test_ux_0111` | 11 |
| `test_market_stalls` | 25 | `test_workplaces` | 75 |
| `test_market_ui` | 23 | `test_world_pick` | 29 |
| `test_models` | 32 | | |
