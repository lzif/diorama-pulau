# Naia · Fase 3 · Profil wajah

23 Desember 2026 · `lane/e-iki-overhaul` · dasar `bb5b68a` · sculpt `ad29bb5`

| Sebelum | Sesudah |
| --- | --- |
| [![Profil awal](shots-naia-3/before-detail.png)](shots-naia-3/before-detail.png) | [![Profil baru](shots-naia-3/detail.png)](shots-naia-3/detail.png) |

Kedua gambar berasal dari Godot dengan kamera ortografis 90°, kepala tegak, ekspresi Netral dan pencahayaan yang sama. Saat gambar diperbesar, perhatikan jarak ujung hidung ke bibir atas, sudut garis mulut dan titik tempat dagu berbelok menuju leher.

| Sudut | Versi awal | Fase 3 |
| --- | --- | --- |
| Depan | [0°](shots-naia-3/before-front.png) | [0°](shots-naia-3/front.png) |
| Tiga perempat | [45°](shots-naia-3/before-quarter.png) | [45°](shots-naia-3/quarter.png) |
| Samping | [90°](shots-naia-3/before-profile.png) | [90°](shots-naia-3/profile.png) |
| Wajah dari dekat | [Depan](shots-naia-3/before-close.png) | [Depan](shots-naia-3/close.png) |

## Penilaian visual

Dua gambar acuan di luar repo dipakai untuk menilai struktur wajah dari depan dan samping. Pada profil awal, lengkung hidung mengambil sebagian besar siluet tengah wajah. Dagu membulat ke belakang sebelum bertemu garis rahang. Setelah lima iterasi, hidung lebih pendek dan halus, bibir atas dan bawah punya lengkung tersendiri, ujung dagu lebih maju dan garis bawah rahang naik ke arah leher. Dari depan pipi menyempit lebih awal. Blush lembut, tahi lalat, mata biru menyipit dan bulu mata tajam tetap terlihat.

- Pada iterasi awal, kilau bibir sempat melewati tepi bibir saat dilihat dari samping. Kilau sekarang mengikuti UV bibir bawah. Warna garis mulut dipisah dari tinta tahi lalat dan bagian dalam mulut saat Kaget.
- Pada batas maksimum, perubahan lebar rahang sempat membuat lekukan di dekat dagu. Bobot rahang sekarang mengikuti kedalaman permukaan. Perubahan panjang dagu dimulai di bawah bibir dan pengaruh lebar mulut berkurang bertahap ke arah pipi.
- Iris sempat tinggal garis tipis di 90°. Penyesuaian bidang rongga mata dan puncak kornea membuat iris kembali terbaca tanpa mengubah pola iris atau bentuk bukaan kelopak dari depan.

**Yang masih terlihat** dibanding acuan, sisi depan dagu Naia lebih tegak dan garis bibir lebih tegas. Pada 45° kontur rahang menipis di depan leher. Di 90° ikal Naia menutup pangkal rahang. Poni samping Laras menutup sebagian rahang dan mata. Pada maksimum serentak dagu tampak sangat lancip dan bayangan di dekat sudut mulut masih terlihat. Tepi rambut tipis tampak bergerigi pada renderer desktop ini.

## Perubahan mesh

Pengukuran memakai koordinat dasar VRM sebelum ekspresi dan pose, dalam mm pada skala model. Garis mata berada di Y = 1,56 m. Kedalaman diukur pada sumbu Z, positif ke depan.

| Ukuran | Awal | Fase 3 |
| --- | ---: | ---: |
| Proyeksi hidung dari pangkal | 14,8 | 8,1 |
| Rentang kedalaman garis mulut | 8,4 | 12,2 |
| Posisi Z titik terendah dagu | 66,3 | 76,1 |
| Lebar wajah 50 mm di bawah mata | 140,0 | 132,6 |

Proyeksi hidung adalah selisih Z maksimum di garis tengah wajah 16–50 mm di bawah mata dan Z terinterpolasi pada batas 50 mm. Lebar wajah memakai rentang X pada irisan setebal ±1 mm. Rentang garis mulut memakai selisih Z maksimum dan minimum vertex garis penutup bibir.

[Generator](art/naia/build.py) dan [morph](art/naia/sculpt.py) menghasilkan [sumber Blender](art/naia/naia.blend) dan [VRM](godot-diorama/naia/naia.vrm). Perbandingan indeks, atribut dan target morph terhadap versi awal menunjukkan hanya `Face`, `Eyes` dan `Features` yang berubah. Node dan matriks ikat rig identik. Rambut ivory, busana dan nilai preset tetap. Total katalog sebelum LOD dan outline turun dari 156.588 menjadi 156.252 segitiga. Penyesuaian material ada di [portrait.gd](godot-diorama/naia/portrait.gd) dan [shader](godot-diorama/naia/portrait.gdshader). Lima thumbnail yang menampilkan wajah diperbarui dari Godot.

## Creator dan bukti runtime

[Naia, Laras, Suri dari depan](shots-naia-3/presets.png) · [Ketiganya dari samping](shots-naia-3/presets-side.png). Urutan kiri ke kanan sama. Garis mata disetarakan agar bentuk wajah mudah dibandingkan.

[Minimum, default, maksimum dari depan](shots-naia-3/extremes.png) · [Ketiganya dari samping](shots-naia-3/extremes-side.png). Hanya sembilan parameter struktur wajah yang berubah. Warna, rambut, badan dan pakaian tetap pada default Naia.

| Nilai UI | Editor | Depan | Samping |
| --- | --- | --- | --- |
| −100 | [Minimum](shots-naia-3/slider-min.png) | [Wajah](shots-naia-3/min-close.png) | [Profil](shots-naia-3/min-detail.png) |
| 0 | [Default](shots-naia-3/slider-default.png) | [Wajah](shots-naia-3/close.png) | [Profil](shots-naia-3/detail.png) |
| +100 | [Maksimum](shots-naia-3/slider-max.png) | [Wajah](shots-naia-3/max-close.png) | [Profil](shots-naia-3/max-detail.png) |

[Uji profil](godot-diorama/naia/profile_review.gd) lulus dengan 0 kegagalan dalam ketiga mode. Setiap HSlider digerakkan sendiri melalui −100 → 0 → +100 → 0. Pengujian mencakup rahang, dagu, pipi, ukuran, jarak dan sudut mata, alis, hidung serta mulut. Nilai desain dan 15 ikatan blend shape diperiksa setiap langkah. Untuk kesembilan slider, piksel viewport 3D pada kedua batas berbeda satu sama lain dan dari default. Kedua reset mengembalikan piksel persis ke default. Perubahan teks dan posisi slider tidak masuk pembandingan. Ketiga preset juga diuji melalui pemilih editor.

`test_chain.gd` lulus untuk rig 18 tulang, Blink, JawWidth, kemeja dan Glance. `stress.gd` menghasilkan `EXTREMES PASS` untuk minimum, default, maksimum dan dua kombinasi silang wajah serta tubuh. Sampel meliputi Netral, Senyum, Kaget, Kedip, Idle, Jalan dan Angkat. Uji sentuhan editor 1280 × 720 dan 720 × 1280 melaporkan 0 kegagalan.

Album menyimpan dan memulihkan ketiga preset setelah restart dengan 0 kegagalan. Di `world.tscn`, pemeriksaan slot dan pose jalan menghasilkan `same_slot_and_pose=true` dan `capture=OK`. Kedua render plaza berhasil. Saat menutup plaza dengan karakter lama, Godot memperingatkan enam objek ObjectDB tersisa. Peringatan itu tidak muncul pada render plaza dengan creator.

Set aktif Naia memuat 118.184 segitiga sebelum LOD. Pada desktop ini, benchmark 90 frame mencatat 17,89 FPS di editor, 10,13 FPS untuk wajah, 10,48 FPS saat slider bergerak dan 3,88 FPS di plaza. Pengukuran ini belum mencapai 30 FPS.

**Android belum terverifikasi.** Pengujian berlangsung di desktop Linux dengan Godot 4.8 stable, Vulkan Mobile, llvmpipe dan Xvfb. Tidak tersedia HP fisik untuk memeriksa tampilan, input dan performa Android.

## Reproduksi

Ruang kosong awal sekitar 623 MiB. Blender 4.3.2 Debian 13 (`4.3.2+dfsg-2`) dijalankan sementara dari `~/.naia-profil/usr/bin/blender`. Daftar paket mengikuti `apt-get --print-uris --assume-yes --no-install-recommends install blender`. Paket diambil satu per satu, diperiksa terhadap indeks APT dan diekstrak dengan `dpkg-deb --fsys-tarfile` dan `tar`. Hanya biner, pustaka yang kurang, skrip, manajemen warna dan font Blender yang diekstrak. Ukurannya sekitar 308 MiB saat berjalan. `LD_LIBRARY_PATH` menunjuk ke `usr/lib/x86_64-linux-gnu` dan `usr/lib` di direktori sementara, `BLENDER_SYSTEM_RESOURCES` ke `usr/share/blender`. Berkas sementara Blender dibersihkan setelah verifikasi. Tidak ada instalasi sistem atau dependensi runtime baru.

Dari root repo, dengan Blender 4.3.2 di PATH, perintah pertama membangun ulang dan menimpa sumber Blender. Perintah kedua mengekspor ulang sumber yang sudah tersimpan. Kedua jalur menghasilkan VRM identik byte demi byte dengan SHA-256 `e8f1e981db58c9e4129fff9027c4eff5477fa5dc03e080bb95294fcb724fdfbc`.

```sh
blender -t 2 -b --factory-startup --python-exit-code 1 -P art/naia/build.py
blender -t 2 -b art/naia/naia.blend --python-exit-code 1 -P art/naia/export.py
```

Untuk merender ulang 16 gambar versi baru dan menguji creator, gunakan profil kosong. Lima gambar `before-*` berasal dari arsip `git archive bb5b68a godot-diorama` dengan salinan skrip uji profil yang sama, memakai perintah potret 1080 × 1200. Semua PNG disimpan langsung dari viewport Godot.

```sh
export GODOT="$HOME/diorama-090-tools/godot"
export LP_NUM_THREADS=2 VK_DRIVER_FILES=/usr/share/vulkan/icd.d/lvp_icd.json
export XDG_DATA_HOME="$(mktemp -d)"
out="$(mktemp -d)"
"$GODOT" --path godot-diorama --headless --import
render_profile() {
    size="$1"
    shift
    xvfb-run -a -s '-screen 0 2000x1600x24' "$GODOT" --path godot-diorama \
        --audio-driver Dummy --rendering-method mobile --rendering-driver vulkan \
        --disable-vsync --resolution "$size" -s res://naia/profile_review.gd -- "$out" "$@"
}
render_profile 1080x1200
render_profile 1920x800 trios
render_profile 1280x960 editor
xvfb-run -a -s '-screen 0 2000x1600x24' art/naia/verify-creator.sh "$(mktemp -d)"
```
