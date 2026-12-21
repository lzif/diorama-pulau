# Tiket Implementasi Audit Terkunci 21 Des 2026

Sumber: AUDIT-GABUNGAN-2026-12-21.md, dikunci Luki 21 Des 18:40 WIB.
Kriteria: easy to learn, hard to master. Tidak hard dari awal.
Prinsip: yang bertahap perhatian dan pilihan yang ditonjolkan, kebebasan
sandbox tetap sejak awal lewat Jeda, Semua fitur.

## Tiket

- [x] T1 Sapaan pertama ramping: Beri/Ambil/Janji/Bantu pindah dari sapaan
  pertama ke konteks relevan. Sapaan pertama maksimal Bicara plus satu aksi
  kontekstual. Pemain baru tidak disambut 14 pilihan.
- [x] T2 Upah/biaya/risiko di titik persetujuan: semua jalur aksi, termasuk
  tombol cepat, menampilkan upah, biaya, durasi, peringatan saksi, dan
  akibat permanen utuh tidak kepotong sebelum pemain menyetujui.
  Bantu tidak langsung kerja tanpa upah terlihat. Primer Tidur tidak
  memotong deskripsi utang.
- [x] T3 Panduan satu suara dengan primer: buang arahan panduan yang
  bersaing dengan tombol utama.
- [x] T4 Makan otomatis jadi pilihan terlihat: tidak ada makan otomatis
  diam-diam yang mengosongkan tas. Pemain memilih sendiri.
- [x] T5 Shortcut mode bertahap: kolom shortcut mode keluar dari HUD awal.
  Bangun dikenalkan saat kayu pertama, Kuasa di kuil atau kebutuhan desa,
  Kronik ke Jeda saat catatan pertama. Semua fitur tetap terakses lewat Jeda.
- [x] T6 Debug keluar menu pemain: Debug tidak tampil di menu pemain normal.
- [x] T7 Buang Titip Penerus, Luruskan generik, Peti, Ramal statis,
  Abaikan Pesta. Kata kerja dan katalog bersih dari kelimanya, save lama
  tetap terbaca.
- [x] T8 Onboarding 6 tahap: gerak/kamera/satu lapar; sapa dan upah;
  barter/pasar/Janji/ransum/memberi; bangun/industri/makhluk/cuaca;
  kronik/rumor/faksi/gelar/pengikut; festival/magang/kematian/suksesi.
  Panduan bisa diabaikan sepenuhnya, sandbox bebas sejak awal.
- [x] T9 Loading screen identitas sendiri: boot splash Godot diganti
  identitas Diorama Pulau, bukan tulisan Godot.
- [x] T10 Kronik jujur saat krisis: kronik tidak bilang kembali aman saat
  krisis masih aktif. Pemulihan ditentukan stok nyata, bukan penghitung
  tiga aksi.
- [x] T11 Geser titik bangun bertahan sampai Pasang.

## Syarat rilis

- Tes semua suite hijau, regresi baru untuk tiket di atas.
- Web build dimainkan beneran di browser box, alur menit 0-10.
- Screenshot matriks semua mode dan kondisi, dibuka dan diperiksa sendiri,
  cacat terlihat adalah blocker.
- Versi berikut 0.13.0, versionCode naik dari 35, signing sama,
  author lzif noreply.
- Pasar dua desa, Janji Seporsi, ransum, pesta dipertahankan sebagai inti.
