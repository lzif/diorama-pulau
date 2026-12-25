# Fase 5 · Badan dan pakaian Naia serta Kirana

23 Desember 2026 · `lane/e-iki-overhaul` · awal `29fc2b4`

Jalankan `godot --path godot-diorama res://naia/creator.tscn`. Pilih Naia atau Kirana di **Gaya**, lalu buka **Busana**. Pilihan **Lengkap**, **Pakaian dalam**, dan **Telanjang** berlaku untuk karakter dewasa yang dipilih. Gambar bertanda Telanjang dan detail anatomi memperlihatkan ketelanjangan bergaya anime.

![Tiga pilihan pakaian di creator](shots-badan/creator.png)

## Tampilan dari Godot

Kamera ortografis di [runway.tscn](godot-diorama/naia/runway.tscn) merekam avatar yang dipakai creator. Ekspresi Netral, tulang diam pada posisi istirahat, arah mata lurus dan simpangan rambut nol. Kamera yang sama mencakup 760 satuan pola untuk semua badan penuh. Sudut samping tepat 90°. Setiap tautan membuka PNG langsung dari viewport.

| Karakter | Pakaian | Depan 0° | Samping 90° | Belakang 180° |
| --- | --- | --- | --- | --- |
| Naia | Lengkap | [Depan](shots-badan/naia-full-front.png) | [Samping](shots-badan/naia-full-side.png) | [Belakang](shots-badan/naia-full-back.png) |
| Naia | Pakaian dalam | [Depan](shots-badan/naia-underwear-front.png) | [Samping](shots-badan/naia-underwear-side.png) | [Belakang](shots-badan/naia-underwear-back.png) |
| Naia | Telanjang | [Depan](shots-badan/naia-bare-front.png) | [Samping](shots-badan/naia-bare-side.png) | [Belakang](shots-badan/naia-bare-back.png) |
| Kirana | Lengkap | [Depan](shots-badan/kirana-full-front.png) | [Samping](shots-badan/kirana-full-side.png) | [Belakang](shots-badan/kirana-full-back.png) |
| Kirana | Pakaian dalam | [Depan](shots-badan/kirana-underwear-front.png) | [Samping](shots-badan/kirana-underwear-side.png) | [Belakang](shots-badan/kirana-underwear-back.png) |
| Kirana | Telanjang | [Depan](shots-badan/kirana-bare-front.png) | [Samping](shots-badan/kirana-bare-side.png) | [Belakang](shots-badan/kirana-bare-back.png) |

| Detail | Naia | Kirana |
| --- | --- | --- |
| Dada | [Depan](shots-badan/naia-bare-chest.png) · [Serong](shots-badan/naia-bare-chest-profile.png) | [Depan](shots-badan/kirana-bare-chest.png) · [Serong](shots-badan/kirana-bare-chest-profile.png) |
| Panggul | [Depan](shots-badan/naia-bare-pelvis.png) · [Serong](shots-badan/naia-bare-pelvis-angle.png) | [Depan](shots-badan/kirana-bare-pelvis.png) · [Serong](shots-badan/kirana-bare-pelvis-angle.png) |
| Tangan dan kaki | [Tangan](shots-badan/naia-bare-hand.png) · [Kaki](shots-badan/naia-bare-feet.png) | [Tangan](shots-badan/kirana-bare-hand.png) · [Kaki](shots-badan/kirana-bare-feet.png) |
| Pakaian dalam | [Atas](shots-badan/naia-underwear-chest.png) · [Bawah](shots-badan/naia-underwear-pelvis.png) | [Atas](shots-badan/kirana-underwear-chest.png) · [Bawah](shots-badan/kirana-underwear-pelvis.png) |

## Batas slider tubuh

Keenam slider tubuh diatur serentak ke −100 saat Jalan dan +100 saat Angkat. Gambar 704 × 1068 diambil pada waktu animasi 0,277 detik.

| Karakter | Lengkap | Pakaian dalam | Telanjang |
| --- | --- | --- | --- |
| Naia | [Jalan](shots-badan/stress/naia-full-min.png) · [Angkat](shots-badan/stress/naia-full-max.png) | [Jalan](shots-badan/stress/naia-underwear-min.png) · [Angkat](shots-badan/stress/naia-underwear-max.png) | [Jalan](shots-badan/stress/naia-bare-min.png) · [Angkat](shots-badan/stress/naia-bare-max.png) |
| Kirana | [Jalan](shots-badan/stress/kirana-full-min.png) · [Angkat](shots-badan/stress/kirana-full-max.png) | [Jalan](shots-badan/stress/kirana-underwear-min.png) · [Angkat](shots-badan/stress/kirana-underwear-max.png) | [Jalan](shots-badan/stress/kirana-bare-min.png) · [Angkat](shots-badan/stress/kirana-bare-max.png) |

## Model dan animasi

Checkpoint `6e9eaf4` mengganti lima potongan kulit lama Kirana dengan satu [basis dewasa](godot-diorama/naia/kirana/adult.glb) yang juga dipakai Naia. [Generator](art/kirana/figure.py) membuat 11 bagian dengan total 134.276 segitiga sebelum LOD, termasuk bra dan celana dalam. Pada dada, bentuk payudara, lipatan bawah, areola dan puting mempunyai relief. Pada panggul, penampang menyatu di perineum. Permukaan membentuk mons pubis, labia luar dan dalam serta tudung klitoris. [Shader kulit](godot-diorama/naia/figure.gdshader) menambahkan rona dan bayangan mengikuti koordinat pola saat badan berubah. Setiap tangan dan kaki mempunyai lima jari. Jari ikut tulang tangan atau kaki, belum berartikulasi per ruas.

[Pengikat badan](godot-diorama/naia/figure.gd) mencocokkan tulang bernama dan menghitung ulang matriks ikat untuk sumbu tiap rig. Morph `NaiaFit` menempatkan leher dan anggota badan pada rig VRM. Busana luar tetap berupa mesh per karakter. Bagian kulit yang tertutup seluruhnya disembunyikan saat berpakaian, termasuk bagian dalam sepatu. Morph tambahan menyesuaikan panggul di balik rok lilit dan bahu di bawah blus Kirana. Pakaian dalam memiliki permukaan sendiri. Tidak ada simulasi tabrakan kain. Pencahayaan kulit bergaya ilustrasi dan tidak mengikuti seluruh perubahan cahaya dunia.

VRM Naia tetap memiliki SHA-256 `e8f1e981db58c9e4129fff9027c4eff5477fa5dc03e080bb95294fcb724fdfbc`. Perbandingan dengan `29fc2b4` pada 22 mesh yang dipertahankan di GLB Kirana menunjukkan indeks, atribut vertex, nama bahan dan delta morph yang sama. Laras dan Suri tetap menggunakan bagian tubuh dan busana VRM asli. Jepit dan anting Kirana tetap menjadi bagian dari tampilan kepala.

## Preset dan album

Checkpoint `1bf96d6` menambahkan pemilih pakaian ke [creator](godot-diorama/naia/creator.gd). Berpindah karakter menyimpan sementara desain terakhir masing-masing. Mengetuk lagi karakter yang sedang aktif mengembalikan preset dasar dengan keadaan pakaian yang sama. Teluk dan Senja mengenakan set lengkap. Pengacakan mempertahankan keadaan pakaian.

**Simpan** menulis slot yang ditunjuk. **Duplikat** membuat slot baru. **Muat** membaca slot yang ditunjuk. [Album](godot-diorama/naia/album.gd) tetap memakai JSON versi 1. `values.clothing` menerima `full`, `underwear` atau `bare`. Nilai kosong atau tidak dikenal kembali ke pakaian lengkap. `user://naia-selection.cfg` mencatat slot terakhir yang berhasil disimpan atau dimuat dan slot terakhir per karakter. Creator membuka kembali slot aktif saat restart dengan cadangan 001. Perubahan yang belum disimpan hanya berlaku dalam sesi.

Slot v1 lama tanpa identitas Laras atau Suri dapat dikenali bila nilainya masih sama dengan preset asli. Bila sudah dimodifikasi, asal preset VRM lama tidak bisa dipastikan dan dibaca sebagai Naia. Dunia opsional tetap memakai slot 001 atau argumen `slot=` seperti semula.

## Pemeriksaan di Linux

Godot 4.8 stable, Vulkan Mobile, llvmpipe dan Xvfb. [Creator](shots-badan/creator.png) dan [Plaza](shots-badan/plaza.png) memakai resolusi 832 × 468. Tampilan badan 608 × 1520 dan detail 800 × 800. Gambar diambil oleh [uji tampilan](godot-diorama/naia/figure_views.gd) dan [uji antarmuka](godot-diorama/naia/figure_review.gd).

- Pada putaran pertama, panggul Naia menembus rok, puting tampak melewati kain, dan potongan bahu Kirana mengganggu garis blus dari belakang. Perbaikan pada kelonggaran kain, bentuk bahu dan bagian tertutup mengatasi masalah di tampilan diam.
- Pada putaran kedua terlihat celah antara panggul dan paha saat berjalan. Tepian keduanya kini memiliki pengaruh tulang panggul yang sama. Ruang langkah rok Naia diperlebar, ayunan langkahnya dipendekkan saat memakai rok lilit, dan potongan celana dalam bagian depan diangkat dari kulit.
- Pada putaran ketiga, ujung poni Naia terputus di depan bra. Penyesuaian akhir mengikuti kedalaman helai dengan mengubah bentuk badan Naia di baliknya. Pemeriksaan ulang tampak depan dan serong memperlihatkan helai utuh. Tali bra masih berlekuk di bahu, peralihan pangkal jari terlihat di foto dekat dan bayangan di bawah panggul cukup tajam. Belum ada jaminan bebas perpotongan pada setiap kombinasi gerak dan sudut kamera.
- Sentuhan pada tombol creator menyimpan Naia di slot 001 dengan pakaian dalam dan pinggang +72, lalu Kirana di slot 002 tanpa busana dengan panjang kaki −61. Urung dan ulang pilihan pakaian, Laras, Suri, Naia lalu Kirana diuji. Proses baru memulihkan slot 002, kembali ke Naia, memuat kedua slot lewat panah dan menerapkan Lengkap di Plaza. Kedua proses melaporkan nol kegagalan. Tangkapan antarmuka dan Plaza memakai badan putaran ketiga, sebelum penyesuaian akhir. Satu percobaan awal berhenti dengan kode 143 sehingga uji tersebut diulang dari album kosong.
- Kedua uji kontrol terpisah pada 576 × 324 melaporkan nol kegagalan. Enam slider × tiga keadaan × dua karakter menghasilkan 36 rangkaian −100 → 0 → +100 → 0. Pratinjau berubah pada kedua ekstrem dan kembali ke piksel semula pada reset. Uji memeriksa bobot morph, pengikatan kulit, visibilitas, Senyum, Kaget, Kedip, Netral, kedip otomatis pada 1,85 detik, napas, gerak rambut, Jalan, Angkat dan Idle.
- Uji gabungan sempat terputus dengan kode 143 sehingga skrip reproduksi memisahkan karakter. Saat mengambil badan penuh dan pose ekstrem, Godot mencetak `FIGURE failures=0` dan menulis seluruh gambar sebelum proses pembungkus keluar 143. Penyebab sinyal belum diketahui. Proses detail keluar 0. Seluruh 48 PNG di `shots-badan/` lolos pemeriksaan integritas dan ditinjau secara visual.

**Android belum terverifikasi tanpa HP fisik.** Tidak ada APK, perubahan nomor versi, merge atau publikasi.

### Regresi kepala

Pada kamera profil Naia 1080 × 1200 dari fase 3, baris 0–784 identik piksel demi piksel dengan [profil terdahulu](shots-naia-3/profile.png). Pada kamera kepala Kirana 800 × 1000 dari ronde kepala, baris 0–657 [depan](shots-kirana-kepala/head-front.png) dan 0–593 [kanan](shots-kirana-kepala/head-right.png) identik. Di bawah batas itu ada perbedaan termasuk area leher dan bahu yang kini memakai mesh serta shader baru. Pembandingan ini menggunakan tiga tangkapan sementara di Linux.

## Reproduksi

GLB tersedia di repo. Untuk membangun ulang model dengan Python dan NumPy 2.4.1, jalankan dua baris pertama. Untuk mengulang pengujian dengan album sementara, jalankan skrip berikut dari root repo. Sesuaikan letak Godot dan driver Vulkan dengan mesin.

```sh
python3 -B art/kirana/build.py
python3 -B art/kirana/figure.py
export GODOT=godot
export LP_NUM_THREADS=3 VK_DRIVER_FILES=/usr/share/vulkan/icd.d/lvp_icd.json
out="$(mktemp -d)"
xvfb-run -a -s '-screen 0 1700x1700x24' art/kirana/verify-figure.sh "$out"
```
