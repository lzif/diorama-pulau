# Diorama Pulau 0.9.0 · Kendali dari sasaran

## Pilih sasaran dulu (noun-first)

Cari orang atau benda dulu. Ketuk warga, bangunan, pohon atau makhluk di dunia untuk membuka lembar miliknya. Cincin di dunia dan nama di papan kanan bawah menunjukkan **sasaran**. Papan nama juga membuka lembar yang sama jika badan sulit disentuh. Jarak tiap tindakan berbeda, maka nama tidak menjanjikan bahwa semua aksi sudah dekat. Kondisi yang sama menentukan kesiapan tombol dan hasil eksekusi. Saat lembar dibuka, bingkai kamera bergeser bila perlu agar sosok pilihan tetap terlihat di kiri. Saat ditutup, bingkai kembali.

Satu tombol teal besar di bawah nama menjalankan aksi ringan yang relevan. Contohnya Bicara pada warga, Bantu Kerja di ladang atau Tidur di rumah. Saat menghadap lahan, buka pilihan lahan. Saat memilih pohon atau struktur, buka lembar sebelum merobohkan. Pemain bisa melihat upah, waktu, bayaran, alasan gagal dan dampak sebelum memilih. Panduan awal bisa disisihkan. Ketika panduan mengarahkan Makan dari tas, nama sasaran tetap bisa diketuk untuk membuka pilihan orang itu.

Jempol kiri menggerakkan analog mengambang. Ketukan singkat di kiri di luar cakram analog tetap bisa memilih sasaran. Seret di luar zona analog untuk orbit dan cubit untuk zoom. Pesan sesaat dan kemajuan kerja tembus sentuhan. Informasi penting berada di atas. Di luar panduan dan umpan balik peristiwa, peringatan muncul saat lapar mencapai 80, lelah mencapai 85 atau badan turun di bawah 60. Peringatan menghilang saat kondisi pulih. Angka badan, isi tas, persediaan desa dan jam lengkap tersedia saat jeda.

## Jeda dan mode

- **Jeda** di kanan atas menghentikan simulasi dan gerak. Dari sini pilih Diri, Bangun, Kuasa atau Kamera Dewa. Buka Kronik, Gelar dan Faksi seperti halaman buku catatan desa. Susun teksnya saat halaman dibuka. Suara, ukuran tombol biasa atau besar dan Debug juga di sini. Ukuran tersimpan antarsesi untuk Jeda, nama sasaran dan aksi primer. Debug tetap menyediakan Pagi, Senja, Malam, loncat jam, ketegangan, mati, bangun, simpan dan angka uji.
- **Bangun** memakai warna bengkel. Kamera mendekat ke arah hadap badan, termasuk bila masuk dari Dewa. Cek stok kayu di judul, lalu pilih rancangan atau perubahan tanah. Periksa bayangan di depan badan, biaya dan titiknya, lalu pasang atau batal. Tidak ada bayangan bangunan ketika menjelajah. Kerja fisik dimulai sesudah konfirmasi, gerak membatalkannya tanpa biaya.
- **Kuasa** memakai warna kuil. Delapan pilihannya dibagi rata dalam dua halaman. Baca sasaran, akibat dan biaya sebelum melepaskan kuasa. Perintah untuk makhluk, kuil dan orang juga tersedia di tempat yang relevan.
- **Kamera Dewa** menampilkan pulau dengan jalan pulang ke Karakter. Orbit, cubit dan ketuk sasaran tetap berlaku. Analog hilang selama melihat pulau. Kerja fisik mengembalikan kendali Karakter agar pemain bisa bergerak untuk membatalkan.
- Lembar sasaran dan mode pilihan menghentikan simulasi selama dibaca. Tutup untuk kembali. Halaman memuat paling banyak enam pilihan dalam dua kolom tetap dengan nomor halaman dan tombol maju atau mundur. Bila tinggi area aman kurang dari 666 satuan layar, empat pilihan per halaman. Judul, Tutup dan navigasi tetap di posisi yang sama sampai halaman terakhir. Daftar tidak terpotong saat pesta, tuduhan, pengikut dan penyembuh hadir bersamaan. Pilihan dasar mendahului tambahan situasional.

## Janji ketika menyentuh

1. Saat jari turun, simpan identitas jari, aksi, ID orang, ID bangunan dan desa dari pratinjau. Bekukan nama, urutan dan isi tombol sampai lepas atau batal. Pemilihan dunia juga mengenali gerakan seret dan cubit. Saat lepas, cek kembali identitas pelaku, sasaran, tindakan, biaya dan jenis upah. Jika berubah, batalkan tanpa biaya. Contohnya pompa yang padam sendiri saat Matikan ditekan harus tetap padam.
2. Ketuk lalu lepas di dalam tombol untuk tindakan ringan. Tombol yang belum siap benar-benar nonaktif. Alasannya terbaca langsung. Pratinjau kosong berarti belum siap.
3. Tanda **Tahan** dan kemajuan isi menyertai tindakan berisiko. Tahan minimal 0,8 detik sampai penanda kartu berubah menjadi **Lepas**, lalu lepas di dalam untuk menyetujui sekali. Perintah mematikan pemain di Debug juga meminta tahan. Lepas cepat, geser keluar atau kehilangan fokus membatalkan. Peringatan irigasi putus permanen harus terlihat sebelum menghancurkan sumur atau ladang.
4. Pindah halaman hanya lewat navigasi yang disengaja. Perubahan biaya atau kesiapan memperbarui sel di tempat. Satu jari lain tidak dapat menukar sasaran, membalik halaman atau menyelesaikan tahan.

## Peta 43 aksi lama

Dua pintu lama, Dunia dan Lainnya, digantikan nama sasaran serta pilihan di Jeda. Nama warga membuka tindakan sosial. Sumur yang terjangkau juga bisa dioperasikan dari lembar warga dekat sumur. Lahan menyediakan pintasan Bangun. Pilihan pesta ikut muncul di lembar sasaran dan Diri saat pesta aktif di sekitar pemain.

Kolom terakhir menyebut ID simulasi yang perlu ditahan. ID lain dalam baris yang sama memakai ketuk, kecuali penempatan yang meminta konfirmasi.

| Sasaran atau jalur | Aksi yang tersedia | Tahan |
| --- | --- | --- |
| Warga | `bicara`, `bantu`, `beri-makanan`, `beri-kayu`, `ambil-makanan`, `ambil-kayu`, `luruskan`, `mengaku`, `pukul` | `ambil-makanan`, `ambil-kayu`, `mengaku`, `pukul` |
| Warga yang menuduh | `bohong`, `rayu`, `ancam` | `bohong`, `ancam` |
| Warga sesuai keahlian dan ikatan | `minta-rawat`, `ajak-ikut`, `minta-bekal`, `titip-penerus` | — |
| Pesta yang sedang berlangsung di sekitar pemain | `urunan-pesta`, `ambil-jatah`, `abaikan-pesta` | `ambil-jatah` |
| Jeda → Diri, rumah atau kuil untuk tidur | `makan`, `tidur` | — |
| Kuil, bengkel, ladang, lapak atau sumur | `bantu`, juga `pompa` di sumur | — |
| Struktur, pohon atau lahan dengan struktur dalam jangkauan | `hancurkan` termasuk menebang | `hancurkan` |
| Kuasa → langit | `kuasa` atau Ubah Cuaca | `kuasa` |
| Kuasa atau kuil | `ritual`, `ramal` | — |
| Kuasa atau warga | `sembuh`, `uap` | `uap` |
| Makhluk kuno atau Kuasa | `beri-makhluk`, `sembah`, `buru` | `buru` |
| Bangun → rancangan | `bangun-pagar`, `bangun-peti`, `bangun-pohon`, `bangun-rumah`, `bangun-alat`, `bangun-gudang`, `bangun-menara`, `bangun-tembok`, `bangun-mesin`, `bangun-tambang` | — |
| Bangun → tanah | `tanah-naik`, `tanah-turun` | — |

## Bentuk dan warna

Papan kayu gelap dengan tepi potongan madu, lis tipis dan bayangan pendek memberi ketebalan miniatur. Cat teal kuil memandu aksi utama. Oranye bengkel menandai alat dan bangunan. Pigmen bata hangat serta kata Tahan menandai risiko. Huruf krem di atas kayu dan tinta cokelat di atas kertas terang menjaga keterbacaan pagi dan malam. Pakai ikon gambar sederhana, pasak dan gurat kayu secukupnya. Hindari panel kaca, deret penghitung permanen dan titik merah. Jaga bagian tengah pulau terlihat.

## Pemeriksaan

- `tests/test_world_pick.gd` mengirim event sentuh dan mouse ke dunia. Cek sasaran yang berpapasan, terhalang, menjauh, berganti pekerjaan atau mati, termasuk cubit cepat dan pompa yang padam saat disentuh.
- `tests/test_action_sheet.gd` menelusuri halaman sampai ID terakhir. Periksa teks, inset, penanda tahan, navigasi, bayangan, pembatalan dan konfirmasi.
- `tests/test_ui_090.gd` memeriksa tombol primer, sebelas aksi tahan, pesan panjang, analog, Jeda, kamera, pengaturan dan kapan Kronik disusun.
- Pada HP, ulangi dari instalasi lama dengan simpanan yang sudah terisi. Coba menggerakkan analog sambil mengetuk tindakan, membatalkan tahan saat aplikasi berpindah ke latar, dan menempatkan pagar setelah keluar dari Dewa. Periksa tepi layar, ukuran tombol, suara serta kelancaran kamera.
