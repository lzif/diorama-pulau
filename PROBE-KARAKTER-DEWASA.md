# Probe karakter dewasa stylized

Branch `lane/e-karakter-dewasa`

## Koreksi scope dari `a6e78e5` · 23 Desember 2026

Kedua figur dewasa kini punya empat state pakaian. Probe sebelumnya hanya
menampilkan cowok dengan badan polos dan tunik yang naik sampai pinggang.
Pada koreksi ini, **tersingkap membuka dada dan kelamin**. Gambar berikut
memakai kamera, cahaya pagi dan pose berdiri yang sama di alun-alun A.

![Cewek di atas dan cowok di bawah, dari kiri penuh, tersingkap, kain lilit dan nude](shots-karakter-dewasa/cewek-cowok-8-figur-karakter-pagi.png)

| Figur | Pakaian penuh | Outfit tersingkap | Kain lilit | Nude |
|---|---|---|---|---|
| Cewek, ID 4 | [Penuh](shots-karakter-dewasa/cewek-penuh-karakter-pagi.png) | [Tersingkap](shots-karakter-dewasa/cewek-tersingkap-karakter-pagi.png) | [Kain lilit](shots-karakter-dewasa/cewek-kain-lilit-karakter-pagi.png) | [Nude](shots-karakter-dewasa/cewek-nude-karakter-pagi.png) |
| Cowok, ID 9 | [Penuh](shots-karakter-dewasa/cowok-penuh-karakter-pagi.png) | [Tersingkap](shots-karakter-dewasa/cowok-tersingkap-karakter-pagi.png) | [Kain lilit](shots-karakter-dewasa/cowok-kain-lilit-karakter-pagi.png) | [Nude](shots-karakter-dewasa/cowok-nude-karakter-pagi.png) |

### Pemeriksaan visual

Saya membuka kedelapan PNG akhir dan gambar gabungan. Pada jarak ini
kedua figur terbaca dewasa dari tungkai yang panjang, rahang dan mata
yang lebih sempit. Tinggi sol ke ubun-ubun tanpa rambut dan aksesori
adalah 1,30 + 0,18 + 0,37 × 0,375 − 0,086 = 1,53275 satuan. Tinggi
dagu ke ubun-ubun 0,718 × 0,375 = 0,26925. Hasilnya **5,69 kepala**
untuk keduanya. Pahatan dan warna tetap bergaya anime/clay.

- **Cewek** berambut panjang hingga dada, dengan bahu lebih sempit,
  payudara berputing, pinggang mengecil dan pinggul melebar. Dua lipatan
  dan garis tengah vulva terlihat pada tersingkap dan nude.
- **Cowok** berbahu lebih lebar dengan dada rata dan kedua puting terlihat
  saat dada terbuka. Penis serta kedua testis terlihat pada tersingkap dan
  nude. Kumis dan janggut pendek mengikuti gaya wajah ID 9.
- **FULL** menutup dada dan panggul. **LIFTED** menaikkan tunik dan
  selendang di atas dada serta menurunkan celana ke paha. Lengan, sepatu
  dan aksesori tetap terlihat. **WRAP** hanya menutup panggul dengan
  kain bersimpul sehingga dada dan puting tetap terlihat. **NUDE**
  melepas seluruh pakaian dan aksesori. Detail anatomi dibuat langsung
  dalam mesh figur.

Pada render awal, rambut menembus selendang dan sisi celana muncul
di tunik cewek. Setelah penyesuaian, kedua masalah itu tidak terlihat
lagi di delapan frame ini. Sambungan kaku paha dan panggul masih tampak,
terutama pada nude. Bunga di tepi bawah kiri menutupi sedikit pinggir
alas. Seluruh tubuh masuk bingkai.

### Cara reproduksi

Simulasi belum menyimpan jenis kelamin. Untuk probe, factory memakai
ID genap untuk cewek dan ganjil untuk cowok. Pilihan ini stabil saat
berganti profesi dan tidak mengubah RNG atau format save. Pada pemain,
gunakan `player.set_face_identity(4)` atau `player.set_face_identity(9)`,
lalu `player.set_outfit(Factory.Outfit.LIFTED)` misalnya. FULL tetap
bawaan saat berganti identitas. Mode chibi tetap hanya menerima FULL.

Dari `godot-diorama` dengan Godot 4.8 stable dan Xvfb, jalankan

```sh
XDG_DATA_HOME="$(mktemp -d)" xvfb-run -a godot --rendering-method mobile \
  --rendering-driver vulkan --resolution 720x960 --audio-driver Dummy \
  --fixed-fps 60 -s tests/capture_outfits.gd -- "$PWD/../shots-karakter-dewasa" duo
```

Mode `duo` di [skrip capture](godot-diorama/tests/capture_outfits.gd)
memuat `main.tscn` dengan seed 123, membekukan simulasi, menyembunyikan
HUD dan NPC, lalu memakai preset karakter pagi 08.00, FOV 30° dan jarak
horizontal 3,78. Setiap frame diambil setelah empat kali
`frame_post_draw`. Pemeriksaan piksel memastikan semua panel gabungan
2880 × 1920 identik dengan delapan PNG sumber 720 × 960.

### Biaya tambahan redesign

Perkiraan tambahan **3–5 hari-orang** di atas estimasi empat state
7–11 hari-orang, sehingga total **10–16 hari-orang** untuk mematangkan
kedua figur pada rig delapan sendi saat ini. Angka tersebut memperkirakan waktu
untuk pekerjaan lanjutan.

| Pekerjaan tambahan | Hari-orang |
|---|---:|
| Rapikan pertemuan bahu, panggul, paha dan detail anatomi kedua siluet dalam gerak | 1–1,5 |
| Sesuaikan rambut panjang, topi, celemek, tas dan lipatan untuk dua bentuk tubuh di delapan profesi | 1–2 |
| Periksa pose, pergantian pakaian, sudut kamera dan biaya render pada perangkat sasaran | 1–1,5 |

Jumlah segitiga mesh pemain per state di luar alat dan lampu diukur
langsung dari indeks mesh. Render Vulkan Mobile di llvmpipe menghasilkan
706 node untuk setiap frame dan 46 draw call untuk penuh dan tersingkap,
44 untuk kain lilit dan nude. Hitungan draw call mencakup seluruh adegan.

| Figur | Penuh | Tersingkap | Kain lilit | Nude |
|---|---:|---:|---:|---:|
| Cewek | 3.734 | 4.656 | 3.900 | 3.658 |
| Cowok | 4.030 | 4.744 | 3.774 | 3.652 |

### Pengujian dan batas koreksi

**32 suite headless, 2.540 pemeriksaan lulus, 0 gagal**, termasuk 1.089
di `test_outfits`. Setiap suite memakai `XDG_DATA_HOME` tersendiri dan
`godot --headless -s tests/test_nama.gd`. Proses pembungkus berhenti saat
`test_sim` berjalan. Saya menjalankan ulang `test_sim` dan melanjutkan
enam suite terakhir secara terpisah. Semua kode keluar terverifikasi 0.
Sesudah perbaikan rambut NPC di bawah, saya mengulang `test_outfits`,
`test_figurines`, `test_models`, `test_succession` dan `test_input`.
Total memakai hasil terakhir setiap suite, tanpa menghitung ulang tes
yang sama. Pada salinan sementara dengan `ADULT := false`, tes pakaian
dan figur juga lulus (1 dan 33 pemeriksaan, di luar total).

[Uji pakaian](godot-diorama/tests/test_outfits.gd) mencakup pemain awal,
kedua ID gambar dan delapan profesi per varian uji. Tes mengukur rasio
kepala pada mesh, membandingkan vertex dada dan panggul antarpakaian,
serta memeriksa satu surface, batas 5.000 segitiga, pose, identitas,
alat, RNG dan pergantian profesi. Percobaan awal menghasilkan 5.102
segitiga pada pemain awal tersingkap. Sesudah penyederhanaan geometri
jumlahnya 4.588, tanpa menaikkan batas tes.

Pemeriksaan 432 kombinasi (dua figur, enam gaya rambut, pemain atau
delapan profesi, empat state) menemukan tiga varian penjaga lumbung
tersingkap dengan 5.026 segitiga. Topi kini melewatkan ikal pendek saat
rambut panjang sudah terpasang. Maksimum akhir 4.744 segitiga.

Skrip sementara juga mengukur titik terendah pasangan kaki selama
120 fase jalan, kapak, palu dan sekop untuk delapan kombinasi, total
3.840 sampel. Dengan sepatu hasilnya y 0,073–0,086, tanpa sepatu
0,082–0,086. Sol sedikit masuk ke alas yang puncaknya di y 0,087.

**Semua butir wajib koreksi dikerjakan.** Pemeriksaan visual ini
terbatas pada view karakter dekat pagi. Gambar malam dan view dewa di
arsip berasal dari versi lama. Belum ada pemeriksaan visual seluruh
transisi dan sudut, simulasi kain dan rambut, menu, persistensi pakaian
atau pengukuran di perangkat fisik. Pekerjaan tersebut di luar cakupan
probe dua figur dan delapan tampilan pagi.

---

## Arsip probe sebelum koreksi

Bagian berikut menyimpan gambar, angka dan pengamatan versi terdahulu.
Deskripsi badan polos, skala 4,62 kepala dan hasil tes lama hanya berlaku
untuk versi tersebut.

Basis probe awal `9f76f31` · 23 Desember 2026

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

## Empat state pakaian dewasa

Lanjutan dari `8a6b91d`. Urutan di gambar sama dengan baris tabel.
Keempat pemain memakai ID yang sama dan berdiri bersama dalam satu frame.

![Satu identitas dengan pakaian penuh, tersingkap, kain lilit dan nude](shots-karakter-dewasa/empat-state-berdampingan.png)

| State | Karakter 08.00 | Karakter 21.00 | Dewa 08.00 | Dewa 21.00 |
|---|---|---|---|---|
| Pakaian penuh | [Pagi](shots-karakter-dewasa/penuh-karakter-pagi.png) | [Malam](shots-karakter-dewasa/penuh-karakter-malam.png) | [Pagi](shots-karakter-dewasa/penuh-dewa-pagi.png) | [Malam](shots-karakter-dewasa/penuh-dewa-malam.png) |
| Outfit tersingkap | [Pagi](shots-karakter-dewasa/tersingkap-karakter-pagi.png) | [Malam](shots-karakter-dewasa/tersingkap-karakter-malam.png) | [Pagi](shots-karakter-dewasa/tersingkap-dewa-pagi.png) | [Malam](shots-karakter-dewasa/tersingkap-dewa-malam.png) |
| Kain lilit | [Pagi](shots-karakter-dewasa/kain-lilit-karakter-pagi.png) | [Malam](shots-karakter-dewasa/kain-lilit-karakter-malam.png) | [Pagi](shots-karakter-dewasa/kain-lilit-dewa-pagi.png) | [Malam](shots-karakter-dewasa/kain-lilit-dewa-malam.png) |
| Nude | [Pagi](shots-karakter-dewasa/nude-karakter-pagi.png) | [Malam](shots-karakter-dewasa/nude-karakter-malam.png) | [Pagi](shots-karakter-dewasa/nude-dewa-pagi.png) | [Malam](shots-karakter-dewasa/nude-dewa-malam.png) |

- **FULL** adalah bawaan. Tunik, selendang, sepatu, penutup kepala dan perlengkapan mengikuti probe awal.
- **LIFTED** menggulung tepi tunik ke atas pinggang. Celemek dan mantel profesi dilepas agar lipatan terbaca. Tudung atau topi, selendang, lengan baju, sabuk, celana dan sepatu tetap.
- **WRAP** memakai kain pendek, simpul dan lis dengan warna tunik serta aksen masing-masing. Rambut dan kaki terlihat.
- **NUDE** melepas seluruh busana. Tubuh berupa pahatan clay polos tanpa detail anatomi eksplisit. Alat aksi tetap mengikuti tangan. Tas dan lampu pemain hanya muncul pada FULL dan LIFTED.

### Cara mengganti dan mereproduksi

Panggil pada instance pemain atau warga setelah figur dibuat, misalnya
`npc.set_outfit(Factory.Outfit.WRAP)` dengan `Factory` merujuk ke
[`character_factory.gd`](godot-diorama/scripts/character_factory.gd).
Pilihan berlaku sendiri-sendiri. State di luar rentang ditolak dan
pengulangan state yang sama tidak membuat mesh baru. Chibi hanya menerima FULL.

Factory mengikat hasil undian warna, gaya rambut, profesi dan ID saat
figur dibuat. Setiap perubahan membangun satu `ArrayMesh` baru pada
`MeshInstance3D` yang sama. Delapan sendi, `Skin`, pivot, ekspresi dan
pose tidak direset. Pergantian profesi tetap memakai mekanisme lama yang
membuat ulang figur, dengan pilihan pakaian dipertahankan untuk ID yang sama.
Pergantian identitas memulai figur baru dengan pakaian penuh.

Jalankan dari `godot-diorama` dengan Godot 4.8. Pada mesin tanpa layar
gunakan Xvfb seperti di bawah.

```sh
XDG_DATA_HOME="$(mktemp -d)" xvfb-run -a godot --rendering-method mobile \
  --rendering-driver vulkan --resolution 1280x720 --audio-driver Dummy \
  --fixed-fps 60 -s tests/capture_outfits.gd -- "$PWD/../shots-karakter-dewasa"
```

[`capture_outfits.gd`](godot-diorama/tests/capture_outfits.gd) membekukan
simulasi dengan seed 123 dan mengganti pakaian satu pemain serta 24 NPC
pada 16 frame pembanding. Lima figur di depan sumur A memakai pose probe
awal, termasuk gestur sapa. Alas diletakkan di permukaan ubin (+0,063).
Kamera dekat berada 4,85 satuan dari pemain secara horizontal pada tinggi
2,90 relatif terhadap kaki alas, yaw −0,74 rad. View dewa memakai preset
pulau. Frame ke-17 memakai empat salinan pemain pada jarak kamera 2,95.

### Biaya gambar empat state

Angka per sel menunjukkan draw call / primitive seluruh adegan pada
frame keempat setelah pergantian. Jumlah node tetap 706 di ke-16 kondisi.
View dewa pagi dan malam menghasilkan hitungan yang sama. Biaya membangun
ulang mesh saat berpindah state belum diukur pada perangkat sasaran.

| State | Karakter pagi | Karakter malam | Dewa |
|---|---:|---:|---:|
| Penuh | 114 / 383768 | 91 / 336084 | 295 / 741578 |
| Tersingkap | 114 / 382204 | 91 / 335348 | 295 / 736234 |
| Kain lilit | 112 / 379464 | 89 / 332948 | 293 / 730934 |
| Nude | 112 / 372156 | 89 / 328076 | 293 / 710634 |

### Keterbacaan dan batas probe

Pada versi ini saya membuka dan memeriksa 17 PNG akhir.
Setelah koreksi tinggi alas, bahu, lis tunik dan simpul, saya tidak melihat
bagian tubuh terputus atau menembus pakaian pada gambar tersebut. Pada
pemeriksaan tambahan dari samping dan belakang, simpul tetap menempel saat
melangkah dan mengayun kapak. Skrip sementara mengukur 120 fase untuk jalan,
kapak, palu dan sekop per state, total 1.920 sampel. Titik terendah pasangan
kaki berada di y 0,073–0,086 dengan sepatu dan 0,082–0,086 tanpa sepatu.
Seperti pada probe awal, sol sedikit masuk ke alas pada sebagian fase.

Di kamera dekat, lis terangkat dan bidang kulit di atas sabuk membedakan
dua state pertama. Pada malam hari bagian depan pemain lebih gelap daripada
pedagang di kanan. Di view dewa, cari sumur di desa kiri. Hilangnya topi
lebih mudah dikenali daripada perbedaan pakaian penuh dan tersingkap.
Ukuran figur di zoom ini tidak cukup untuk menilai usia atau memastikan
keempat state secara andal.

Keempat state tersedia lewat kode pada figur aktif. Probe ini tidak
menambahkan menu atau penyimpanan state lintas sesi karena permintaan
berfokus pada figur dan perbandingan visual. Pergantian berlangsung seketika.
Pemeriksaan pose diam dan beberapa fase gerak belum mencakup setiap
kemungkinan benturan saat beranimasi.

## Perbandingan awal pada `8a6b91d`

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

Pada probe awal `8a6b91d`, satu-satunya file kode yang berubah adalah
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

### Tambahan biaya redesign untuk state pakaian

Estimasi tambahan **2–3 hari-orang**, sehingga total redesign dengan
empat state menjadi **7–11 hari-orang**. Ini perkiraan untuk mematangkan
probe pada rig sekarang, di luar pembuatan rig baru.

| Pekerjaan tambahan | Hari-orang |
|---|---:|
| Sesuaikan lipatan, simpul, rambut dan aksesori untuk delapan profesi pada rentang ukuran warga | 1–1,5 |
| Uji gerak, pergantian saat membawa alat, identitas dan jabatan pada seluruh varian | 0,5–1 |
| Ukur jeda saat mengganti banyak mesh sekaligus dan periksa matriks gambar pada perangkat sasaran | 0,5 |

## Tes headless

**32 suite, 1.650 check lulus, 0 gagal.** Termasuk 199 pemeriksaan baru
di [`test_outfits.gd`](godot-diorama/tests/test_outfits.gd) untuk pemain
saat memakai kapak dan delapan profesi saat berjalan. Tes memeriksa
perubahan mesh, wajah, rig, pose, RNG warga, lampu, alat, kemandirian antar
figur, input tidak valid, pergantian profesi dan pemulihan mesh awal.

Dari `godot-diorama`, jalankan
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
| `test_models` | 32 | `test_outfits` | 199 |
