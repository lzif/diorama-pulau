# Audit Gabungan Diorama Pulau 21 Des 2026

Sumber: AUDIT-UI-2026-12-21.md (lane E, 4b57725) dan AUDIT-SISTEM-2026-12-21.md (lane A, 6c91f71).
Kriteria Luki: easy to learn, hard to master. Tidak hard dari awal.
Status: menunggu lock Luki. Nol implementasi dari dokumen ini sebelum lock.

## Vonis satu kalimat

Simulasinya dalam, pintu masuknya yang sloppy: pemain baru disambut 14 pilihan,
panduan yang bertabrakan dengan tombol utama, dan konsekuensi termahal yang
justru tersembunyi di jalur cepat. Game ini hard dari awal bukan karena
sistemnya rumit, tapi karena semua sistem ditagih dipahami di menit pertama.

## Temuan gabungan terberat

1. Sapaan pertama membuka 14 pilihan sebelum pemain melangkah. Beri, Ambil,
   Janji, Bantu semua tampil sebelum pemain tahu siapa dia dan kenapa cari bekal.
2. Panduan melawan tombol utama: panduan menyuruh cek upah, Bantu langsung
   menjalankan kerja 45 menit yang bisa tanpa upah. Upah pertama bisa dimakan
   otomatis (lapar di atas 82) sampai tas kosong dan langkah Makan tidak selesai.
3. Jalur cepat menyembunyikan akibat termahal: peringatan saksi Ambil dan
   putusnya irigasi permanen Hancurkan Sumur hilang di tombol cepat. Primer
   Tidur memotong deskripsi sampai bagian utang hilang.
4. Semua mode dan Debug terbuka sejak menit pertama, nol penguncian bertahap.
   Ubah Cuaca bisa menyambar pemain Badan -18 sebelum paham bara/percaya.
5. Kronik bisa bilang kembali aman saat krisis masih aktif; penghitung tiga
   aksi menentukan pemulihan, bukan stok nyata.

## Daftar gabungan buang/pindah/pertahankan, urut dampak

1. PINDAH Beri/Ambil/Janji/Bantu dari sapaan pertama ke konteks relevan.
2. PINDAH upah, biaya, risiko, peringatan saksi/permanen ke semua jalur di
   titik persetujuan aksi, tampil utuh tidak kepotong.
3. BUANG arahan panduan yang bersaing dengan primer; panduan dan primer satu suara.
4. PINDAH makan otomatis jadi pilihan terlihat.
5. BUANG kolom shortcut mode dari HUD awal dan Debug dari menu pemain.
   Bangun dikenalkan saat kayu pertama, Kuasa di kuil/kebutuhan desa,
   Kronik ke Jeda saat catatan pertama.
6. BUANG geser titik bangun yang tidak bertahan sampai Pasang.
7. BUANG penghitung tiga aksi sebagai penentu pemulihan krisis.
8. BUANG Titip Penerus, Luruskan generik, Peti, Ramal statis, Abaikan Pesta.
9. PERTAHANKAN pasar dua desa, Janji Seporsi, ransum mangkuk, pesta sebagai inti.
10. Item sesudah lock: loading screen Godot diganti identitas Diorama Pulau.

## Onboarding bertahap gabungan

1. Menit 0-2: gerak, kamera, satu lapar, kenali tokoh dan desa.
2. Sesi pertama: sapa satu warga, cari upah (primer Lihat upah dulu), pakai bekal.
3. Berikutnya: barter, pasar dua desa, Janji Seporsi, ransum, memberi.
4. Hari awal: bangun saat kayu pertama, hancurkan, pompa, industri, makhluk, cuaca.
5. Setelah riwayat sosial: kronik, rumor, faksi, gelar, pengikut.
6. Setelah pulau punya sejarah: festival, magang, kematian wajah baru, suksesi.

Prinsip: yang bertahap adalah perhatian dan pilihan yang ditonjolkan.
Kebebasan sandbox tetap sejak awal lewat Jeda, Semua fitur.

## Roast audit ini sendiri

- Kedua lane audit statis: web build baru masuk repo di tengah audit
  (08a1438), tidak ada lane yang benar-benar memainkan game. Klaim menit 0-10
  adalah bacaan kode dan screenshot, bukan pengalaman pemain. Sebelum lock,
  satu putaran main web 10 menit bisa membatalkan atau menguatkan vonis ini.
- Daftar buang berani di item kecil (Peti, Ramal) tapi tidak menyentuh
  pertanyaan terbesar: apakah 43 kata kerja itu sendiri terlalu banyak.
  Audit memindahkan beban, belum mengurangi beban total.
- Onboarding 6 tahap berisiko jadi rel tutorial yang mengkhianati janji
  sandbox bebas. Pagarnya sudah ditulis (Semua fitur tetap terbuka), tapi
  implementasi harus membuktikan pemain bisa mengabaikan panduan sepenuhnya.
- Tidak ada angka: tidak ada target terukur, misalnya pemain baru mencapai
  upah pertama dalam berapa menit, atau berapa pilihan maksimal per layar.
  Tanpa angka, polish berikutnya tidak bisa dinyatakan lulus.
- Easy to learn dinilai, hard to master hampir tidak: tidak ada audit apakah
  kedalaman sistem benar-benar memberi mastery, atau cuma banyak tombol.
