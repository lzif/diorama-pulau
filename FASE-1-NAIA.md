# Naia · uji wajah 3D fase 1

Naia adalah karakter perempuan dewasa orisinal untuk uji kepala dan bahu. **Menunggu penilaian visual.** Scene utama tetap `res://main.tscn`. Branch `lane/e-iki-overhaul` berawal di `origin/main` `9f76f31`. Perubahan konfigurasi proyek hanya mengaktifkan dua plugin editor.

| Depan | Tiga perempat | Profil |
| --- | --- | --- |
| [![Depan](shots-naia/front.png)](shots-naia/front.png) | [![45°](shots-naia/quarter.png)](shots-naia/quarter.png) | [![90°](shots-naia/profile.png)](shots-naia/profile.png) |

| Plaza pagi · ID 4 FULL di 65b011b | Plaza pagi · Naia |
| --- | --- |
| [![Lama](shots-naia/plaza-old.png)](shots-naia/plaza-old.png) | [![Baru](shots-naia/plaza.png)](shots-naia/plaza.png) |

[Setengah kedip](shots-naia/half.png) · [Kedip penuh](shots-naia/blink.png) · [Rahang maksimum](shots-naia/jaw.png) · [Gerak kepala](shots-naia/glance.png)

## Penilaian setelah membuka hasil render

- Dari depan, garis kelopak, iris biru bergradasi, blush dan mulut asimetris sudah terbaca. Perbaikan terbesar sejak render pertama adalah posisi iris dan batas rahang. Tatapan masih lebih terbuka dan simetris daripada Iki. Senyum masih statis.
- Di 45°, pipi dan hidung punya volume, sedangkan mata jauh terkompresi dan ada garis tipis yang putus di bawah rahang. Di 90°, bibir nyaris hilang dan lengkung dagu masih agak kaku. Profil perlu dinilai terpisah karena referensi bersih hanya memberi tampak depan.
- Poni, ikal depan dan beberapa helai luar sudah terpisah. Dari belakang, rambut masih menyerupai pita tebal. Rambut mengikuti tulang kepala tanpa gerak susulan. Garis tipis dapat berkelip ketika berputar. Kemeja masih minim lipatan dan peralihan bahu ke kain perlu dihaluskan. Di plaza, rambut pucat dan kerah kehilangan kontras dibanding studio.
- Sumber visual hanya diamati di luar repo dari komposit, dua atlas dan inventaris Iki. Profil, relief wajah, susunan helai 3D, bentuk simpul dan bros dibuat sendiri. Tidak ada atlas referensi, billboard, sprite, aset, UI atau kode Just Sex di scene.

## Menjalankan

Dari root repo dengan Godot 4.8 stable dan driver Vulkan, jalankan perintah berikut. Di VM tanpa display, bungkus perintah grafis dengan `xvfb-run -a`.

```sh
cd godot-diorama
godot --import
godot --rendering-method mobile --rendering-driver vulkan --resolution 1200x1440 res://naia/studio.tscn
```

Untuk memasang ke world, instansiasi [portrait.tscn](godot-diorama/naia/portrait.tscn) sebagai anak Node3D. Scene ini tidak membawa kamera atau lampu. Titik asal di tinggi tanah virtual, garis mata 1,56 satuan. [plaza.gd](godot-diorama/naia/plaza.gd) memperlihatkan pemasangan sementara dengan pemain asli disembunyikan. Tidak ada penggantian scene utama atau penyimpanan data pemain.

## Aset dan lisensi

| Komponen | Asal dan ketentuan |
| --- | --- |
| Naia, rig, wajah, rambut, kemeja, dasi, bros, morph, shader potret dan Glance | Dibuat dari nol untuk Diorama Pulau. Tidak memakai mesh atau tekstur pihak ketiga. File VRM menyertakan [VRM Public License 1.0](https://vrm.dev/licenses/1.0/) dengan `allowRedistribution=true` dan `modification=allowModificationRedistribution`. Source dan kode baru mengikuti proyek, tanpa deklarasi CC0. |
| Godot 4.8.stable.official.6b1d9928d | [MIT](https://godotengine.org/license/). Renderer Mobile, MSAA 2×. |
| Blender 4.3.2 dan eksportir glTF 2.0 4.3.47 | Alat offline Debian, GPL-2.0-or-later dan Apache-2.0 untuk io_scene_gltf2 sesuai header paket. Tanpa Draco dan tanpa plugin VRM Blender. |
| godot-vrm | [V-Sekai e15199f](https://github.com/V-Sekai/godot-vrm/tree/e15199f980064028bfa4fbee5e70dddb82dd55c3), plugin.cfg 2.0.1. [MIT](godot-diorama/addons/vrm/LICENSE). Satu perbaikan fungsional di VRMC_materials_mtoon.gd mencatat material yang sudah berupa ShaderMaterial sebagai pengganti dirinya sendiri. |
| Godot-MToon-Shader | Bundel dari revisi sama, plugin.cfg 3.4.0, subrepo 268c0d3. [MIT](godot-diorama/addons/Godot-MToon-Shader/LICENSE). Digunakan pada blouse dan aksesori. Wajah dan rambut memakai shader khusus setelah impor, termasuk outline dengan geometri sisi belakang yang diperbesar. |
| Godette_vrm_v4.vrm | Hanya uji gerbang di salinan sementara, tidak masuk repo. [SirRichard94, adaptasi VRM Lyuma 2021](https://github.com/V-Sekai/godot-vrm/blob/e15199f980064028bfa4fbee5e70dddb82dd55c3/vrm_samples/LICENSE_SAMPLES.txt), [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/). Render uji tanpa modifikasi model. |
| Plaza dan figur lama | Milik proyek, kode pembanding dari arsip Git `65b011b`. Worktree pembanding memiliki perubahan lokal dan dibiarkan utuh. |

**Keputusan basis.** [FAQ pixiv](https://vroid.pixiv.help/hc/en-us/articles/4402614652569) mengelompokkan β AvatarSample 1–4 sebagai CC0. File beta yang asalnya bisa dipastikan tidak ditemukan di VM atau lewat unduhan langsung saat pengerjaan. VRoid Studio tidak tersedia. Jalur VRM tetap dipakai dengan basis Blender orisinal, termasuk kedua morph. Tidak memakai Quaternius, MakeHuman atau Humanizer.

**Risiko creator belum tuntas** bila kelak mengadopsi aset VRoid. [Pedoman pixiv](https://vroid.com/en/studio/guidelines) membatasi aplikasi pembuat atau pengekspor avatar yang mengubah atau menggabungkan mesh dan tekstur VRoid, dengan lisensi terpisah untuk penggunaan yang dimaksud. Hubungan batas tersebut dengan model beta CC0 dan fitur creator yang direncanakan belum dipastikan. Jangan menganggap uji impor ini sebagai izin untuk creator.

## Reproduksi dan verifikasi

1. [build.py](art/naia/build.py) membentuk mesh dari penampang dan kurva, rig, shape keys dan pakaian, lalu menyimpan [naia.blend](art/naia/naia.blend). [export.py](art/naia/export.py) menulis GLB sementara dan menambahkan metadata humanoid, ekspresi dan MToon untuk [naia.vrm](godot-diorama/naia/naia.vrm). Hasil kedua jalur memiliki SHA-256 yang sama di VM. Dari root repo, jalankan **salah satu** baris. Baris kedua membangun ulang dan menimpa file .blend, jadi simpan edit manual lebih dulu.

```sh
blender -b art/naia/naia.blend --python-exit-code 1 -P art/naia/export.py
blender -b --factory-startup --python-exit-code 1 -P art/naia/build.py
```

2. Uji gerbang pertama dengan tag `v2.1.0-assetlib` gagal di empat fungsi impor/ekspor yang tidak mengembalikan nilai pada Godot 4.8. Revisi yang dipilih berhasil setelah perbaikan pemetaan shader. Untuk mengulang, salin Godette_vrm_v4.vrm dari vrm_samples tag tersebut ke root **salinan sementara** proyek Godot yang memakai addon di branch ini. Impor dengan `godot --import`, lalu jalankan dari salinan itu dengan path absolut ke [gate.gd](art/naia/gate.gd).

```sh
godot --rendering-method mobile --rendering-driver vulkan --resolution 480x520 -s /path/to/art/naia/gate.gd -- /tmp/gate.png
```

3. [verify.sh](art/naia/verify.sh) membuat salinan tanpa cache, membuka scene di proses baru, memindahkan cache .scn VRM, mengimpor ulang, menjalankan tes lagi, dan membandingkan PNG secara biner. Script juga mengekstrak commit lama dari Git. Pastikan objek `65b011b` tersedia lokal. Gunakan direktori hasil baru. Dari root repo Linux, jalankan

```sh
GODOT=godot xvfb-run -a art/naia/verify.sh "$(mktemp -d)"
```

4. Untuk merekam putaran 20 detik, sesudah impor jalankan dari godot-diorama dengan display aktif. Frame 24 fps diatur berdasarkan waktu animasi dan tidak mengukur kinerja.

```sh
out=$(mktemp -d)
godot --rendering-method mobile --rendering-driver vulkan --resolution 720x864 --fixed-fps 24 -s naia/capture.gd -- "$out" movie
ffmpeg -framerate 24 -i "$out/%04d.png" -c:v libx264 -pix_fmt yuv420p -crf 15 -movflags +faststart "$out/naia.mp4"
```

## Yang terbukti dan batas uji

[Log dan hash](art/naia/proof.txt) mencatat impor, proses baru, reimport dan pemuatan berikutnya. `Eyes/Blink` dan `Face/JawWidth` sama-sama mulai dari 0 dan bisa dibaca kembali pada 0, 0,5 dan 1. Tujuh pasangan PNG studio cocok byte demi byte pada mesin ini. `Blouse` memakai skin dan skeleton yang sama, diuji sembunyi dan tampil kembali. Glance adalah track Godot pada wrapper karena importer VRM membuat ulang pustaka ekspresi. Pada 1,0 detik kepala berputar 8,42°, pada 1,85 detik mata tertutup dan pada 2,0 detik terbuka lagi. Rig mengandung 18 tulang hasil impor, dengan bobot kaku untuk kepala dan dada. Uji ini belum membuktikan deformasi tubuh penuh atau retarget animasi eksternal.

Plaza memakai seed 123, pagi, sudut horizontal −0,74 rad, FOV 24,5°, jarak 1,31 dan kamera yang sama. NPC dan HUD disembunyikan. Pembanding memakai ID 4 berpakaian penuh. Naia diskalakan 1,12× dan digeser vertikal agar garis mata dan ukuran wajah sebanding. Animasi idle figur lama bergantung jam proses sehingga hasil antar-run bisa bergeser sedikit.

Seluruh bukti berasal dari Godot desktop Vulkan Forward Mobile pada llvmpipe. **Performa Android belum terverifikasi.** Belum ada pengujian HP, APK, tubuh penuh, tangan, rok, outfit kedua, simulasi rambut/dasi, jalan, angkat lengan, editor runtime, preset atau simpan/muat. Tahap berikutnya menunggu penilaian wajah.
