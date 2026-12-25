# Diorama Pulau 0.13.0 · Kendali dari sasaran

## Pilih sasaran dulu (noun-first)

Ketuk warga, bangunan, pohon atau makhluk di dunia untuk membuka lembar
miliknya. Cincin menandai sasaran. Kamera bergeser seperlunya agar
sasaran tetap terlihat di kiri. Saat mendekati sasaran dalam mode
Interaksi, panel kanan menampilkan nama warga. Saat sapaan pertama,
**Bicara** menjadi satu-satunya ajakan. **Lihat upah** membuka kartu
persetujuan sebelum Bantu Kerja. Sesudah bekerja, pemain bisa menyimpan
upah atau memilih **Makan**. Jika ingin langsung menjelajah, **Abaikan**
menyembunyikan panduan. Semua tindakan tetap dapat dijangkau lewat
**Jeda → Semua fitur**, termasuk **Sasaran**.

Di pasar, ketuk tenda atau panji gandum. Lembar dan panel cepat menampilkan
stok desa serta isi tas. Panji muncul saat desa mampu membayar 2 kayu
untuk 2 pangan. Lihat [aturan Pasar Dua Desa](godot-diorama/README.md).
Tindakan barter terikat ID lapak. Harga, stok dan risiko terhadap
pesta diperiksa ulang saat jari diangkat.

Pada warga lapar tanpa bekal, tas pemain kosong memunculkan **Janji
Seporsi** sebagai tindakan kontekstual setelah perkenalan. Kartu memuat tenggat serta risiko ingkar dan meminta
tahan. Janji aktif muncul ringkas di bawah jam; **Beri Pangan** pada
penerima menepatinya. Tidak ada panel quest. Panel Interaksi dibatasi
22% lebar termasuk pada pengaturan ukuran Besar.

Jempol kiri menggerakkan analog mengambang. Ketukan singkat di kiri di luar
cakram analog tetap bisa memilih sasaran. Seret di luar zona analog untuk
orbit dan cubit untuk zoom. Pesan sesaat dan kemajuan kerja tembus sentuhan.
Jam berada di atas panduan dan pesan. Bar badan, lapar dan lelah tampil di
kiri. Angka lengkap tersedia saat jeda.

## Jeda dan mode

- Pada layar dengan tinggi minimal 1,6 kali lebar, perbesar HUD, kontrol halaman dan kartu sasaran. Pisahkan panduan dan kabar di kiri dari aksi cepat di kanan. Dalam pandangan Dewa letakkan Ke Karakter tepat di bawah Jeda.
- **Jeda** di kanan atas menghentikan simulasi dan gerak. Pilih Diri atau buka Semua fitur untuk Bangun, Kuasa dan Kamera Dewa. Buka Kronik, Gelar dan Faksi seperti halaman buku catatan desa. Susun teksnya saat halaman dibuka. Pengaturan menyimpan ukuran UI, suara, sensitivitas kamera dan tampilan FPS antarsesi. Pintasan muncul setelah mendapat kayu, mendekati kuil atau melihat kebutuhan desa, dan mendapat catatan pertama.
- **Bangun** memakai warna bengkel. Kamera mendekat ke arah hadap badan, termasuk bila masuk dari Dewa. Cek stok kayu di judul, lalu pilih rancangan atau perubahan tanah. Geser bayangan, periksa biaya dan titiknya, lalu pasang atau batal. Untuk pagar, gunakan Putar 90° atau pilih 2 titik lalu ketuk kedua ujung atau seret di tanah. Ulang memilih titik awal baru. Sumbu kembali ke segmen biasa. Cek panjang, sudut, biaya dan alasan jika Pasang terkunci. Waktu berjalan di mode ini. Tidak ada bayangan bangunan ketika menjelajah. Kerja fisik dimulai sesudah konfirmasi, gerak membatalkannya tanpa biaya.
- **Kuasa** memakai warna kuil. Tujuh pilihannya dibagi dalam dua halaman. Baca sasaran, akibat dan biaya sebelum melepaskan kuasa. Perintah untuk makhluk, kuil dan orang juga tersedia di tempat yang relevan.
- **Kamera Dewa** menampilkan pulau dengan jalan pulang ke Karakter. Orbit, cubit dan ketuk sasaran tetap berlaku. Analog hilang selama melihat pulau. Kerja fisik mengembalikan kendali Karakter agar pemain bisa bergerak untuk membatalkan.
- Lembar sasaran, Diri dan Kuasa menghentikan simulasi selama dibaca. Tutup untuk kembali. Bangun dan Kuasa memakai deret kartu di bawah, dua kolom pada layar portrait tinggi. Tempatkan Jeda di atas pemain pada layar tersebut. Lembar sasaran memuat paling banyak empat pilihan dalam dua kolom tetap dengan nomor halaman dan tombol maju atau mundur. Judul, Tutup dan navigasi tetap di posisi yang sama sampai halaman terakhir. Daftar tidak terpotong saat pesta, tuduhan, pengikut dan penyembuh hadir bersamaan. Pilihan dasar mendahului tambahan situasional.

## Janji ketika menyentuh

1. Saat jari turun, simpan identitas jari, aksi, ID orang, ID bangunan dan desa dari pratinjau. Bekukan nama, urutan dan isi tombol sampai lepas atau batal. Pemilihan dunia juga mengenali gerakan seret dan cubit. Saat lepas, cek kembali identitas pelaku, sasaran, tindakan, biaya dan jenis upah. Jika berubah, batalkan tanpa biaya. Contohnya pompa yang padam sendiri saat Matikan ditekan harus tetap padam.
2. Ketuk lalu lepas di dalam tombol untuk tindakan ringan. Tombol yang belum siap benar-benar nonaktif. Alasannya terbaca langsung. Pratinjau kosong berarti belum siap.
3. Tanda **Tahan** dan kemajuan isi menyertai tindakan berisiko. Tahan minimal 0,8 detik sampai penanda kartu berubah menjadi **Lepas**, lalu lepas di dalam untuk menyetujui sekali. Lepas cepat, geser keluar atau kehilangan fokus membatalkan. Peringatan irigasi putus permanen harus terlihat sebelum menghancurkan sumur atau ladang.
4. Pindah halaman hanya lewat navigasi yang disengaja. Perubahan biaya atau kesiapan memperbarui sel di tempat. Satu jari lain tidak dapat menukar sasaran, membalik halaman atau menyelesaikan tahan.

## Peta 45 aksi

Seusai perkenalan, ketuk warga atau pilih Lainnya pada panelnya untuk tindakan sosial. Sumur yang terjangkau juga bisa dioperasikan dari lembar warga dekat sumur. Bangun tersedia di Semua fitur. Pilihan pesta ikut muncul di lembar sasaran dan Diri saat pesta aktif di sekitar pemain.

Kolom terakhir menyebut ID simulasi yang perlu ditahan. ID lain dalam baris yang sama memakai ketuk, kecuali penempatan yang meminta konfirmasi.

| Sasaran atau jalur | Aksi yang tersedia | Tahan |
| --- | --- | --- |
| Warga | `bicara`, `bantu`, `beri-makanan`, `beri-kayu`, `ambil-makanan`, `ambil-kayu`, `mengaku`, `pukul` | `ambil-makanan`, `ambil-kayu`, `mengaku`, `pukul` |
| Warga yang butuh bekal ketika tas pemain kosong | `janji-pangan`, ditepati lewat `beri-makanan` | `janji-pangan` |
| Warga yang menuduh | `bohong`, `rayu`, `ancam` | `bohong`, `ancam` |
| Warga sesuai keahlian dan ikatan | `minta-rawat`, `ajak-ikut`, `minta-bekal` | — |
| Pesta yang sedang berlangsung di sekitar pemain | `urunan-pesta`, `ambil-jatah` | `ambil-jatah` |
| Jeda → Diri, rumah atau kuil untuk tidur | `makan`, `makan-lumbung`, `tidur` | — |
| Kuil, bengkel, ladang, lapak atau sumur | `bantu`, juga `pompa` di sumur | — |
| Lapak pasar | `beli-pangan`, `jual-pangan` | `beli-pangan` hanya saat menurunkan stok melewati ambang pesta yang sedang disiapkan |
| Struktur, pohon atau lahan dengan struktur dalam jangkauan | `hancurkan` termasuk menebang | `hancurkan` |
| Kuasa → langit | `kuasa` atau Ubah Cuaca | `kuasa` |
| Kuasa atau kuil | `ritual` | — |
| Kuasa atau warga | `sembuh`, `uap` | `uap` |
| Makhluk kuno atau Kuasa | `beri-makhluk`, `sembah`, `buru` | `buru` |
| Bangun → rancangan | `bangun-pagar`, `bangun-pohon`, `bangun-rumah`, `bangun-alat`, `bangun-gudang`, `bangun-menara`, `bangun-tembok`, `bangun-mesin`, `bangun-tambang` | — |
| Bangun → jalur dan penerangan | `bangun-jalan`, `bangun-jembatan`, `bangun-lentera` | — |
| Bangun → tanah | `tanah-naik`, `tanah-turun` | — |

## Bentuk dan warna

Papan kayu gelap dengan tepi potongan madu, lis tipis dan bayangan pendek memberi ketebalan miniatur. Cat teal kuil memandu aksi utama. Oranye bengkel menandai alat dan bangunan. Pigmen bata hangat serta kata Tahan menandai risiko. Huruf krem di atas kayu dan tinta cokelat di atas kertas terang menjaga keterbacaan pagi dan malam. Pakai ikon gambar sederhana, pasak dan gurat kayu secukupnya. Hindari panel kaca, deret penghitung permanen dan titik merah. Jaga bagian tengah pulau terlihat.

## Pemeriksaan

- `tests/test_world_pick.gd` mengirim event sentuh dan mouse ke dunia. Cek sasaran yang berpapasan, terhalang, menjauh, berganti pekerjaan atau mati, termasuk cubit cepat dan pompa yang padam saat disentuh.
- `tests/test_action_sheet.gd` menelusuri halaman sampai ID terakhir. Periksa teks, inset, penanda tahan, navigasi, bayangan, pembatalan dan konfirmasi.
- `tests/test_ui_090.gd` memeriksa tombol primer, dua belas aksi tahan, pesan panjang, analog, Jeda, kamera, pengaturan dan kapan Kronik disusun.
- `tests/test_promise_ui.gd` memeriksa janji melalui sentuhan, pembatalan saat penerima menjauh, barter dan pelunasan, serta pengingat pada dua resolusi dan tiga ukuran UI.
- `tests/test_market_ui.gd` memeriksa tiga ukuran UI, dua arah barter, risiko pesta dan pembatalan saat harga berubah. `tests/test_market_stalls.gd` memeriksa panji, bagian tenda yang bisa diketuk serta penghalang di depan lapak.
- Pada HP, ulangi dari instalasi lama dengan simpanan yang sudah terisi. Coba menggerakkan analog sambil mengetuk tindakan, membatalkan tahan saat aplikasi berpindah ke latar, dan menempatkan pagar setelah keluar dari Dewa. Periksa tepi layar, ukuran tombol, suara serta kelancaran kamera.
