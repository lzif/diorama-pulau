# Fase 4 · Kirana di character creator

23 Desember 2026 · `lane/e-iki-overhaul` · dasar `0daf24d` · integrasi `1e51dee`

![Naia, Laras, Suri dan Kirana dalam pemilih yang sama](shots-karakter2/creator.png)

Jalankan `godot --path godot-diorama res://naia/creator.tscn`, buka **Gaya → Kirana**.
Nama Kirana dipilih untuk membedakan model baru dari ketiga preset lama.
[Gaya di layar potret](shots-karakter2/creator-phone.png) dan
[pratinjau di Plaza](shots-karakter2/plaza.png).

## Kepala Kirana

Ronde lanjutan dari `34e01f7` dengan acuan baru di `~/ref-crops-kirana/`.
Setiap iterasi memakai kamera kepala 800 × 1000 yang sama. Pada pasangan
depan, kedua profil, belakang dan dua detail, acuan di kiri dan Godot di
kanan. Satu satuan pola kepala setara 3 piksel acuan atau 2,5 piksel render.
Tidak ada penskalaan terpisah untuk rambut atau wajah. Foto acuan dan
panel yang memuatnya tidak masuk Git.

Rasio depan membandingkan rentang luar rambut di Y 842 dengan lebar kulit
pipi yang terlihat di Y 970. Ini mengukur volume atas. Lebar maksimum
termasuk helai lepas dicatat terpisah. Jepit dibandingkan dengan lebar
satu mata dari sudut dalam ke ujung garis atas. Band dibandingkan dengan
lebar leher di Y 1055. Ukuran diperkirakan dari warna dan tepi piksel.
Kedalaman profil adalah rentang rambut dari depan ke belakang di Y 842.

| Iterasi | Rambut / pipi | Kedalaman profil | Jepit / mata | Band / leher | Hasil pemeriksaan |
| --- | ---: | ---: | ---: | ---: | --- |
| Acuan | 204/130 ≈ 1,57 | 246 | 31/52 ≈ 0,60 | 8/73 ≈ 0,11 | Helai lepas sampai lebar 276 |
| 00 · awal | 240/129 ≈ 1,86 | 274 | 41/53 ≈ 0,77 | 7,7/73 ≈ 0,11 | Jepit terlalu maju, telinga tertutup, lebar maksimum 274 |
| 01 | 1,54 | 262 | ≈ 0,13 terlihat | 0,11 | Akar terbuka di profil, jepit tenggelam |
| 02 | 1,53 | 263 | 0,61 | 0,11 | Telinga tampak, jepit masih maju, belakang tumpul |
| 03 | 1,55 | 260 | 0,60 | 0,11 | Kilau jepit terbaca, helai melintang di telinga kanan |
| 04 | 1,65 | 247 | 0,60 | 0,11 | Belakang membentuk V, pelipis kembali tebal |
| 05 | 1,60 | 247 | 0,60 | 0,11 | Telinga kanan terbuka, helai memotong mata |
| 06 · rambut | 204/130 ≈ 1,57 | 247 | 32/53 ≈ 0,60 | 0,11 | Kedua iris terlihat, lebar maksimum 279 |

Checkpoint rambut memperkecil volume atas, memisahkan ujung poni, menggeser
jepit ke belakang dan menata ulang lapisan teal. Ujung tengkuk masih lebih
bersudut, celah helai kiri lebih lebar dan garis kilau lebih rata dari acuan.
Wajah dan kerah masih sama dengan putaran 13. Android belum terverifikasi tanpa HP fisik.

## Turnaround dari Godot · putaran 13

| Kamera ortografis | Badan penuh | Kepala |
| --- | --- | --- |
| Depan | [0°](shots-karakter2/body-front.png) | [0°](shots-karakter2/head-front.png) |
| Menghadap kiri layar | [−90°](shots-karakter2/body-left.png) | [−90°](shots-karakter2/head-left.png) |
| Menghadap kanan layar | [+90°](shots-karakter2/body-right.png) | [+90°](shots-karakter2/head-right.png) |
| Belakang | [180°](shots-karakter2/body-back.png) | [180°](shots-karakter2/head-back.png) |

| Depan | Profil | Belakang |
| --- | --- | --- |
| ![Depan](shots-karakter2/head-front.png) | ![Profil](shots-karakter2/head-left.png) | ![Belakang](shots-karakter2/head-back.png) |

[Pengambilan gambar](godot-diorama/naia/kirana/turnaround.gd) memakai avatar dari
`runway.tscn`, ekspresi Netral, tulang pada posisi istirahat, pandangan lurus,
dan simpangan rambut serta rumbai nol. Kamera badan memakai 760 satuan pola
vertikal. Kamera kepala memakai 400 satuan detail dengan skala 2,92 kali.
Semua PNG dalam repo disimpan langsung dari viewport Godot.

## Penilaian terhadap acuan

Tiga putaran pertama berfokus pada kepala. Sepuluh putaran berikutnya
membandingkan kepala dan badan penuh. Untuk setiap sudut, panel acuan dan
tangkapan Godot disandingkan pada skala yang sama. Lembar perbandingan
tersimpan lokal di `~/perbandingan-karakter2/` dengan nomor 01–13.
Pada setiap pasangan, acuan ada di kiri. Gambar acuan dan hasil penyandingan
tetap di luar Git.

- Awalnya rambut menutup anting dan sebagian iris. Belahan, arah helai di pelipis,
  lekuk telinga dan lapisan tengkuk diubah. Kedua anting tampak dari depan dan
  profil. Jepit berada di sisi kiri pemakai.
- Pada badan pertama, kulit menembus punggung dan pangkal sarung tangan.
  Potongan bahu, penampang lengan, tepian rok, motif bintang dan tali bot
  diperbaiki. Bayangan di pinggang sempat melintang di siku dan bergeser saat
  torso memanjang. Koordinat bayangan kulit sekarang mengikuti pola mesh.
- Di batas maksimum serentak, ujung rambut sempat muncul sebagai garis putus
  di pipi. Helai tersebut dipindahkan ke luar permukaan pipi. Kamera penuh di
  tab Tubuh memakai patokan tetap agar perubahan tinggi Kirana terlihat.

Perkiraan lebar siluet depan pada skala gambar acuan, dalam piksel. Baris Y
dihitung dari atas. Untuk paha dan lutut, ukuran diambil dari tepi luar ke tepi
luar kedua kaki. Sampel memakai selisih kanal RGB terbesar terhadap warna
latar sekitar 0,115 pada skala 0–1. Tepi antialias dan kompresi gambar acuan
membuat hasil bersifat perkiraan.

| Irisan | Acuan | Kirana |
| --- | ---: | ---: |
| Pinggang di Y 230 | 70 | 69 |
| Perut di Y 249 | 80 | 80 |
| Kedua paha di Y 405 | 132 | 132 |
| Kedua lutut di Y 490 | 108 | 108 |

## Koreksi visual sesudah 91d5410

**Belum identik 1:1.** Angka siluet di atas berasal dari putaran 11.
Putaran 12 meniruskan rahang, menyipitkan kelopak, mencerahkan iris emas
dan mengubah susunan helai. Helai baru masih menghalangi mata dari kanan.
Putaran 13 menggesernya, mengoreksi tinggi bahu dan memindahkan gesper bot.
Lihat pasangan lokal `12-body.png`, `12-head.png`, `13-body.png` dan `13-head.png`.

- Depan. Bintang delapan arah dan tali silang terlihat lagi. Bordir lebih tipis,
  tali lebih tebal, belahan rok lebih lebar. Sabuk, kompas, rumbai teal,
  kerah tinggi dan ritsleting terlihat tetapi detail logam lebih datar.
- Kedua profil. Iris terlihat, dagu masih terlalu lancip dan garis mata lebih
  miring. Jepit dan anting tetes terlihat, telinga lebih tertutup. Tinggi
  lutut dan batas atas bot dekat acuan. Bahu sedikit lebih rendah dan
  sambungan kerah ke bahu masih menyisakan celah gelap. Gesper dan hak teal
  lebih geometris. Tekukan tali di punggung kaki kurang mengikuti acuan.
- Belakang. Panjang ujung teal lebih bervariasi, tetapi rambut atas masih
  menggumpal dan tengkuk kurang berlapis. Gelombang emas rok berbeda arah.

Turnaround, ekspresi, gerak dan senja dari putaran 13 lulus render Godot.
Bukti studio termasuk slider dan pemilih dari putaran 12 lulus uji studio.
Bukti ponsel simulasi, Plaza, dunia, simpan dan restart serta hasil uji lengkap
di bawah berasal dari 4.2. Uji lengkap belum diulang pada 13. Android fisik
belum diuji. Sisa weekly 72% awal, 70% saat 4.1, 67% saat 4.2 dan 66% saat
4.3. Iterasi berhenti di batas enam poin.

## Model dan kontrol

[Generator](art/kirana/build.py) menyusun penampang anatomi, bukaan mata,
helai rambut, jari dan panel busana sebagai permukaan 3D. [GLB](godot-diorama/naia/kirana/kirana.glb)
berisi 17 tulang dan 27 bagian. Katalog berisi 289.056 segitiga, dengan 21
bagian, 191.280 segitiga dan 36 target morph pada pilihan awal sebelum LOD dan
outline. Warna, kilau, iris dan garis luar memakai [material per avatar](godot-diorama/naia/kirana/materials.gd).
Pencahayaan Kirana dilukis di shader dan tidak mengikuti seluruh perubahan
cahaya dunia.

[Avatar](godot-diorama/naia/avatar.gd) memuat rig kedua saat Kirana pertama
kali dipilih. Peralihan memperbarui mesh, ikatan morph, material serta rig
aktif. Naia, Laras dan Suri tetap memakai VRM lama. SHA-256 VRM tetap
`e8f1e981db58c9e4129fff9027c4eff5477fa5dc03e080bb95294fcb724fdfbc`.
Album versi 1 menyimpan penanda `model` untuk Kirana, termasuk ketika
kombinasi sudah diubah. Slot lama tanpa penanda memakai model Naia.

[Rambut](shots-karakter2/hair.png) menyediakan poni Sapu atau Belah dan
bagian belakang Bob teal atau Pendek. [Busana](shots-karakter2/outfit.png)
menyediakan Kompas atau Layar, Ombak atau Mini, Tali atau Bot pendek, dan
anting Tetes atau Giwang. **Teluk** memulihkan busana acuan. **Senja**
mengganti potongan dan paletnya. Pilihan disesuaikan dengan rig masing-masing.
Sarung tangan, sabuk, rumbai dan jepit tetap terpasang. Rambut dan rumbai
mengikuti fase gerak melalui shader tanpa simulasi benturan. Jari mengikuti
pergelangan, belum punya tulang per ruas.

[Netral](shots-karakter2/netral.png) · [Senyum](shots-karakter2/senyum.png) ·
[Kedip](shots-karakter2/kedip.png) · [Kaget](shots-karakter2/kaget.png) ·
[Idle](shots-karakter2/idle.png) · [Jalan](shots-karakter2/jalan.png) ·
[Angkat](shots-karakter2/angkat.png) · [Senja](shots-karakter2/senja.png)

## Hasil uji

Linux, Godot 4.8 stable, Vulkan Mobile, llvmpipe dan Xvfb. **Android belum
terverifikasi tanpa HP fisik.** Mode potret menguji tata letak desktop
720 × 1280 dengan peristiwa sentuh sintetis. Performa di HP belum diukur.

| Kelompok | Minimum | Default | Maksimum |
| --- | --- | --- | --- |
| Sembilan slider wajah | [−100](shots-karakter2/face-min.png) | [0](shots-karakter2/face-default.png) | [+100](shots-karakter2/face-max.png) |
| Enam slider tubuh | [−100](shots-karakter2/body-min.png) | [0](shots-karakter2/body-default.png) | [+100](shots-karakter2/body-max.png) |

- [Uji creator](godot-diorama/naia/kirana/creator_review.gd) melaporkan 0
  kegagalan di keempat proses. Tujuh pergantian melalui tombol preset di
  1280 × 720 dan 720 × 1280. Saat kembali ke Naia dengan waktu dan ekspresi
  dibekukan, piksel pratinjau kembali persis seperti awal.
- Di lanskap, tiap HSlider diuji terpisah melalui −100 → 0 → +100 → 0.
  Kedua batas berbeda dari default dan satu sama lain. Kedua reset
  memulihkan piksel viewport 3D semula. Uji juga memeriksa nilai desain dan
  bobot morph yang terikat. Sentuhan pada enam pasang modul dan tujuh
  palet mengubah piksel. Teluk, Senja, kunci kategori dan acak diuji.
- [Idle](shots-karakter2/pose-Idle.png), [Jalan](shots-karakter2/pose-Jalan.png)
  dan [Angkat](shots-karakter2/pose-Angkat.png) dapat dipilih. Uji ekspresi
  memeriksa kedip otomatis pada 1,85 detik, perubahan tulang dada, pandangan
  dan parameter gerak poni, bob dan rumbai.
- [Simpan](shots-karakter2/save.png), urung dan ulang pergantian model, muat
  serta duplikat lulus. Proses baru membuka [Kirana di slot 001](shots-karakter2/restart.png)
  dan memuat [varian hasil edit di slot 002](shots-karakter2/restart-custom.png).
  Peralihan di Plaza juga lulus. [Dunia opsional](shots-karakter2/world.png)
  membaca slot yang sama, menggerakkan pemain dan kembali ke Idle.
  Pemeriksaan menghasilkan `same_slot_and_pose=true` dan `capture=OK`.
  Satu proses gabungan terhenti saat memuat dunia. Pada uji terpisah,
  Godot memperingatkan enam objek ObjectDB tersisa saat keluar. Pengulangan
  dengan log verbose lulus tanpa peringatan itu. Penyebab belum dipastikan.
- `stress.gd` lulus untuk kedua rig pada minimum, default, maksimum dan
  dua kombinasi silang. Uji rig awal, profil Naia dan album empat preset
  lulus. Uji sentuhan editor lama juga selesai dengan 0 kegagalan di
  kedua orientasi. Uji terpisah memakai direktori data sementara.

## Reproduksi

GLB dan thumbnail sudah tersedia di repo. Untuk membangun ulang GLB, jalankan
`python3 -B art/kirana/build.py` dengan NumPy 2.4.1. SHA-256 GLB checkpoint rambut adalah
`5b86c69c014a2831c72d9ff15aeca6140873ee3cc4d8daeeb7fac325bafb4ba0`.
Tidak perlu Blender untuk model ini. Gunakan profil sementara untuk uji
album. [Skrip verifikasi](art/kirana/verify.sh) membuatnya otomatis.

```sh
export GODOT="$HOME/diorama-090-tools/godot"
export LP_NUM_THREADS=2 VK_DRIVER_FILES=/usr/share/vulkan/icd.d/lvp_icd.json
out="$(mktemp -d)"
xvfb-run -a -s '-screen 0 1600x1600x24' art/kirana/verify.sh "$out"
```

Untuk memperbarui hanya thumbnail Kirana, jalankan dari root repo setelah
impor. Impor lagi sesudah penulisan PNG.

```sh
xvfb-run -a "$GODOT" --path godot-diorama --audio-driver Dummy \
    --resolution 512x512 -s res://naia/thumbnails.gd -- kirana
"$GODOT" --path godot-diorama --headless --import
```
