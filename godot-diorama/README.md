# Diorama Pulau — Godot 4 Android

## Android Tes 0.30.0 · Code 53

**Pembaruan dari v0.21.0 sampai v0.29.0** bisa dipasang langsung. Pengguna v0.20.0
perlu membaca [batas migrasi progres](#pembaruan-apk-tes-dan-progres)
sebelum memasang.

APK **Diorama Tes** memakai paket terpisah `id.luki.dioramapulau.poles`.
Pilih **Studio dan Plaza** untuk membuka creator. Di **Gaya**, pilih Naia
atau Kirana. Di **Busana**, pilih Lengkap, Pakaian dalam atau Telanjang.
Simpan ke slot 001 sebelum mencoba **Pulau dengan karakter slot 001**.
Tombol Kembali Android membuka pemilih mode. **Pulau** memakai pemain
bawaan. Kedua mode pulau berbagi save di dalam paket tes.

Buka **Jeda → Kisah** untuk melihat penerima Janji Seporsi, batas waktu
dan bekal di tas. Selama panduan aktif, Jejak di pulau juga menunjukkan
langkah yang tercatat dan saran berikutnya. Geser isi buku untuk membaca
lebih jauh. Tombol bawah berpindah ke **Kronik** (terbaru di atas),
**Gelar** (milik tokoh sekarang dan syarat berikutnya) atau **Faksi**.
Gelar yang sudah didapat tetap terbuka saat reputasi turun. Gelar berikutnya
dipilih dari perbandingan nilai sekarang terhadap ambang tiap gelar.

**Kisah** menampilkan warga terdekat yang belum disapa hari ini. Pencatatan
percakapan dimulai di 0.26.0. **Kronik** memuat stok dan kebutuhan kedua
desa, kondisi bengkel, pompa serta penerima mangkuk pertama jika ada.

Di **Faksi → Denganmu**, cek siapa yang bisa diajak ikut dan siapa yang
mengingat bantuanmu. Beri Pangan atau Beri Kayu memberi kesan +2 pada
penerima dan +0,8 pada saksi dalam 10 m. Melihat pemberian saja belum
cukup untuk ikut. Mengambil barang di depan saksi bisa membuat mereka
menolak ikut meski jumlah kesan masih positif. Buku menampilkan ingatan
terkuat beserta sumber dan harinya. Ingatan memudar setiap hari.

Sejak 0.28.0, jika mengambil barang, pilih **Beri Pangan** atau **Beri Kayu**
sesuai barang yang diambil pada pemiliknya. Untuk janji yang terlewat,
antar satu pangan. Janji aktif pada orang yang sama didahulukan. Satu
pemberian hanya mengganti satu kejadian. Setelah hari berganti, pilih
**Bicara** untuk berdamai dengan penerima dan masing-masing saksi yang
melihat pengambilan serta pengembalian. Lihat nama mereka di **Denganmu**.
Ingatan buruk berkurang separuh dan kejadian itu tidak lagi menghalangi
ajakan. Denda faksi tetap berlaku. Bantuan baru mungkin diperlukan karena
ingatan memudar. Riwayat Ambil sebelum 0.28.0 tidak menyimpan jenis
barang pada pemilik sehingga tetap mengikuti peluruhan lama.

Sejak 0.29.0, perdamaian dengan pemilik menghentikan penyebaran kabar
pengambilan itu. Selama pemilik masih hidup dan mengingat perdamaian,
pilih **Bicara** pada saksi yang absen atau pendengar rumor yang sama.
Mereka mencabut tuduhannya satu per satu. **Kisah** menunjukkan siapa
yang bisa diajak ikut. Janji yang ditepati memperpanjang kesempatan ini
selama penerima masih mengingat janji dan pemberian pada hari itu.

Di **Kronik**, ketuk **Rincian** untuk membaca setiap gelar ketika beberapa
gelar dicatat pada hari yang sama. **Ringkas** kembali ke rekap harian.
Saat krisis, lihat hasil kerja yang bisa diperoleh dengan alat saat ini,
jeda ladang dan hari ketika kepercayaan desa terancam turun lagi.

**Kisah** menunjukkan sisa waktu, jarak penerima, dan tempat membeli
pangan. Ketika desa krisis, cek selisih terhadap ambang 22 pangan di
**Kronik**. Bantu Kerja di ladang atau jual pangan ke lapak setempat.
Jumlah bantuan tidak menjamin pemulihan, stok desa yang menentukan.

Di **Sangga**, kedua tangan atas bertumpu di bahu. Coba sudut Penuh
dan Sisi atau seret adegan untuk melihat tumpuan dari arah lain.

**Antarwarga** memperlihatkan panutan, keluarga, perawatan serta bantuan
balik saat kumpul sore. **Reputasi** menampilkan jumlah anggota dan empat
nilai per faksi untuk tokohmu. Perubahan terakhir dari interaksi seperti
Bicara, Beri dan Ambil dicatat mulai 0.27.0. Bonus menepati janji dan
pemberian tampil sebagai satu perubahan sejak 0.29.0. Aksi tanpa catatan sebab menghapus keterangan lama
ketika mengubah nilai.

[Perbandingan visual dan tangkapan mode](../shots-poles/) direkam di
Godot Mobile Linux. Di panel berlabel, gambar kiri berasal dari `ee09821`,
kanan dari hasil poles. Detail [gelang](../shots-poles/naia-Cuff0.png)
dan [jam](../shots-poles/naia-Watch180.png) membandingkan pergelangan
Naia sebelum dan sesudah koreksi akhir, dari kiri ke kanan.
Panel badan memakai kamera ortografis 22° dari depan dan pose
istirahat yang sama. Studio dan mode game memakai 960 × 432 piksel.
Beberapa panel menampilkan ketelanjangan karakter dewasa bergaya anime.

## Bermain

Sapa warga bercincin lewat **Bicara**. Ketuk **Lihat upah** untuk
membaca tawaran selama waktu berhenti. Periksa hasil, waktu dan
tenaga sebelum menyetujui **Bantu Kerja**. Upah masuk tas dan
tetap di sana sampai dipakai. **Makan** memakai 1 pangan dan 10 menit.
Saat lapar di atas 82 dekat alun-alun, **Makan di Lumbung** memakai
0,36 pangan desa jika persediaan di atas 1.

Panduan menyorot gerak dan kamera, sapaan dan upah, barter dan berbagi,
pembangunan dan kuasa, hubungan warga, lalu sejarah pulau. **Abaikan**
menyembunyikannya di dunia itu. **Jeda → Semua fitur** tersedia sejak
awal, termasuk **Sasaran** untuk membuka semua pilihan warga.
Pintasan di Jeda mengikuti kayu pertama, kebutuhan desa atau kunjungan
ke kuil, serta catatan pertama.

Save skema 10 tetap terbaca. Peti yang sudah ada tetap bisa dibongkar.
Pengikut memilih sendiri penerusnya. Pasar dua desa, pembagian ransum
pukul 12.45, Janji Seporsi dan pesta panen tetap berjalan.

### Janji Seporsi

Ketika tasmu kosong, dekati warga yang lapar dan tidak membawa pangan.
**Janji Seporsi** menawarkan satu bekal dalam enam jam game. Tahan 0,8
detik untuk mengucapkannya; janji memakai lima menit. Cari pangan lewat
kerja atau pasar, lalu gunakan **Beri Pangan** pada orang yang sama.
Nama, desa, dan jam tenggat tetap terlihat di bawah jam permainan.

Janji tidak memberi hadiah saat diucapkan. Menepatinya menambah hormat 1
di luar pemberian biasa dan meninggalkan ingatan baik. Mengingkarinya
mengurangi hormat dan sayang masing-masing 2; penerima mengingatnya.
Hasil masuk Kronik. Tidak berjanji sama sekali tidak dihukum.

- Satu janji aktif per wajah dan jeda 24 jam game sejak berjanji.
  Jika sudah membawa pangan, berikan langsung.
- Warga tetap makan dan bekerja. Sudah kenyang tidak membatalkan janji
  bekal. Menjual ke lumbung, merayu, atau memberi warga lain tidak melunasi.
- Tidur dan waktu catch-up tetap menghitung tenggat. Janji gugur tanpa
  denda jika penerima mati. Kematian pemain menutup janji wajah lama;
  wajah baru tidak mewarisi kewajiban atau reputasi itu.
- Simpanan naik ke skema 10. Save lama tetap terbaca, tanpa janji buatan.
  Janji NPC timbal balik dan pelacak lokasi penerima belum dibangun.

### Pasar Dua Desa

Ketuk tenda bergaris di desa A atau B. Di atas pilihan ada stok desa
dalam satuan utuh dan isi tasmu. Kedua lapak dalam satu desa berbagi
persediaan. Lapak jauh tetap bisa dilihat. Dekati lapak untuk barter.

- **Beli Pangan** menukar 1 kayu dari tas dengan 2 pangan. Desa menyimpan
  setidaknya 35 pangan dan menolak menjual selama krisis setempat.
- **Jual Pangan** menukar 2 pangan dari tas dengan 1 kayu. Saat stok
  kurang dari 35 atau desa sedang krisis, harganya menjadi 2 kayu.
  Desa menyimpan setidaknya 4 kayu. Panji gandum merah menandai lapak
  yang mampu membayar harga ganda. Ketuk panji atau tanya pedagang lewat
  **Bicara** untuk mencari peluang.
- Barter memakan 10 menit. Krisis berakhir ketika persediaan nyata
  mencapai 22 pangan lewat produksi, penjualan atau kiriman. Jika pembelianmu bisa
  menjatuhkan stok di bawah ambang pesta yang sedang disiapkan,
  kartu menampilkan peringatan dan meminta tahan. Stok terus berubah
  selama perjalanan. Pedagang menyebut harga saat ditanya.
- Saat hari berganti, desa dengan stok di atas 70 bisa mengirim 8 pangan
  ke desa dengan stok di bawah 35. Pembeli harus bisa membayar 4 kayu
  dan penjual harus punya tempat untuk semuanya. Pembeli boleh memakai
  kayu terakhir untuk kiriman ini. Bila stok penjual di atas 85 dan
  pembeli di bawah 25, gagal membayar memicu iri dan menurunkan
  kepercayaan pembeli 3 poin. Kronik mencatat kiriman yang mengangkat
  stok melewati batas genting 22 dan kiriman gagal saat genting.

### Kendali

Ketuk warga, pohon, bangunan atau makhluk untuk melihat pilihan yang sesuai.
Panel kanan menampilkan aksi cepat saat mendekati sasaran. Alasan
tertera pada tombol yang belum siap. Untuk tindakan bertanda **Tahan**,
tunggu 0,8 detik dan lepaskan di dalam tombol. Geser keluar untuk batal.

- **Jeda → Diri** untuk makan dan tidur. Buka **Bangun** untuk memilih
  rancangan, memeriksa bayangan dan menyetujui lokasi. **Kuasa** memuat
  tindakan yang memengaruhi warga, kuil, cuaca atau makhluk.
- **Jeda → Semua fitur → Kamera Dewa** untuk melihat pulau sampai ke
  pantai. Pada layar tegak tinggi, **Ke Karakter** ada di bawah **Jeda**.
  Saat menjelajah dekat dinding, kamera naik agar jalan tetap terlihat
  lalu turun lagi setelah bebas.
- **Jeda** memuat status, Diri, Pengaturan dan Semua fitur.
  Ukuran UI, suara, sensitivitas kamera dan tampilan FPS ada di Pengaturan.
  Waktu berjalan saat memilih lokasi pertama. Seret bayangan lalu ketuk
  **Pasang** untuk membangun di titik itu. Jeda tetap tersedia.
- Untuk rumah, gudang, menara, tembok, mesin uap, tambang dan alat,
  ketuk tanah atau seret lalu pilih **Putar 90°**. Panah menunjukkan sisi
  depan. Periksa sudut, isi tas, biaya dan lelah sebelum **Pasang**.
  Biru berarti siap. Jika merah, baca alasannya dan geser
  sampai seluruh tapak bebas. **Batal** kembali ke katalog tanpa biaya.
  Jika ada orang masuk sebelum kerja selesai, bahan dan waktu kerja tetap utuh.
- Pilih rumah untuk melihat cincin emas di depan pintu. Jika tembok
  menutup ambang, cincin menjadi merah dan muncul **Akses tertutup**.
  Warga mencari tempat di pelataran atau dekat pusat desa. Singkirkan
  penghalang agar mereka bisa kembali ke pintu.
- **Bangun → Jalan Setapak** memasang satu ruas di kisi 2 m untuk
  1 kayu, 10 menit dan lelah +8. Ketuk petak tetangga saat menempatkan
  salinan untuk menyambung, membelok atau membuat simpang. Di setapak
  buatanmu, kamu dan warga berjalan 50% lebih cepat. Warga menghitung
  waktu tempuh saat memilih rute. **Urungkan** dan **Ulangi** juga
  memulihkan sambungan dan kecepatan.
- **Jembatan** memerlukan 8 kayu, 75 menit dan lelah +8. Di pantai
  barat dermaga, hadap ke seberang ceruk lalu ketuk air. Putar dek
  6 m sampai kedua ujung menapak di darat. Pemain dan warga bisa
  menyeberang. Tunggu sampai dek kosong sebelum membongkar. Jika save
  lama sudah memakai lahan ceruk untuk bangunan, orang atau perubahan
  tanah, bentuk lahan dipertahankan. Jembatan juga bisa dipasang di
  atas air galian dengan dua tepi yang sesuai.
- **Lentera** memerlukan 3 kayu, 30 menit dan lelah +8. Pukul
  18.00–06.00, lampu menyala dan pertambahan lelah harian saat
  terjaga berkurang separuh dalam radius 4 m bagi pemain dan warga.
  Beberapa lentera tidak menggandakan manfaat ini.
- Untuk **Pagar**, pakai **Putar 90°** untuk segmen biasa atau **2 titik**
  untuk menarik pagar ke arah bebas. Ketuk awal lalu akhir, atau seret
  dari awal ke akhir. Kedua titik bisa menempel ke ujung pagar yang ada.
  Geser lagi untuk mengubah titik akhir. Sebelum memilih awal,
  **Sumbu** kembali ke pagar mendatar.
- Untuk membuat belokan, ketuk **+ Ruas**. Ruas yang terkunci menjadi
  emas. Ketuk atau seret ke ujung berikutnya. **Urung** menghapus satu
  ruas terakhir atau titik awal yang tersisa. **Batal** membuang draf
  dan kembali ke hasil terakhir atau katalog. Pagar yang sudah terpasang tetap ada.
- Cek panjang dan sudut ruas aktif, stok dan total sebelum **Pasang**.
  Hijau kebiruan menandai ujung aktif. Jika ada masalah, lihat alasan
  di bawah judul. Pasang terkunci sampai seluruh jalur sah.
  Tiap ruas 0,6–5,7 m, semua ujung dalam 7 m dari pemain.
  Setiap 1,9 m atau bagiannya memakai 2 kayu dan 30 menit. Pembulatan
  berlaku per ruas. Lelah bertambah 8 per ruas. Contoh dua ruas sepanjang
  3 m dan 1 m memakai 6 kayu, 90 menit dan lelah +16.
- Pasang hingga empat ruas sekaligus. Biaya baru berlaku setelah kerja
  selesai. Jika warga menghalangi satu ruas, seluruh draf tetap bisa
  diedit. Setelah berhasil, lanjutkan dari tiang terakhir, pilih
  **Awal baru** atau kembali bermain lewat **Selesai**. Setiap ruas
  tersimpan dan bisa dibongkar sendiri. Draf hanya berlaku selama sesi.
- Bayangan bangunan biru menandakan tapak valid. Merah menandakan
  penolakan. Baca alasannya di panel sebelum menggeser bangunan.
- Sesudah memasang pagar atau bangunan, menanam pohon, atau
  menyelesaikan **Hancurkan** (termasuk menebang), gunakan
  **Urungkan** (Ctrl+Z) atau **Ulangi** (Ctrl+Shift+Z atau Ctrl+Y).
  Satu langkah mencakup semua ruas dalam satu pemasangan, termasuk kayu,
  waktu, lelah dan akibatnya bagi warga. Waktu alami dijeda selama
  riwayat aktif. **Selesai** atau berjalan menutup riwayat. Batasnya
  delapan langkah per sesi. Tanam dan bongkar masing-masing membuka
  satu langkah tanpa Salin. Mengurungkan bongkar menarik kembali kayu
  yang didapat dan memulihkan bangunan serta dampaknya bagi warga.
  Langkah baru menghapus kesempatan mengulangi.
  Riwayat berakhir juga saat berganti hari, terjadi kematian, dunia
  berubah di luar aksi atau permainan dimuat ulang.
- **Bangun → Area** memilih bangunan katalog dan pagar sekaligus.
  Seret kotak di tanah atau ketuk dua sudut berseberangan. Sertakan
  pusat tiap bangunan dan titik tengah tiap ruas yang ingin dipilih.
  Periksa cincin emas dan jumlah objek. Seret ulang untuk mengganti area.
  Jalan, jembatan, pohon, kuil, pasar, sumur dan ladang tetap di tempat.
- **Salin** memakai biaya katalog untuk setiap bangunan dan ruas,
  termasuk aturan panjang pagar. Rumah desa disalin sebagai rumah pemain.
  **Pindah** hanya berlaku untuk milikmu dalam jangkauan 7 m, dengan
  biaya 0 kayu, 15 menit dan lelah +6 per objek. ID dan kondisi tetap.
  Jejak emas putus-putus menggantikan model asal selama pratinjau.
  Geser kelompok atau ketuk tujuan, lalu **Putar 90°** untuk memutar
  semua objek mengelilingi pusat susunan. Titik tujuan bangunan dan
  kedua ujung pagar harus dalam 7 m darimu. Biru berarti siap dipasang.
  Jika merah, baca alasannya. **Batal** mengembalikan pilihan area.
- **Hapus** menandai objek dengan silang merah. Dekati semua objek
  milikmu hingga paling jauh 4,5 m dari tepinya. Periksa total lalu
  tahan **Hapus** selama 0,8 detik. Setiap objek mengembalikan 1 kayu,
  memakan 15 menit dan menambah lelah 6. Semua aksi area diperiksa
  ulang saat kerja selesai. Satu kendala membatalkan seluruh transaksi.
  **Urungkan** dan **Ulangi** berlaku untuk satu kelompok penuh dengan
  batas riwayat yang sama. Untuk menyalin lagi, pilih ulang lewat **Area**.
- **Bangun → Salin peta** bisa dipakai tanpa riwayat. Ketuk sebuah
  bangunan dari katalog atau pagar yang sudah berdiri. Untuk pagar,
  ketuk ruas yang menyambung di ujung pilihan hingga empat ruas.
  Cincin emas menandai pilihan. **Ulang** mengosongkan pilihan.
  Tekan **Salin**, geser bayangan dan putar. Periksa total sebelum
  **Pasang**. Satu ruas terhalang membatalkan biaya seluruh rangkaian.
- Pilih **Simpan** pada pratinjau pagar atau bangunan. Beri nama unik
  hingga 24 karakter. **Bangun → Pustaka** menampung 24 template.
  Pada layar tegak 390×844, tiap halaman memuat hingga tiga entri.
  Pilih **Pakai** pada baris nama untuk menempatkan salinannya, atau **Hapus** lalu
  konfirmasi untuk membuang template tanpa membongkar bangunan.
  Pustaka lokal di `user://build-templates-v1.json` terpisah dari
  save pulau. Template berlaku untuk satu bangunan atau rangkaian
  pagar hingga empat ruas. Hanya bentuk dan arah yang dipakai ulang. Biaya dan
  kelayakan tapak diperiksa lagi. Entri rusak dilewati.
- **Salin** (Ctrl+C) mengambil pemasangan terakhir yang masih berdiri
  dalam sesi ini. Geser salinan atau ketuk lokasi baru. Untuk rangkaian,
  tiang pertama menjadi pusat putaran. Pilih **Putar 90°** bila perlu.
  Periksa total kayu, menit dan tambahan lelah sebelum **Pasang**.
  Merah menandai penolakan tanpa biaya. **Batal** kembali ke hasil.
- Warga memutari tiang dan bisa melewati celah sempit. Sisakan paling
  tidak 1,2 m di antara dua ujung pagar agar ada ruang untuk lewat.
- Lihat [peta 45 aksi dan aturan sentuh](../DESAIN-UI-090.md)
  serta [status verifikasi](../PROGRESS.md).

## Riwayat kendali sebelum 0.9.0

Nama tombol dan susunan layar di catatan versi berikut berlaku untuk versi masing-masing.

v0.6.1 fix round review, 18 Desember 2026. Kalimat jatah
tidak lagi ketimpa kabar bengkel berhenti, label pilih kasih
hanya saat benar ada yang disalip, pinch tidak lompat saat
joystick lepas lalu dipegang lagi. Panen pagi 0,39 per warga
dipertahankan dengan alasan terukur: jatah siang menggeser
stok festival seed 20261216 ke 110,7 pada inflow lama 0,45,
sesudah tuning stok tutup A 96,6 B 56,5 dan seed 777
A 70,5 B 76,4, jadi festival dan stok tipis tetap bisa
terjadi alami tanpa desa kolaps di Sim30 dua seed.
v0.6.0 Siapa duluan dapat makan, 18 Desember 2026. Jam
12.45 penjaga lumbung tiap desa memilih satu penerima pertama:
stok tipis keluarga penjaga didahulukan dan yang disalip ingat,
stok cukup yang paling lapar duluan. Beri atau ambil bekal
sebelum giliran mengubah siapa yang dapat. Luruskan dan Mengaku
masuk grid Dunia warga, jawaban tuduhan satu batas jarak 5,2.
Upah Bantu Kerja ditulis di tombol dari satu rencana yang sama
dengan eksekusi, termasuk bonus penyelesaian krisis. Sumur
roboh mematikan pompa desanya. Baki lapak pasar menunjukkan
kelas stok desa, mangkuk jatah berpindah dengan gestur ulur
dan terima plus ketuk kayu. Ghost Bangun mengikuti kind dan
radius sebenarnya, panduan tidak mati diam-diam lewat tengah
hari, pinch zoom jalan sambil joystick dipegang.
v0.5.0 Paket B: desa terbaca saat pemain berhenti menekan
tombol, 18 Desember 2026. Pose aktivitas warga terlihat tanpa
HUD (kerja mengayun, makan tangan ke mulut, pesta tangan ke
atas, kumpul gestur, tidur tertunduk, menghindar condong).
Siluet kuil menara rune dan panji teal, bengkel panji oranye
dan pita kuningan cerobong, bubungan dan tepi atap rumah.
Asap mengikuti keadaan bengkel dan pompa, roda gigi berhenti
saat bengkel berhenti. Delapan rumah desa B tercatat benar
dan warga B pulang ke rumah desanya. Posisi makhluk kuno
dekat dermaga sama antara gambar dan interaksi. Preset dewa
mundur mengikuti aspek layar, seret jari kedua saat analog
dipegang tidak memutar kamera liar. Ciri badan pemain
mengikuti ID wajah, mayat wajah lama tetap terlihat satu.
Penolakan aksi terbaca cincin merah dan tanda silang tanpa
HUD. Ambient ombak, mesin, dan kicau siang hasil sintesis
kode tanpa aset eksternal, tombol Suara untuk mute, petunjuk
visual tetap jalan saat mute.
v0.4.2: grid ikon satu layar tanpa scroll dan aksi fisik
berdurasi beranimasi, 18 Desember 2026. Sheet Lainnya,
Bangun, Kuasa, Dunia jadi grid ikon padat maksimal 12 sel,
kategori terpangkas per konteks, panel kronik bisa didrag
sentuh mulus. Nebang pohon ayunan kapak, pohon goyang lalu
tumbang, kayu masuk sesudah selesai. Bangun, hancurkan,
gali tanah, dan bantu kerja juga berdurasi dengan progress,
bergerak membatalkan tanpa hasil dan tanpa biaya.
Basis v0.4.1 fix round review Paket A dan arah seni D,
17 Desember 2026. Satu resolver bersama untuk preview dan eksekusi, hasil
gagal terstruktur nol efek, sheet segar saat preview berubah,
marker mengikuti badan view, sumur terbuka berair, greeter dan
milestone onboarding awet di save. Basis v0.4.0 Paket A
plus arah seni D gabungan terkunci pemilik. Fondasi miniatur kayu dicat bersih, jejak hidup
buku cerita dari kebun, kain jemuran, lapak bergaris, dan jalur
aus, dua kutub cahaya teal rune kuil lawan oranye api bengkel
dan lentera, warga di pusat adegan, medieval magic steampunk
dan makhluk kuno campur di kedua desa. UI kontekstual tetap:
layar bersih tanpa grid tombol, satu aksi utama per konteks
terkunci ID, sheet Lainnya dan kategori Bangun/Kuasa/Dunia,
panel Kronik/Gelar/Faksi dari kanan.

## Dunia permainan

Game sandbox pulau 3D diorama low-poly cozy, dua desa campur medieval +
magic + steampunk, makhluk kuno raksasa mengelilingi pulau, kamera zoom
dari pandangan dewa turun ke belakang karakter dengan tabrakan kamera
(raycast fisika + lantai minimum terrain + fade atap penghalang).
Warga bernama hidup dengan ingatan, rumor, faksi, ekonomi lumbung,
festival panen, murid Sembuh, pengikut, dan suksesi. Pemain bisa
bangun dan hancurkan struktur, ubah terrain skala kecil, memakai
magic dan mesin uap, mati dan bangkit sebagai wajah baru.
Yang belum ada: quest terstruktur, combat senjata, spawn bebas,
dan kuasa dewa penuh, semuanya named limit keputusan pemilik.

## Isi

- Pulau prosedural dari kode: terrain berbukit, pantai, hutan, ladang,
  jalan desa, dermaga dan perahu.
- Dua desa: rumah medieval atap jerami, kuil rune menyala dengan kristal
  melayang, bengkel steampunk pipa kuningan, cerobong berasap, roda gigi
  berputar, tangki tembaga, sumur dengan pompa uap, pasar, lampu jalan.
- Pemain chibi bertudung: joystick sentuh atau WASD, relatif arah kamera.
- 24 warga berjalan sendiri antar titik desa, berhenti ngobrol,
  sebagian membawa kotak.
- Makhluk kuno raksasa berlumut berjalan pelan mengelilingi pulau.
- Cubit atau gulir untuk zoom, seret untuk orbit. Preset Dewa dan Karakter
  ada di Jeda. Kamera mendeteksi tanah dan bangunan yang menghalangi.
- Waktu Pagi/Senja/Malam: matahari, langit, kabut, lampu desa, jendela,
  dan rune berubah halus.
- Semua scene dibangun dari kode GDScript, tanpa aset eksternal.

## Build ulang APK

### Pembaruan APK Tes dan progres

**Simpan instalasi v0.20.0 bila progresnya penting.** Sertifikat v0.20.0
berbeda dari v0.21.0. Android menolak pembaruan di tempat antar kedua
jalur ini karena nama paketnya sama. Mencopot aplikasi dapat menghapus
save lokal. Belum ada migrasi progres v0.20.0 ke jalur baru.

Sejak v0.21.0, APK Tes resmi memakai sertifikat SHA-256
`846c73a3a00c0c21aab3bbf9dea5b03476d1ab7b37169b880b7bea2bd6c068b3`.
Pasang APK baru langsung di atas v0.21.0 atau penerusnya tanpa mencopot
aplikasi atau menghapus data. Paket, sertifikat dan kenaikan versionCode
mendukung pembaruan di tempat. Uji retensi save di HP masih diperlukan.

### Rilis Android Tes antar lane

1. Setelah kedua CI pada commit main hijau, jalankan
   `gh workflow run poles.yml --ref main`. Pastikan head run sama dengan
   commit yang akan ditag. Workflow menguji Godot 4.8 dan mengekspor
   Android Tes arm64 dengan template rilis tanpa tanda tangan.
2. Hanya dispatch dari main menjalankan job `sign` di runner terpisah.
   Job memakai Android Build Tools 36.0.0 dan membaca Actions secrets `DIORAMA_TES_P12_B64` dan
   `DIORAMA_TES_PASSWORD`, memakai berkas sementara privat, memeriksa
   alignment serta sertifikat di atas dan menghapus berkas saat keluar.
   Jika gagal, hentikan rilis. Jangan mengganti kunci di tiap mesin.
3. Unduh hanya hasil job hijau dengan
   `gh run download ID_RUN -n diorama-tes-arm64-signed`. Cocokkan
   `sha256sum diorama-tes-arm64.apk` dengan log dan
   `apksigner verify --print-certs diorama-tes-arm64.apk` dengan
   fingerprint di atas. Ganti nama sesuai versi sebelum menerbitkan
   GitHub Release. Artefak unsigned CI push hanya untuk pemeriksaan.

Preset Android untuk paket utama membutuhkan kunci permanen milik
koordinator rilis.

Paket `id.luki.dioramapulau` memakai arm64-v8a, Mobile Vulkan, orientasi
sensor landscape dan template bawaan tanpa Gradle.

## Arsip verifikasi build awal

- Project jalan headless 240 frame tanpa error script.
- Render visual dicek lewat Xvfb + OpenGL software (llvmpipe) di
  1280x720: pandangan dewa dan zoom karakter saat senja, lihat
  screenshot di folder APK yang sama. Render software ini lambat dan
  bukan bukti performa HP.
- APK ter-export, `apksigner verify` lolos skema v2 dan v3,
  `aapt2 dump badging` menunjukkan package, version, min/target SDK.

## Batas verifikasi build awal

- APK belum diuji di HP fisik: instalasi, joystick sentuh, cubit zoom,
  tabrakan kamera, dan FPS di GPU HP asli masih harus dibuktikan di
  device user. Emulator tidak dipakai dan tidak diklaim sebagai bukti.

## v1.1 (code 2) — perbaikan dari uji HP fisik

- Joystick floating: basis pindah ke titik tap pertama di zona kiri
  bawah, knob mengikuti jari dari titik itu, lepas jari kembali ke
  posisi istirahat. Sentuhan kedua tidak merebut joystick aktif.
  Bug lama: posisi event lokal dikurangi `global_position` sehingga
  vektor selalu ter-clamp ke maju dan analog tidak bisa mundur.
- Layout desa diaudit pakai registry footprint: 39 footprint,
  0 overlap (dicetak `LAYOUT CHECK` tiap start). Rumah di ring lebih
  lebar, kuil/bengkel/pasar digeser keluar, scatter pohon/batu/bunga
  menolak footprint bangunan dan jalan.
- Atap prisma: winding vertex dibalik (muka depan Godot clockwise),
  bidang bawah dihapus. Sebelumnya lereng dekat kamera ter-cull
  sehingga atas dinding putih terlihat menembus atap dan berkedip.
  Atap duduk menembus dinding sedikit dengan overhang, cerobong
  dekat bubungan dengan collar batu, tangki bengkel berkaki dan
  berpipa ke dinding, fondasi batu di semua bangunan.
- Jalan dan alun-alun jadi ribbon/ring mesh mengikuti tinggi
  terrain, bukan cakram datar bergerigi. Ladang tersegmentasi
  mengikuti tanah. Dermaga menurun halus, perahu terhubung tali.
- Kamera: jarak minimum tabrakan 1.15, damping tidak boleh melewati
  jarak aman, seluruh segmen target-kamera diangkat di atas terrain,
  fade bangunan utuh hanya saat kamera terdesak dekat karakter.
- Warga menghindari footprint bangunan saat berjalan antar waypoint.
- Uji logika: `tests/test_input.gd` (headless) membuktikan joystick
  empat arah termasuk mundur, floating origin tap pertama, sentuhan
  kedua tidak merebut, dan layout 0 overlap.
- Screenshot verifikasi: `screenshot-v1.1-dewa-pagi.png` dan
  `screenshot-v1.1-karakter-desa.png` di folder APK (render Xvfb
  software, bukan bukti performa HP).


## v1.2 (code 3) Fase 1a, satu desa hidup dan pemain punya badan

Sesuai plan terkunci di `../PLAN.md` Fase 1a. Desa A dibangun dalam:
16 warga bernama dengan rumah, keluarga, pekerjaan, jadwal harian,
kebutuhan, sifat ambisi, loyalitas, ketakutan. Desa B 8 warga latar
hidup kasar. Total 25 person termasuk pemain.

- Pemain punya kebutuhan lapar, lelah, badan, makanan, kayu. Kata
  kerja sentuh: Bicara, Beri/Ambil, Bantu, Makan, Tidur, Pukul, Kuasa.
  Kuasa cuaca kecil tidak presisi dan berbahaya bagi badan sendiri.
- Fondasi teknis: person_id untuk semua tokoh, reputasi keyed
  person_id, dunia data dulu (heightfield array bisa dimutasi, record
  bangunan), fixed sim tick 1 menit game terpisah render, RNG sim
  terpisah visual dan di-seed save, data RefCounted typed, antrean
  event sim ke view, navigasi grid A star di atas footprint.
  world_builder.gd dipecah, ladang, dermaga, scatter di
  world_nature.gd. Tidak ada file produksi di atas 1000 baris.
- Save autosave satu slot tanpa muat mundur: schema_version 2,
  migrasi v1, seed dan RNG state disimpan, tulis atomik, satu backup
  generasi sebelumnya, catch-up maksimal satu hari game. Ukuran save
  uji sekitar 11,5 KB.
- Debug panel bisa disembunyikan: loncat 1 jam, paksa ketegangan,
  bunuh dan bangunkan pemain (bangkit penuh itu Fase 4), simpan
  sekarang, angka reputasi per faksi, overlay FPS.
- Aturan kecil tiga kuasa: kepercayaan kuil naik turun, bengkel
  berhenti tanpa batu bara dan roda gigi ikut berhenti, makhluk kuno
  lewat terjadwal pagi menginjak ladang dan menakuti warga.
- Uji: `tests/test_sim.gd` 31 PASS termasuk simulasi cepat 30 hari
  game (semua hidup, warga bergerak, 1 kelaparan berat di akhir),
  save rusak jatuh ke backup, determinisme seed. `tests/test_input.gd`
  tetap lulus, joystick floating dan layout 0 overlap tidak regresi.
- Belum terbukti di HP fisik: FPS, sentuhan kata kerja, rasa hidup
  desa. Itu uji pemilik sesi 10 menit.

## Fix round Fase 1a (post-implement review)

- Save: migrasi v1 benar-benar jalan lewat load file, file utama
  rusak tidak menimpa backup bagus, RNG state 64 bit disimpan
  sebagai string supaya utuh lewat JSON.
- Kata kerja punya biaya waktu dan cooldown per target, hasil kerja
  dibatasi kebutuhan dan surplus desa, bantu kuil tidak selalu
  memberi makanan. Beri dan ambil terpisah, barang makanan atau
  kayu dipilih pemain.
- Debug panel pindah kanan atas dan areanya dikecualikan dari zona
  joystick. Tombol Pagi Senja Malam hanya di debug panel. Tick sim
  0,5 detik nyata, hari game 12 menit nyata sesuai plan.
- Warga bergerak 1,6 sampai 2,0 unit per detik nyata, animasi kaki
  sebanding kecepatan gerak.
- Heightfield data dunia jadi sumber kebenaran view, sim, kamera,
  spawn, dan navigasi. Mutasi tersimpan sebagai delta sparse di
  save. Pohon dan batu besar jadi record, record save dicocokkan
  berdasarkan id dan jenis. Layout sekarang 204 footprint 0 overlap.
- Catch-up maksimal satu hari game, badan pemain tidak dihukum
  selama catch-up, dan hasil catch-up disimpan segera.
- Tiga kuasa kecil menyentuh warga: dapur kuil memberi makan saat
  kepercayaan tinggi dan warga loyal berkumpul di kuil, makhluk
  visual melewati arah ladang jam 09.00 sama dengan dampak sim,
  batu bara dan status bengkel per desa dengan aliran masuk pagi.
- Tidur siang dibatasi dua jam, lapar lebih lambat saat tidur,
  warga tidur dekat rumahnya sendiri, target kerja tidak menumpuk,
  pathfinding menghindari air dan berhenti di sel bebas.
- Uji: test_sim 54 PASS termasuk simulasi 30 hari, test_input semua
  lulus, headless run nol error, screenshot v1.3 dilihat sendiri.
  APK per fase tidak lagi diexport atas perintah pemilik, satu APK
  final di akhir semua fase.

### Named limit saat ini

- Animasi prosedural sederhana. Pemicu: uji HP terasa kaku.
  Dampak: kosmetik saja.
- Dialog konteks satu baris, belum ada pilihan bicara. Pemicu:
  Fase 2 reputasi dan rumor. Dampak: bicara masih informatif.
- Desa B hidup kasar. Pemicu: Fase 2. Dampak: interaksi dalam
  difokuskan desa A dulu.
- Mutasi terrain belum punya kata kerja pemain. Pemicu: Fase 5.
  Dampak: heightfield dan simpan delta sudah siap, view bisa
  digambar ulang lewat refresh_terrain.

## Fase 1b, ingatan, rumor, irisan sandbox

- Warga mengingat maksimal 8 peristiwa terkuat tentang pemain,
  decay harian. Perbuatan bersaksi melahirkan rumor yang menyebar
  ke warga desa lain yang belum tahu. Warga mengingat buruk
  menjaga jarak, bicara menyebut ingatan terkuat mereka.
- Irisan sandbox bangun dan hancurkan skala kecil: pagar
  melindungi ladang dari makhluk kuno, peti, tanam pohon yang
  tumbuh dan menyumbang pangan, hancurkan pagar peti pohon memberi
  kayu dan diingat saksi, pompa sumur bisa dinyalakan dan
  dimatikan dengan akibat batu bara dan pangan. Struktur adalah
  record data, node view digambar dari record, awet di save.
- Uji simulasi 30 hari fase 1b bersih, semua hidup.

## Fase 2, reputasi faksi, gelar, kronik

- Reputasi per aktor dan faksi kuil, bengkel, keluarga kepala
  desa, warga, vektor takut hormat sayang utang. Hanya perbuatan
  bersaksi atau berbukti mengubah reputasi, kuasa tanpa saksi
  tidak mengubah nama pemain.
- Rumor menyebar dengan distorsi, bisa membesar dan menempel ke
  orang keliru, bisa diluruskan ke pemegangnya.
- Gelar lahir dari ambang reputasi faksi dan bisa bertentangan
  dalam satu desa, misalnya Tangan Berkah dari kuil dan Pembakar
  Pompa dari bengkel. Gelar masuk kronik.
- Kronik mencatat gelar, rumah pemain, dan peristiwa besar lain,
  diringkas per bab, tampil di debug panel.
- Rumah pemain dan alat bisa dibangun, rumah jadi tempat tidur,
  alat menaikkan hasil bantu kerja. Desa B penuh, bukan latar.
- Uji simulasi 30 hari fase 2 bersih, semua hidup.

## Fase 3, ekonomi, ketegangan pangan, ambisi, bahaya

- Ekonomi empat aliran per desa: pangan, kayu, batu bara,
  kepercayaan. Musim semi panas gugur dingin menggeser panen dan
  kebutuhan kayu bakar. Sejak 0.11.0, dagang antardesa memperhitungkan
  kayu pembeli dan kapasitas gudang penjual. Aturan lengkap ada di atas.
- Satu ketegangan: kekurangan pangan, tiga resolusi bantu,
  abaikan, manfaatkan, masing-masing berakibat terlihat dan masuk
  kronik. Festival, perseteruan, politik faksi penuh named limit
  menunggu kuasa penopangnya.
- Warga ambisius merebut posisi kepala desa, pendeta, atau tukang
  bengkel saat pemegangnya lemah, tanpa pemain.
- Bahaya dasar: jatuh keras dari fisika view, air dalam
  menenggelamkan, lapar dan lelah menggerus badan.
- Uji simulasi 30 hari fase 3 bersih, semua hidup.

## Fase 4, mati dan bangkit wajah baru

- Badan pemain bisa mati dari tenggelam, jatuh, lapar, lelah, dan
  kuasa sendiri. Jiwa pindah ke person baru yang lemah dekat
  tempat mati, mencari tanah aman, tanpa teleport kabur.
- Reputasi, relasi, gelar, rumah, dan barang tertinggal di person
  lama. Barang di mayat bisa dijarah warga, rumah tokoh mati
  jadi rebutan kepala desa, utang menempel ke rumah.
- Saksi kemunculan wajah baru curiga dan rumor lahir. Mengaku
  sebagai tokoh lama diuji dari ingatan pribadi warga, diterima
  memulihkan sebagian nama dan utang, ditolak menyebar curiga.
- Reaksi kematian dari reputasi lama: duka, lega, atau dibicarakan.
- Mayat lama dikubur dan person dibersihkan supaya daftar tidak
  tumbuh tanpa batas.
- Uji simulasi 30 hari fase 4 bersih.

## Fase 5, sandbox diperluas

- Bangun struktur sederhana: pagar, peti, pohon, rumah, alat,
  gudang, menara, tembok, masing-masing menyentuh kebutuhan atau
  ekonomi desa. Hancurkan meluas ke rumah, kuil, bengkel, pasar,
  sumur, dengan akibat ekonomi, faksi, ingatan, dan kronik.
  Bengkel hancur tidak menyala lagi oleh aturan per jam.
- Ubah terrain skala kecil naik dan turun, heightfield data
  berubah, view digambar ulang, delta awet di save, saksi ingat.
- Spawn bebas dan kuasa dewa penuh named limit sesuai keputusan
  pemilik. Pemicu: tidak ada, kecuali pemilik membuka lagi.
  Dampak: kebebasan lewat badan dan struktur, bukan menu dewa.
- Uji simulasi 30 hari fase 5 bersih.

## Fase 6a, magic

- Kepercayaan per desa sebagai mata uang magic. Ritual panen di
  kuil memakai sesaji dan badan pemain, hasil hujan tidak pasti.
  Sembuh memulihkan warga sakit dengan biaya badan sendiri.
  Ramal memberi tahu jadwal makhluk, ketegangan, dan musim.
- Pendeta menyembuhkan warga sakit saat kepercayaan cukup.
- Mukjizat berulang menaikkan ketergantungan, desa menunggu dan
  kerja melambat bila ritual berhenti, gelar Nabi Lumbung lahir
  dari kultus. Uji simulasi 30 hari fase 6a bersih.

## Fase 6b, steampunk

- Rantai batu bara: gerobak pagi, tambang pemain menambah aliran,
  bengkel dan pompa dan mesin membakar stok per desa.
- Mesin uap bisa dibangun, berproduksi kayu dan pangan, membayar
  upah pekerja dari lumbung, pemilik dapat nama dari bengkel dan
  rasa iri dari warga. Kelas pemilik dan pekerja muncul dari
  kepemilikan record, bukan label.
- Senjata uap menyembur sasaran dengan biaya batu bara desa,
  bengkel terkesan, warga takut.
- Uji simulasi 30 hari fase 6b bersih.

## Fase 6c, makhluk kuno

- Makhluk kuno cuaca hidup: orbit sehari, arah ladang jam 09.00,
  radius migrasi per musim, suasana hati mengubah dampak ladang.
- Beri makan menenangkan, sembah menaikkan kepercayaan, buru
  berbahaya bagi badan lemah dan bisa membunuh pemain. Makhluk
  mati jadi pangan dan ladang aman, kuil berduka, masuk kronik.
- Uji simulasi 30 hari fase 6c bersih.

## Named limit akhir semua fase

- Spawn bebas dan kuasa dewa penuh. Pemicu: pemilik membuka
  lagi. Dampak: kebebasan lewat badan, struktur, terrain kecil.
- Bumbu NSFW di luar. Pemicu: keputusan konten terpisah pemilik.
  Dampak: tidak dibangun.
- Kesetaraan NPC penuh. Pemicu: sesudah uji HP final. Dampak:
  warga punya sifat, ambisi posisi, ingatan terbatas, belum
  belajar magic dan mesin sendiri.
- Festival, perseteruan keluarga, politik faksi penuh. Pemicu:
  ketegangan pangan terbukti seru di HP. Dampak: satu ketegangan
  dalam, tiga resolusi.
- Animasi prosedural dan dialog satu baris. Pemicu: uji HP.
  Dampak: kosmetik dan kedalaman bicara.
- Save satu slot autosave tanpa muat mundur, catch-up maksimal
  satu hari game. Pemicu: keputusan pemilik. Dampak: pilihan
  permanen.

## v2.0 final semua fase

- Satu APK final v2.0 versionCode 10, keystore permanen yang sama,
  sesudah fix Fase 1a dan Fase 1b, 2, 3, 4, 5, 6a, 6b, 6c.
- Tombol kata kerja grid 5 kolom supaya muat di layar.
- Uji akhir: test_sim 117 PASS termasuk simulasi 30 hari tiap
  fase, test_input semua lulus, headless run nol error, screenshot
  karakter dan dewa dilihat sendiri, apksigner dan aapt2 cocok.
- Bukti HP fisik belum ada, checklist uji akhir satu sesi ada di
  laporan pemilik.

## v2.1 (code 11) fix round post-implement review v2.0

- Mengaku identitas diterima maksimal sekali per person lama,
  penanda claimed_old_person_ids di state dan save skema v3.
  Penerimaan berikutnya hanya mengukuhkan tanpa reputasi baru,
  reputasi wajah baru tidak melebihi reputasi lama.
- Rumor menyebar harian dari saksi ke warga desa yang sama yang
  belum tahu sebagai ingatan jenis rumor dengan distorsi, desa
  rumor mengikuti posisi kejadian. Luruskan berhasil ke pemegang
  rumor yang lahir alami. Ingatan decay harian, yang kecil hilang,
  tetap maksimal 8 terkuat.
- sim_engine.gd dipecah per tanggung jawab: sim_economy,
  sim_death, sim_actions, sim_sandbox, sim_powers. Tidak ada file
  produksi di atas 1000 baris.
- Sembah, beri makhluk, Ramal, Ritual, Sembuh punya cooldown dan
  biaya, spam mentok. Semua aliran pangan dan kepercayaan memakai
  field_by_village dan trust_by_village desa yang bersangkutan,
  alias desa A tidak lagi dipakai aturan sim.
- Mesin dan tambang bisa dihancurkan, Hancurkan mengutamakan
  struktur milik pemain lalu jarak tepi terdekat. Struktur dinamis
  besar punya collider, bangunan statis hancur collision-nya mati,
  tidak ada dinding tak terlihat.
- NPC benar-benar mati saat health habis: mayat terbaring dan bisa
  dijarah, rumah diwarisi keluarga atau kepala desa, kronik
  mencatat. Pemain tanpa pengawasan menjaga diri makan dan
  istirahat, simulasi 30 hari kematian pemain nol.
- Minor: saksi bangun dan hancurkan berulang kena cooldown,
  tidur di rumah warga membayar makanan atau jadi utang, skema
  save naik ke v3 dengan migrasi v1 dan v2, gelar dan kronik
  menyebut nama tokoh, bukan selalu pendatang.
- Named limit tersisa: spawn bebas dan kuasa dewa penuh, NSFW,
  kesetaraan NPC penuh, festival dan politik faksi penuh, animasi
  prosedural, dialog satu baris. Pemicu dan dampak sama seperti
  daftar named limit akhir semua fase di atas.

## v2.2 (code 12) fix round re-review v2.1

- Collider bangunan statis disimpan sebagai referensi per struktur
  di daftar fadeable. Rumah, kuil, bengkel, dan lapak collider-nya
  anak parent, bukan anak root, jadi hide_structure_at sekarang
  mematikan collider referensi itu juga. Uji memeriksa SEMUA 26
  struktur terdaftar: 28 shape, nol enabled sesudah disembunyikan.
- Satu wajah baru hanya menerima satu klaim identitas total,
  penanda claimed_identity_by di state dan save. Mengaku sebagai
  tokoh mati berbeda sesudah klaim pertama ditolak warga, farming
  reputasi dari banyak tokoh mati tertutup. Save v2.1 tanpa penanda
  per wajah dianggap wajah pemain saat ini sudah memakai klaimnya.
- Rumor menua dan mati: kekuatan sumber decay 0,72 per hari, entri
  dibuang sesudah seminggu atau saat terlalu lemah. Warga yang
  sudah dengar atau sudah diluruskan tidak kena sebar ulang walau
  ingatan rumornya sudah decay hilang.
- Uji: test_sim 142 PASS termasuk simulasi 30 hari tiap fase dan
  eksploitasi tiga tokoh mati serta rumor pukul yang menyusut
  sampai hilang, test_input semua lulus, headless run nol error,
  screenshot karakter v2.2 dilihat sendiri. Render software bukan
  bukti performa HP.

## v2.4 (code 14) fix layout HUD

- Tombol kanan atas dikecilkan dan kolomnya dikunci 76px, label
  Karakter tidak lagi meluber keluar tepi layar.
- Pill jam dipersempit, teks format Hari 1, 11:46, Siang, semi,
  tidak tertimpa kartu status maupun tombol kanan atas.
- Sheet diturunkan supaya tidak menimpa label kanan atas.
- Uji UI baru: semua tombol permanen utuh di dalam viewport dan
  safe area, pill jam tidak beririsan kartu status dan baris
  kanan atas. Screenshot warga dan sheet kuil v2.4 dilihat
  sendiri, nol kepotong.

## Fase 7, lanjut dari dunia yang sama (skema save v4)

- Bug save hidup sejak v2.4 dibereskan: record bangunan lama
  dipisahkan dari pembangunan footprint view. Sebelumnya objek
  dunia bersama dipakai ulang sebagai dunia segar, footprint
  mengosongkan record yang sama, jadi peti pagar mesin pemain
  hilang dan pemilik serta kondisi bangunan statis ke-reset tiap
  aplikasi dibuka lagi. Tes lama lolos karena restore dipanggil
  tanpa argumen dunia ketiga. Sekarang jalur aplikasi asli diuji
  di `tests/test_resume.gd` dengan footprint world_builder.
- Warga yang sedang berjalan lanjut dari aktivitas, target, dan
  sisa rute yang sama. Save lama mulai dari posisi tersimpan
  dengan jalur kosong, tanpa mengundi ulang sifat.
- Status load eksplisit: ok, dari-backup, belum-ada,
  versi-masa-depan, rusak. Save versi lebih baru berhenti aman,
  autosave diblokir dan file tidak disentuh. Save rusak semantik
  jatuh ke backup. Dua-duanya rusak dikarantina dengan akhiran
  waktu, tidak dihapus dan tidak ditimpa diam-diam. Backup
  ditulis atomik tmp lalu rename seperti file utama.
- Makhluk kuno yang sudah mati tidak lagi menginjak ladang.
  Warga yang sudah tiba tidak menghitung ulang A star tiap tick.
- Uji: test_resume 53 PASS termasuk ekuivalensi save load hari 15
  dan sesaat sebelum ganti hari nol selisih keputusan, catch-up
  0 1 1440 menit sama dengan tick manual, migrasi v1 v2 v3 ke v4,
  Sim30 seed 20261216 dan 777 dua-duanya 25 hidup, kematian
  pemain nol, nol warga macet sehari penuh. Ukuran save hari 0
  sekitar 15,3 KB, hari 30 sekitar 17,6 sampai 18,5 KB.
- Named limit tersisa: spawn bebas dan kuasa dewa penuh, NSFW,
  kesetaraan NPC penuh, festival dan politik faksi penuh,
  animasi prosedural, dialog satu baris. Status menunggu uji HP.

## Fase 8, menjawab tuduhan (skema save v5)

- Bicara tetap sapaan biasa. Saat lawan bicara punya ingatan
  negatif soal Ambil oleh wajah ini, sheet Bicara menawarkan
  Bohong, Rayu, Ancam dengan petunjuk aku lihat sendiri atau
  aku dengar dari orang. Diam dan pergi selalu boleh.
- Bohong: pembawa kabar ragu, ingatan dan sumber rumor tinggal
  separuh. Saksi langsung mengingat kebohongan, hormat faksinya
  turun, bukti pengambilan tidak melemah.
- Rayu: satu pangan dari tas, warga lapar di atas 70 menerima
  dan mengingat kebaikan terpisah, ditolak pangan tetap di tas.
  Bukti pengambilan tetap ada.
- Ancam: takut naik, sayang turun, ingatan -3 yang ikut perilaku
  menjaga jarak. Tuduhan tetap hidup.
- Jawaban 5 menit sekali, cooldown bersama 240 menit per lawan
  bicara, batal tanpa biaya, membuka pilihan tidak memberi bonus
  sapaan kedua. Pilihan terikat ID pembicara pendengar kejadian
  dan dicek ulang saat tap. Respons pribadi tidak menyebar.
- Sumber dan salinan ingatan membawa rumor_id, origin_kind, dan
  jenis kejadian. Luruskan menyasar tepat satu sumber dan daftar
  pendengarnya, tidak lagi melemahkan semua rumor sekaligus.
  Sumber lama diberi ID menurut urutan tersimpan, ingatan lama
  tanpa ID hanya klarifikasi lokal.
- Uji: test_dialogue 44 PASS termasuk saksi lawan pembawa kabar,
  dua sumber subjek sama, tas kosong, dua tap, target berpindah,
  pendengar mati, migrasi v4 ke v5, Sim30 skenario ambil lalu
  luruskan hari ke-14 tanpa sebar ulang dan kontrol seed
  20261216 bersih. Sheet Bicara diuji buka pilih batal dan
  target berubah di test_input.
- Named limit tersisa: spawn bebas dan kuasa dewa penuh, NSFW,
  kesetaraan NPC penuh, festival dan politik faksi penuh,
  animasi prosedural, percakapan panjang di luar tuduhan Ambil.
  Status menunggu uji HP.

## Fase 9, pesta yang bergantung pada isi lumbung (skema save v6)

- Satu festival panen per desa per tahun game, dibuka hari
  pertama musim gugur sesudah panen dagang dan cek pangan.
  Warga mengundang lewat Bicara. Di alun-alun sampai pukul
  18.00 pemain bisa urunan satu pangan, ambil jatah dulu satu
  dari lumbung, atau mengabaikan. Transfer sukses 5 menit,
  satu pilihan per desa per acara terikat acara, stok penuh
  atau kosong dijelaskan saat memilih, hanya saksi memberi
  nama baik atau buruk.
- Pukul 18.00 stok lokal dicek lagi. Cukup dan tidak sedang
  ketegangan pangan: pesta memakai stok, kepercayaan naik 3,
  jadwal kumpul diarahkan ke alun-alun sampai pukul 20.00.
  Gagal: warga menyimpan stok dan menyebut alasannya. Satu
  hasil per desa di kronik lengkap alasan dan sisa stok.
  Pemain tidur dan catch-up tetap mendapat hasil, debit
  tepat sekali.
- Penyesuaian biaya sesuai klausul plan: stok alami penutupan
  terukur 118,5 dan 119,4 di seed 20261216 serta 117,9 dan
  120,0 di seed 777, jauh di atas ambang awal 42. Biaya pesta
  jadi 42 pangan, ambang 78, sisa minimal 36 tetap menjaga
  cadangan di atas ambang krisis 22. Satu porsi urunan atau
  ambil jatah menentukan tepat di batas 77 ke 78.
- Save lama yang sudah melewati pembukaan menunggu gugur
  berikutnya, tidak ada potongan surut.
- Uji: test_festival 38 PASS termasuk 77 tambah 1 berhasil
  sisa 36, 78 kurang 1 batal, 78 dibiarkan sisa 36, krisis
  di B saat A berpesta, mati sesudah ambil jatah, load 17.59,
  catch-up melintasi 18.00, migrasi v5 ke v6, Sim30 dua seed
  tepat satu hasil per desa dan kerja jalan lagi besoknya.
- Named limit tersisa: spawn bebas dan kuasa dewa penuh,
  NSFW, kesetaraan NPC penuh, kalender pesta, perseteruan
  keluarga, politik faksi penuh, animasi prosedural,
  percakapan panjang. Status menunggu uji HP.

## Fase 10, warga belajar Sembuh (skema save v7)

- Satu pemeriksaan pukul 19.00 per desa. Di kuil utuh dengan
  kepercayaan minimal 45, satu warga belum mahir yang hadir
  bersama pendeta hidup belajar. Dua hari belajar berbeda
  membuatnya bisa menyembuhkan. Prioritas murid yang sudah
  mulai, lalu loyalitas tertinggi, lalu ID terkecil. Pemain
  tidak perlu hadir, pesta atau tidur bisa membuat pelajaran
  terlewat.
- Satu perawatan murid mahir per desa per hari termasuk
  permintaan pemain. Penyembuh dipilih dari yang sudah mahir
  sebelum cek dimulai, sehat di atas 3, lelah di bawah 92.
  Pasien lain jarak 5 kesehatan terendah di bawah 85. Satu
  fungsi efek Sembuh untuk pemain dan NPC: biaya 3 kesehatan
  12 lelah, pulih sampai 25, cooldown pasien 360 menit.
  Pemain membayar 30 menit saat minta dirawat, NPC sibuk
  30 menit tanpa tick bersarang. Perawatan kuil harian lama
  tetap anonim. Badan pemain tidak dirawat otomatis catch-up.
- Pasien dan saksi mengenal penyembuh, hormat kuil naik 3
  per perawatan bersaksi untuk pelaku termasuk pemain. Lima
  perawatan cukup ambang Tangan Berkah atas nama NPC sendiri,
  kronik menyebut namanya, gelar tidak masuk panel pemain.
- Nabi Lumbung tidak lagi bocor: syarat ketergantungan dunia
  dan kontribusi mukjizat pribadi pelaku keduanya di atas 75.
  Ritual bersaksi mencatat 6, Sembuh mencatat 3, sekali per
  tindakan termasuk saat nilai global mentok. Gelar lama
  dipertahankan, wajah baru mulai nol.
- Uji: test_apprentice 41 PASS termasuk kuil hancur guru mati
  murid absen pasien pulih tabrakan permintaan dua desa satu
  tick, migrasi v6 ke v7, dan Sim30 skenario jadwal kumpul
  alami di kuil: belajar dua malam, lima perawatan bersaksi
  tanpa input pemain, NPC bergelar Tangan Berkah, load di
  antara pelajaran ID sama. Kontrol seed 20261216 bersih.
- Named limit tersisa: spawn bebas dan kuasa dewa penuh,
  NSFW, kesetaraan NPC penuh, warga membangun mesin, kalender
  pesta, politik faksi penuh, animasi prosedural, percakapan
  panjang. Status menunggu uji HP.

## Fase 11, orang yang memilih ikut (skema save v8)

- Ajak ikut seorang warga atau minta bekal padanya. Satu warga
  hidup satu panutan hidup pemain atau NPC, maksimal tiga
  pengikut per panutan, tanpa rantai atau lingkaran. Syarat
  loyalitas minimal 0,55 dan ingatan langsung minimal 2
  tentang pemberian atau penyembuhan. Rumor gelar dan klaim
  wajah tidak cukup. Pekerjaan rumah dan faksi tetap.
- Saat kumpul sore warga tanpa panutan bisa memilih NPC dari
  ingatan langsung terkuat, seri lewat ID. Panutan lapar di
  atas 70 dan dekat: pengikut dengan minimal dua pangan
  menyerahkan satu sekali sehari. Permintaan pemain 5 menit,
  panutan NPC lewat cek kumpul.
- Penolakan beralasan: pengikut juga lapar, desanya krisis,
  hormat faksinya terhadap panutan negatif, bekal cuma untuk
  diri sendiri, sudah memberi hari ini. Bantuan tidak menambah
  reputasi lagi. Ingatan langsung -3 atau lebih buruk memutus
  ikatan saat cek kumpul dan mencegah ajakan ulang selama
  ingatan itu masih sekuat itu. Salah satu mati putus saat
  itu juga, kelompok bubar sampai suksesi fase 12S.
- Tautan tidak sah di save dibuang saat load tanpa
  mengembalikan barang. Mengaku identitas tidak mengembalikan
  pengikut.
- Uji: test_followers 37 PASS termasuk kabar lawan ingatan
  langsung kekuatan sama, rival kuil bengkel, orang keempat,
  lingkaran, penolakan, dua permintaan, load sesudah
  pemberian, kematian mengaku penghapusan mayat nol ikatan
  yatim, migrasi v7 ke v8, Sim30 skenario memilih NPC bantuan
  nyata penolakan krisis. Kontrol seed 20261216 bersih.
- Named limit tersisa: spawn bebas dan kuasa dewa penuh,
  NSFW, kesetaraan NPC penuh, warga membangun mesin, kalender
  pesta, politik faksi penuh, kultus berkubu dan balas
  dendam, animasi prosedural, percakapan panjang. Status
  menunggu uji HP.

## Fase 12S, suksesi pengikut (skema save v9)

- Titip penerus ke satu pengikut selama masih hidup, 10
  menit. Saat pemimpin mati daftar pengikut hidup diambil
  sebelum pemutusan. Calon titipan yang masih sah didahulukan,
  tanpa titipan sah pengikut paling ambisius seri lewat ID.
  Calon mati duluan titipan terhapus.
- Pengikut lain hanya memilih calon itu bila syarat fase 11
  terpenuhi, loyalitas cukup, batas tiga cukup, dan faksinya
  tidak memusuhi calon. Sisanya pergi. Kelompok bisa lanjut,
  pecah, atau bubar dalam satu keputusan, satu entri kronik
  bernama. Pemimpin NPC mati suksesi yang sama.
- Gelar reputasi jabatan rumah dan utang tidak berpindah.
  Wajah baru tidak mewarisi pengikut, pemain mati dua kali
  tidak mewariskan lagi. Mengaku identitas lewat jalur lama,
  diterima atau ditolak pengikut tidak kembali. Tidak ada
  pelacakan musuh atau balas dendam otomatis.
- Hasil disimpan lewat follows_id, tanpa antrean waris atau
  pemrosesan mayat save lama.
- Uji: test_succession 30 PASS termasuk nol satu tiga
  pengikut, lanjut pecah bubar, titipan sah, calon mati,
  pemimpin NPC, mati dua kali, klaim diterima ditolak, reload
  tepat sesudah kematian melewati penguburan Sim30, migrasi
  v8 ke v9, kontrol seed 20261216.
- Named limit akhir jalur ini: spawn warga dan makhluk bebas,
  kuasa dewa penuh, warga membangun mesin, kesetaraan NPC
  penuh, perseteruan keluarga, politik kuil bengkel penuh,
  kalender pesta, percakapan panjang di luar tuduhan Ambil,
  pose keseharian, kultus berkubu dan balas dendam, autosave
  satu slot satu backup tanpa muat mundur catch-up maksimal
  satu hari, gerbang konten NSFW keputusan terpisah pemilik
  tidak dibangun. Status menunggu uji HP fisik.

## Versi 0.3.0 (code 15)

Koreksi penomoran pemilik: v1 itu stabil, game ini baru
lahir, penomoran v2.4 kemarin salah. APK dan release memakai
jalur 0.x mulai 0.3.0, versionCode tetap naik monoton dari 14
ke 15 supaya bisa menimpa install lama. Tag lama v2.4
dibiarkan sebagai sejarah. Isi 0.3.0 fase 7 sampai 12S:
lanjut dari dunia yang sama, menjawab tuduhan, festival
panen, warga belajar Sembuh, orang yang memilih ikut,
suksesi pengikut.

## v0.3.1 (code 16) fix round review fase 7 sampai 12S

- M1 rayu tidak membuka pintu pengikut. Ingatan rayu sekarang
  kind sendiri, tidak dihitung syarat ingatan beri atau sembuh
  fase 11. Ingatan langsung ambil yang masih hidup juga
  memblokir ajakan, walau beri biasa sudah tercatat. Tes
  regresi rangkaian curi pangan warga lapar, rayu pakai pangan
  yang sama, ajak ikut gagal, beri biasa tetap gagal selama
  ingatan ambil hidup, berhasil lagi sesudah ingatan itu hilang.
- M2 bekal pengikut lahir dari lumbung desanya sendiri. Tas
  pengikut diisi sampai dua porsi saat kumpul sore dan saat
  bekal diminta, tiap porsi memotong stok desa 1. Lantai stok
  30 menjaga cadangan di atas ambang krisis 22, desa krisis
  tidak mengisi tas, aid tetap sekali sehari dan penolakan
  lapar, krisis, faksi tetap jalan sebelum isi ulang. Tes
  alami tanpa menyuntik follower.food: food awal 0, tas penuh
  dua porsi 6 dari 6 hari kumpul, bekal bisa diminta nyata,
  permintaan kedua hari sama ditolak.
- M3 festival tidak selalu jadi alami. Inflow lumbung
  diturunkan: panen pagi 0,45 per warga kali faktor musim
  (dulu 20 rata per desa), hasil kerja petani 0,5 (dulu 1,6),
  makan dari lumbung 0,36 (dulu 0,3), stok awal A 68 B 40.
  Ambang dan biaya per desa skala populasi: A ambang 86 biaya
  50, B ambang 72 biaya 36, sisa minimal 36 tetap di atas
  ambang krisis 22, desa krisis tidak berpesta. Probe alami
  Sim30 dua seed stok penutupan hari 15: seed 20261216 A 85,6
  B 75,3, seed 777 A 82,8 B 47,7. Dulu 118 sampai 120 mentok
  cap. Di A seed pertama urunan 1 porsi persis menentukan
  85,6 ke ambang 86. Fixture batas 85 tambah 1 berhasil sisa
  36, 86 kurang 1 batal, B 72 berhasil sisa 36, B 71 batal.
- M4 save rusak semantik jatuh ke backup. Validator
  save_manager sekarang cek tipe semua field bersarang yang
  dibaca from_dict: dictionary per desa, reputasi, festival,
  rumor, gelar, kronik, klaim, height deltas, ingatan, path,
  dan field person serta building. Tes 14 korupsi semantik,
  termasuk field_by_village string, semuanya pulih dari
  backup, restore nol crash, autosave sesudah pulih tidak
  menimpa backup bagus dengan file rusak.
- Minor: sheet festival hanya tiga pilihan pesta, baris
  ajak bekal rawat hanya dari konteks warga, sheet didedupe
  nol baris ganda. Rantai pengikut A ikut B ikut C di save
  ditolak saat load, tautan B ke C tetap sah. Pembuka README
  ini diperbarui, bangun dan hancurkan sudah ada sejak fase 5.
- Uji: test_sim 144, test_input semua lulus, test_dialogue 44,
  test_festival 41, test_apprentice 41, test_followers 51,
  test_succession 30, test_resume 79, semua nol FAIL, Sim30
  dua seed 20261216 dan 777 bersih. Screenshot warga dan
  sheet kuil v0.3.1 dilihat sendiri. Render software bukan
  bukti performa HP.
- Named limit tersisa: spawn warga dan makhluk bebas, kuasa
  dewa penuh, warga membangun mesin, kesetaraan NPC penuh,
  perseteruan keluarga, politik kuil bengkel penuh, kalender
  pesta, percakapan panjang di luar tuduhan Ambil, pose
  keseharian, kultus berkubu dan balas dendam, autosave satu
  slot satu backup tanpa muat mundur catch-up maksimal satu
  hari, gerbang konten NSFW keputusan terpisah pemilik tidak
  dibangun. Status menunggu uji HP fisik.

## v0.3.2 (code 17) fix sempit M4 sisa

- Re-review 0.3.1 membuktikan M1 M2 M3 beres, M4 sisa dua
  korupsi semantik yang lolos validator lalu script error
  saat main. Keduanya sekarang ditolak dan jatuh ke backup.
- Reputation array pendek, misalnya warga:1 berisi satu
  angka, ditolak. Empat sumbu takut hormat sayang utang
  dibaca indeks 0 sampai 3, jadi panjang di bawah 4 tidak
  sah. Sebelumnya lolos cek angka lalu error saat bicara.
- Village di luar A dan B ditolak untuk person, building,
  tension_village, dan record festival termasuk kuncinya.
  Sebelumnya village X lolos cek tipe string lalu update
  kebutuhan membaca stok desa kunci X berulang kali.
- Regresi di test_resume: dua kasus itu plus varian village
  building, tension, dan festival jatuh ke backup, dunia
  pulih bisa bicara, teks reputasi jalan, update kebutuhan
  jalan, nol script error, autosave sesudah pulih tidak
  menimpa backup bagus.
- Uji: test_sim 144, test_input 57, test_dialogue 44,
  test_festival 41, test_apprentice 41, test_followers 51,
  test_succession 30, test_resume 99, semua nol FAIL dan
  nol script error, Sim30 dua seed 20261216 dan 777 bersih.
- Named limit: nilai relations berupa string tidak ditolak
  karena relations tidak dibaca kode mana pun, hanya tipe
  dictionary yang dicek.
- UI tidak disentuh di rilis ini, tampilan sama dengan
  0.3.1. Status menunggu uji HP fisik.

## v0.3.3 (code 18) Vulkan Mobile dan fix lag

- Renderer diganti dari GL Compatibility OpenGL ES ke Mobile
  Vulkan. MSAA 3D turun 4x ke 2x, shadow directional 2 split
  1024 jarak 130, atlas positional 512.
- Mesh statis code-drawn digabung static batcher vertex-color,
  bangunan fadeable per root, sisa dunia per sel grid 4x4,
  badan chibi per pivot animasi. Emissive, terrain, jalan,
  plaza, roda gigi, kristal, dan MultiMesh tidak digabung.
- NPC interpolasi snapshot antar tick sim 0,5 detik, makhluk
  kuno smoothing sudut dengan snap lompatan waktu, teks HUD
  dibangun ulang maksimal 4x per detik.
- Profiling mesin software render skenario sama kamera
  karakter 640x360: draw call 4123 ke 477, node 1590 ke 737,
  primitif 787664 ke 357328, objek digambar 4256 ke 610.
  Angka mesin bukan bukti FPS HP. Vulkan tidak bisa jalan di
  VM build karena tidak ada ICD, screenshot verifikasi memakai
  override GL Compatibility dan visual sama.
- Uji semua suite nol FAIL, simulasi 30 hari bersih.
  Status menunggu uji HP fisik FPS dan gerak NPC.

## v0.4.0 (code 18) Paket A dan arah seni D terkunci

- Arah seni D gabungan terkunci pemilik 17 Desember 2026:
  fondasi miniatur kayu dicat bersih, jejak hidup buku cerita
  dari kebun, kain jemuran, lapak bergaris, baki dagangan, dan
  jalur aus ke kuil bengkel lapak, dua kutub cahaya teal rune
  kuil lawan oranye api bengkel dan lentera, warga di pusat,
  medieval magic steampunk makhluk kuno campur kedua desa.
  Sumur terbuka dengan air dan ember, alas miniatur di kaki
  warga, profesi terbaca dari caping, selempang pendeta, apron
  bengkel, tas pedagang, dan selempang kepala desa.
- A1 sasaran terkunci ID sejak konteks tampil, penanda cincin
  dan penunjuk di badan atau struktur, tap badan memilih di
  kerumunan, orang lewat tidak mengambil alih, sasaran pergi
  atau berubah membatalkan aksi nol biaya nol waktu.
- A2 semua tombol preview jujur dari aturan eksekusi: Rawat
  nama pasien dengan biaya badan penyembuh, Minta Dirawat nama
  penyembuh, tidur jam bangun dan bayaran atau utang, ritual
  sesaji 60 menit tanpa cooldown dari tap kosong, stok pesta
  persis satu desimal dan porsi kurang, makhluk 2 pangan,
  bangun biaya kayu dan menit persis, upah bantu tertulis.
- A3 hasil tindakan antrian pesan tidak tertimpa, duplikat
  digabung, teks panjang dapat waktu baca, penerima dan angka
  perubahan tampil sebagai teks melayang dan cincin di lokasi
  nyata, titik sambaran petir diperlihatkan, bekal berpindah
  terlihat dari pemberi ke penerima.
- A4 plaza fokus: kepala lampu lebih kecil dan ikut fade
  kamera, atap sumur mengecil, jam HUD dan matahari satu
  sumber diblend pagi senja malam termasuk dekat warga,
  alas miniatur membuat kaki terbaca menapak.
- A5 HUD rapi 16:9 dan layar lebar: ikon Kronik Gelar Dewa
  Karakter beda bentuk dengan caption beralas kontras, sheet
  menyembunyikan kluster di belakangnya, judul deskripsi wrap
  dan kolom biaya terpisah, stok tas dan desa bernama terpisah
  di kartu status, Debug tetap terlihat.
- A6 sapaan warga nyata dekat badan sejak menit awal, kartu
  panduan bicara, bantu upah pertama, makan, calon tempat
  tidur, tombol Abaikan sekali dan save lama tidak mengulang
  tutorial.
- A7 bekas aksi utuh: sembunyi struktur terikat building_id
  dan idempoten, hancur lapak tidak menghilangkan rumah
  sebelah, bekas kuil bengkel rumah lapak sumur tidak
  menawarkan layanan dan tidak solid di navigasi, bayangan
  titik bangun cocok arah hadap dan orbit, jalan plaza jejak
  duduk ulang sesudah terrain berubah.
- Determinisme sim dan save lama dijaga: tidak ada undian
  dekorasi baru di jalur RNG layout, skema save tetap v9,
  field onboarding baru toleran untuk save lama.
- Verifikasi v0.4.0: test_sim 144, test_dialogue 44,
  test_festival 41, test_apprentice 41, test_followers 51,
  test_succession 30, test_paket_a 38, test_resume 99
  termasuk Sim30 seed 20261216 dan 777, test_input ALL TESTS
  PASS, semua 0 FAIL. Profiling render perangkat lunak
  kamera karakter desa A: draw call rata-rata 275, node 875,
  primitif 433859, objek digambar 419. Angka mesin ini bukan
  FPS HP. Screenshot pagi senja malam dewa dan sheet kuil
  dicek visual terhadap arah D terkunci.

## v0.4.1 fix round review

- Validasi jenis lock per aksi lewat satu pintu: ritual dan
  ramal hanya kuil, pompa hanya sumur, tidur hanya rumah atau
  kuil, bantu hanya tempat kerja sah atau warga, hancurkan
  hanya struktur yang view-nya bisa hilang. Preview dan
  eksekusi memakai resolver yang sama, sasaran eksplisit dari
  baris sheet tidak diganti tetangga.
- Hasil aksi terstruktur berisi ok, alasan, dan biaya. Aksi
  gagal nol efek, nol waktu, nol onboarding. Ramal kedua,
  bantu cooldown, dan uap cooldown diuji sebagai regresi.
- Bantu mengikuti lock orang dan tempat, pasien Rawat dikunci
  sejak sheet, jarak preview dan eksekusi diseragamkan.
- Marker mengikuti node view warga dengan cincin dan ujung
  emas, pill Dekat panel gelap kontras, tap badan mengecek
  HUD dan bangunan penghalang lewat raycast.
- Sheet terbuka dibangun ulang saat preview berubah dan sim
  dibekukan selama sheet terbuka. Baris tidak ok redup,
  disabled, alasan terbaca.
- Antrian pesan berprioritas, hasil lokal dan luka tidak
  dibuang event dunia. Hujan dan petir beda efek, float dan
  transfer memakai posisi saat aksi dimulai.
- Greeter onboarding dan milestone bicara, bantu, makan,
  tidur disimpan di save dan bebas urutan. Tahap tidur tidak
  merebut lock pemain.
- Sumur cincin terbuka dengan air terlihat, kepala lampu dan
  batu pijakan mengecil, kebun dan jemuran anak root rumah,
  ladang hancur view-nya hilang, tanah naik dan turun
  mengikuti arah hadap sesuai preview.
- Kamera dewa memuat pulau utuh di 16:9, kartu status ringkas,
  Debug tetap terlihat keputusan pemilik.
- Verifikasi v0.4.1: test_sim 144, test_dialogue 44,
  test_festival 41, test_apprentice 41, test_followers 51,
  test_succession 30, test_paket_a 74, test_resume 99
  termasuk Sim30 seed 20261216 dan 777, test_input ALL TESTS
  PASS, semua 0 FAIL. Profiling render perangkat lunak
  kamera karakter desa A: draw call rata-rata 273, node 876,
  primitif 417185, objek digambar 526. Angka mesin ini bukan
  FPS HP. Screenshot dewa pagi, marker pagi dan malam dua
  warga, sumur pagi, dan sheet kuil dicek visual.

## v0.4.2 grid ikon dan aksi fisik beranimasi

- Vonis HP pemilik: sheet susah di-scroll dan isinya
  kebanyakan, nebang pohon instan. Sheet Lainnya, Bangun,
  Kuasa, Dunia sekarang grid ikon padat satu layar landscape
  tanpa scroll, maksimal 12 sel 4 kolom x 3 baris, target
  sentuh jauh di atas 64px, label pendek, biaya jelas di sel.
  Ikon digambar dari bentuk dasar, bukan font emoji.
- Kategori terpangkas per konteks: Bangun 10 pilihan bangun,
  Kuasa dan Dunia hanya kata kerja relevan di tempat itu,
  Lainnya konteks ditambah acara khusus dengan cap 12 sel.
  Sel tidak ok redup, ditap menampilkan alasan lengkap di
  toast, nol aksi terkirim, sheet tetap terbuka.
- Panel Kronik, Gelar, Faksi boleh scroll dan sekarang bisa
  didrag sentuh mulus dengan inersia. Isi panel mouse_filter
  IGNORE, drag ditangani HUD hanya di area scroll, tombol
  tab dan tutup tetap normal.
- Aksi fisik berdurasi dan beranimasi badan: nebang pohon
  3,4 detik ayunan kapak beberapa kali, pohon goyang makin
  keras lalu tumbang, baru kayu masuk inventori. Bangun
  2,2 sampai 3,6 detik dengan perancah dan struktur naik
  bertahap, hancurkan struktur goyang, gali tanah sekop,
  bantu kerja palu. Progress bar dan label di HUD.
- Sim baru berkomitmen sesudah animasi selesai lewat
  resolver dan do_action yang sama, jadi hasil, biaya,
  saksi, dan waktu game tetap jujur. Bergerak, membuka
  sheet atau panel, atau menyela aksi cepat membatalkan
  tanpa hasil dan tanpa biaya, pohon asli dipulihkan
  persis. Sasaran berubah saat commit batal nol biaya.
  Aksi sosial dan kuasa tetap cepat. Skema save tidak
  berubah, tidak ada migrasi.
- Verifikasi v0.4.2: test_sim 144, test_dialogue 44,
  test_festival 41, test_apprentice 41, test_followers 51,
  test_succession 30, test_paket_a 74, test_resume 99
  termasuk simulasi 30 hari, test_input ALL TESTS PASS,
  test_grid_work 28 PASS, semua 0 FAIL. Profiling render
  perangkat lunak save segar kamera karakter desa A:
  draw call rata-rata 273, node 884, primitif 417161,
  objek digambar 526. Angka mesin ini bukan FPS HP.
  Screenshot grid Bangun, grid Lainnya warga, nebang
  tengah animasi, dan panel kronik dicek visual.
