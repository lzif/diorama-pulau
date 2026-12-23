# Naia · fase 2

Branch `lane/e-iki-overhaul`, basis potret `191360e`. Jalankan dari root repo dengan Godot 4.8, Vulkan Mobile. Sumber orisinal Blender 4.3.2 di [art/naia](art/naia), termasuk generator `build.py` dan `wardrobe.py`. Build ulang dengan `blender -b --factory-startup --python-exit-code 1 -P art/naia/build.py`. VRM, plugin, alat dan lisensi mengikuti [fase 1](FASE-1-NAIA.md). Tidak ada aset referensi atau dependensi runtime baru.

## Menjalankan editor

Gambar dan pengukuran di sini merekam fase 2. Perubahan profil, jumlah segitiga baru dan uji slider setelah sculpt ada di [fase 3](FASE-3-PROFIL.md). [Fase 4](FASE-4-KARAKTER2.md) menambah pilihan Kirana dengan rig dan katalog busana sendiri.

[Video editor 26 detik](shots-naia-2/06/studio.mp4) · [Editor lanskap](shots-naia-2/06/studio.png) · [Potret](shots-naia-2/06/phone.png) · [Karakter di game](shots-naia-2/06/world.png) · [Hasil pengukuran](art/naia/proof-2.txt)

```sh
godot --path godot-diorama --import
godot --path godot-diorama --resolution 1280x720 res://naia/creator.tscn
godot --path godot-diorama --resolution 720x1280 res://naia/creator.tscn
```

Buka Gaya untuk preset, album, paduan dan acak. Di tab Pose, pilih Auto untuk kembali ke kedip dan senyum berkala. Tombol Plaza memakai area sumur dalam viewport editor. Untuk memuat slot tersimpan pada pemain dengan simulasi, HUD dan NPC game, jalankan scene opsional berikut. Scene ini memakai sistem save game yang sama dengan main.tscn. Masuk lewat main.tscn tetap memakai pemain lama.

```sh
godot --path godot-diorama res://naia/world.tscn -- slot=1
```

Enam bagian berikut mencatat tahapan secara kronologis. Bukti revisi terakhir ada di [folder 06](shots-naia-2/06). Adegan kerja dengan alat dan makan di world.tscn sementara menampilkan karakter lama selama aksi. Gerak tangan untuk alat dan mangkuk belum dipindahkan. **performa Android belum terverifikasi**.

## 01 · badan dan idle

[Depan](shots-naia-2/01/front.png) · [Samping](shots-naia-2/01/side.png) · [Belakang](shots-naia-2/01/back.png) · [Tangan](shots-naia-2/01/hand.png) · [Senyum](shots-naia-2/01/smile.png) · [Kedip](shots-naia-2/01/blink.png) · [Putaran 6 detik](shots-naia-2/01/idle.mp4)

```sh
godot --path godot-diorama --import
godot --path godot-diorama --resolution 720x1200 res://naia/runway.tscn
godot --path godot-diorama --resolution 720x1200 -s res://naia/review.gd -- /tmp/naia
```

Tambahkan `spin` setelah direktori keluaran untuk 96 frame pada 16 fps. Video dirangkai dengan FFmpeg. Set pertama memadukan kemeja dan bros lama dengan rok lilit, loafer dan gelang. Jari dimodelkan terpisah, tetap mengikuti pergelangan. Gerak rambut dan dasi memakai simpangan vertex bertahap mengikuti fase gerak kepala dan napas. Belum ada simulasi benturan. Pada revisi awal paha muncul di belakang rok lalu di depan saat kaki maju. Bagian tertutup dipangkas dan volume rok ditambah. Pertemuan pangkal jari masih bersudut dan beberapa helai tipis berkedip saat diputar.

Pengujian desktop llvmpipe. **performa Android belum terverifikasi**.

## 02 · struktur wajah dan proporsi

|Preset|Wajah|Siluet|
|---|---|---|
|Naia|[Depan](shots-naia-2/02/Naia.png)|[Ikal panjang](shots-naia-2/02/Naia-body.png)|
|Laras|[Depan](shots-naia-2/02/Laras.png)|[Bob belah samping](shots-naia-2/02/Laras-body.png)|
|Suri|[Depan](shots-naia-2/02/Suri.png)|[Cepol](shots-naia-2/02/Suri-body.png)|

Argumen tambahan `presets` pada review.gd. Ketiganya memakai palet yang sama. Laras punya bidang rahang lebih lebar, dagu panjang dan mata sempit yang lebih naik. Suri punya dagu pendek, mata lebih bulat dan mulut lebih kecil. Versi awal dua bob terlalu dekat siluetnya, lalu Suri diberi cepol. Masih ada sudut keras dekat belahan Laras. Kamera mengikuti tinggi mata, sehingga beda tinggi kurang terlihat pada foto terpisah.

Parameter lewat `avatar.apply_design(Dictionary)` dan `design.gd`. Sembilan kontrol struktur wajah, warna iris dan enam kontrol badan. Nilai numerik −1 hingga 1, netral 0. Tinggi global ±4,7%, tambahan torso ±2,5 cm dan tungkai ±3,6 cm sebelum skala. Rig memindahkan bahu, dada, panggul, lutut dan pergelangan. Bidang lokal di [sculpt.py](art/naia/sculpt.py) menggerakkan mesh bertetangga.

## 03 · rambut dan pakaian modular

|Tampilan|Depan|Belakang|
|---|---|---|
|Teluk|[Kemeja, rok lilit, loafer, gelang](shots-naia-2/03/day.png)|[Ikal](shots-naia-2/03/day-rear.png)|
|Senja|[Rajut, rok lebar, bot, jam](shots-naia-2/03/dusk.png)|[Poni samping](shots-naia-2/03/dusk-rear.png)|
|Campur A|[Pinggul lebar](shots-naia-2/03/mix.png)|[Cepol](shots-naia-2/03/mix-rear.png)|
|Campur B|[Pinggang lebar](shots-naia-2/03/mix2.png)|[Bob](shots-naia-2/03/mix2-rear.png)|

Gunakan argumen `clothes`. Dua poni independen, bagian belakang ikal atau bob dengan opsi tambahan cepol. Dasar dan highlight rambut dipadukan pada shader. Warna masing-masing slot mengubah panel utama, sementara aksen logam dan tepi tetap. Dua atasan menutup area tubuh yang sama. Masking permanen menghilangkan kulit torso bagian bawah, paha atas serta kaki dalam sepatu dari geometri. Garis rajut yang sempat putus sekarang mengikuti UV kain. Pengaruh lebar bahu, pinggang dan pinggul diterapkan ke potongan terkait. Sudut lengan menyesuaikan ruang tangan di samping rok. Ujung ikal luar masih berdekatan dengan bahu.

## 04 · editor

```sh
godot --path godot-diorama --resolution 1280x720 res://naia/creator.tscn
godot --path godot-diorama --resolution 720x1280 -s res://naia/ui_review.gd -- /tmp/naia-ui
```

[Lanskap](shots-naia-2/04/studio.png) · [Slider](shots-naia-2/04/face.png) · [Swatch](shots-naia-2/04/hair.png) · [Busana](shots-naia-2/04/look.png) · [Tanpa UI](shots-naia-2/04/hidden.png) · [Potret](shots-naia-2/04/phone.png) · [Wajah](shots-naia-2/04/mobile-face.png) · [Panel bawah](shots-naia-2/04/mobile-look.png) · [Dilipat](shots-naia-2/04/fold.png)

Tarik di ruang model untuk mengorbit, cubit atau gunakan roda mouse untuk zoom. Sesudah menyembunyikan UI, ketuk preview untuk kembali. Gambar kecil dihasilkan dari avatar oleh `thumbnails.gd` pada 512 × 512 sebelum impor. Angka slider −100 hingga 100 mewakili persen dari batas parameter.

Uji event ScreenTouch dan ScreenDrag buatan pada dua resolusi semula gagal menggeser slider. Setelah penanganan sentuhan langsung, tab, slider, scroll, orbit, pinch, reset kamera dan pemulihan UI lulus. Framing penuh disesuaikan agar tombol kamera tidak menutupi sepatu.

## 05 · album dan plaza

[Simpan lalu muat](shots-naia-2/05/saved.png) · [Setelah restart](shots-naia-2/05/restart.png) · [Plaza](shots-naia-2/05/plaza.png) · [Dua instance](shots-naia-2/05/pair.png)

Format JSON v1 memuat `version` dan `values`, dengan ID dan default di [design.gd](godot-diorama/naia/design.gd). Kode warna RGB enam digit. ID pilihan mengacu ke nama mesh. Pada fase 2, `user://naia-001.json` dimuat saat startup. Sejak [fase 5](FASE-5-BADAN.md#preset-dan-album), creator membuka slot terakhir yang disimpan atau dimuat dan mengingat pilihan pakaian. Duplikat menulis slot berikutnya. Panah memilih slot untuk Simpan atau Muat. Versi asing ditolak. Riwayat sampai 80 perubahan serta kunci acak berlaku selama sesi. Satu drag dihitung satu perubahan.

Tombol Plaza membuat instance baru di dunia dari WorldBuilder dan Daylight. `res://naia/plaza_view.tscn` juga bisa dibuka mandiri. Ini pratinjau plaza tanpa NPC atau simulasi. Pemain dan save di main.tscn tetap seperti semula. Kamera awal terhalang dedaunan dan satu bot masuk ke paving. FOV diperlebar dan posisi kaki dinaikkan mengikuti tinggi batu.

Dua proses Godot menghasilkan nol kegagalan saat memeriksa round trip, duplikat, undo/redo, kunci, reset, nilai rusak, restart, kesamaan data dunia serta isolasi material dan rahang. Jalankan pada direktori uji kosong.

```sh
export XDG_DATA_HOME="$(mktemp -d)"
for mode in write restart; do
  godot --path godot-diorama --resolution 1280x720 -s res://naia/album_review.gd -- /tmp/naia-album "$mode"
done
```

## 06 · pose, ekspresi, batas dan LOD

[Depan](shots-naia-2/06/front.png) · [¾](shots-naia-2/06/quarter.png) · [Profil](shots-naia-2/06/profile.png) · [Plaza lama](shots-naia-2/06/plaza-old.png) · [Plaza baru](shots-naia-2/06/plaza-new.png) · [Preview plaza](shots-naia-2/06/plaza.png)

Dua potret plaza memakai main.tscn, pagi, yaw −0,74 radian, FOV 24,5° dan posisi kamera sama. Untuk menyetarakan garis mata dan lebar kepala, skala visual pemain bubut ID 4 adalah 0,275 dan Naia 1,12. Gambar [badan penuh di world](shots-naia-2/06/world.png) memakai skala preset sesungguhnya. Tes world menggerakkan pemain lewat input joystick lalu mengatur posisi dan kamera untuk foto di sumur. Scene game opsional mewarisi skrip main.gd. Mengganti skrip pada instance main.tscn awalnya menyisakan DirectionalLight3D saat keluar, sehingga world.tscn sekarang langsung membuat root dengan skrip turunan.

|Nilai|Netral|Senyum|Kaget|Kedip|Idle|Jalan|Angkat lengan|
|---|---|---|---|---|---|---|---|
|Minimum|[Depan](shots-naia-2/06/min-Netral.png)|[Depan](shots-naia-2/06/min-Senyum.png)|[Depan](shots-naia-2/06/min-Kaget.png)|[Depan](shots-naia-2/06/min-Kedip.png)|[Depan](shots-naia-2/06/min-Idle.png) · [Sisi](shots-naia-2/06/min-Idle-side.png)|[Depan](shots-naia-2/06/min-Jalan.png) · [Sisi](shots-naia-2/06/min-Jalan-side.png)|[Depan](shots-naia-2/06/min-Angkat.png) · [Sisi](shots-naia-2/06/min-Angkat-side.png)|
|Default|[Depan](shots-naia-2/06/base-Netral.png)|[Depan](shots-naia-2/06/base-Senyum.png)|[Depan](shots-naia-2/06/base-Kaget.png)|[Depan](shots-naia-2/06/base-Kedip.png)|[Depan](shots-naia-2/06/base-Idle.png) · [Sisi](shots-naia-2/06/base-Idle-side.png)|[Depan](shots-naia-2/06/base-Jalan.png) · [Sisi](shots-naia-2/06/base-Jalan-side.png)|[Depan](shots-naia-2/06/base-Angkat.png) · [Sisi](shots-naia-2/06/base-Angkat-side.png)|
|Maksimum|[Depan](shots-naia-2/06/max-Netral.png)|[Depan](shots-naia-2/06/max-Senyum.png)|[Depan](shots-naia-2/06/max-Kaget.png)|[Depan](shots-naia-2/06/max-Kedip.png)|[Depan](shots-naia-2/06/max-Idle.png) · [Sisi](shots-naia-2/06/max-Idle-side.png)|[Depan](shots-naia-2/06/max-Jalan.png) · [Sisi](shots-naia-2/06/max-Jalan-side.png)|[Depan](shots-naia-2/06/max-Angkat.png) · [Sisi](shots-naia-2/06/max-Angkat-side.png)|
|Silang +/−|[Depan](shots-naia-2/06/cross-Netral.png)|[Depan](shots-naia-2/06/cross-Senyum.png)|[Depan](shots-naia-2/06/cross-Kaget.png)|[Depan](shots-naia-2/06/cross-Kedip.png)|[Depan](shots-naia-2/06/cross-Idle.png) · [Sisi](shots-naia-2/06/cross-Idle-side.png)|[Depan](shots-naia-2/06/cross-Jalan.png) · [Sisi](shots-naia-2/06/cross-Jalan-side.png)|[Depan](shots-naia-2/06/cross-Angkat.png) · [Sisi](shots-naia-2/06/cross-Angkat-side.png)|
|Silang −/+|[Depan](shots-naia-2/06/inverse-Netral.png)|[Depan](shots-naia-2/06/inverse-Senyum.png)|[Depan](shots-naia-2/06/inverse-Kaget.png)|[Depan](shots-naia-2/06/inverse-Kedip.png)|[Depan](shots-naia-2/06/inverse-Idle.png) · [Sisi](shots-naia-2/06/inverse-Idle-side.png)|[Depan](shots-naia-2/06/inverse-Jalan.png) · [Sisi](shots-naia-2/06/inverse-Jalan-side.png)|[Depan](shots-naia-2/06/inverse-Angkat.png) · [Sisi](shots-naia-2/06/inverse-Angkat-side.png)|

Dua kombinasi silang membalik tanda setiap parameter numerik sesuai urutan di design.gd. Saya meninjau 20 frame ekspresi dan 30 frame pose. Uji ini mengambil sampel gerak. Belum ada pemeriksaan benturan kontinu di setiap frame. [Ekstrem silang](shots-naia-2/06/cross-Senyum.png) masih memperlihatkan sudut pipi yang tajam. [Profil](shots-naia-2/06/profile.png) memperlihatkan bentuk bersegi di ujung ikal. [Siku saat terangkat](shots-naia-2/06/base-Angkat.png) cenderung kaku. Langkah memakai rotasi pinggul, lutut dan pergelangan kaki serta koreksi rok Stride. Telapak belum dikunci ke tanah dengan IK.

[Naia dimuat ulang](shots-naia-2/06/restored-Naia.png) · [Laras](shots-naia-2/06/restored-Laras.png) · [Suri](shots-naia-2/06/restored-Suri.png) · [Dua warna dan dua rahang](shots-naia-2/06/pair.png) · [Slider potret](shots-naia-2/06/mobile-face.png) · [UI disembunyikan](shots-naia-2/06/hidden.png)

### Pengukuran desktop

Godot 4.8 stable, Vulkan Mobile, llvmpipe LLVM 19.1.7, Xvfb. Layar 1280 × 720, preview 736 × 720, VSync mati. Setiap sampel dimulai setelah 24 frame pemanasan. Durasi 90 interval dihitung dengan jam monotonic sampai frame_post_draw. FPS dihitung dari jumlah frame dibagi waktu total. Pembanding awal memakai model checkpoint 5, diukur dengan benchmark.gd sebelum optimasi. Aktivitas slider mengubah nilai HSlider rahang setiap frame. Plaza memakai editor terbuka, dengan world builder dan pencahayaan pagi, tanpa NPC. Angka memori adalah alokasi statis Godot, tidak mencakup seluruh proses atau VRAM.

|Skenario|FPS awal|FPS sesudah|Rata-rata ms sesudah|p95 ms sesudah|MiB sesudah|
|---|---:|---:|---:|---:|---:|
|Studio penuh|21,92|24,51|40,80|72,10|69,0|
|Wajah diam|13,56|14,44|69,27|93,27|69,5|
|Slider rahang|13,86|14,41|69,41|94,56|69,5|
|Plaza|5,52|5,77|173,43|203,69|77,1|

Target 30 FPS belum tercapai di renderer perangkat lunak ini. Tidak ada hasil emulator atau HP fisik. **performa Android belum terverifikasi**.

- Jumlah indeks VRM dibagi tiga, sebelum pass outline dan LOD, turun dari 178.848 segitiga pada potret 1b menjadi 156.588 untuk seluruh katalog. Checkpoint 5 sempat mencapai 226.824. Set Naia yang terlihat turun dari 178.232 pada checkpoint 5 menjadi 118.520.
- Kemeja turun dari 44.152 ke 18.744 dan Waves dari 61.024 ke 29.616. Face tetap 34.272, Eyes 2.776, Features 4.416. LOD hasil impor ada pada 38 dari 39 surface aktif. Bias LOD 2,0 untuk wajah dan 0,69 untuk bagian lain. Mesh yang disembunyikan tetap menghuni memori.
- Rambut opaque. Pass outline tambahan di luar wajah hanya aktif saat dekat. Studio penuh mencatat 74.738 primitif viewport setelah optimasi, sebelumnya 188.708. Jumlah ini termasuk pass yang dirender. Rig 18 tulang. Dari 27 binding shape key aktif, perubahan parameter diterapkan hanya pada binding terkait. Kedip dan ekspresi tetap diperbarui tiap frame.

### Reproduksi

```sh
GODOT=godot xvfb-run -a art/naia/verify-creator.sh "$(mktemp -d)"
```

Video disusun dari 416 frame Godot 960 × 540 pada 16 fps. Waktu dikendalikan oleh demo.gd yang memakai handler editor. Kecepatan pemutaran video terpisah dari benchmark. Saya membuka hasil encode dan memeriksa sampel putaran, ekspresi, perubahan rambut, slider, paduan, pose, penyimpanan, pemuatan dan plaza. Gunakan profil kosong agar video tidak menyentuh album yang sudah ada.

```sh
frames="$(mktemp -d)"
XDG_DATA_HOME="$(mktemp -d)" godot --path godot-diorama --resolution 960x540 --disable-vsync -s res://naia/demo.gd -- "$frames"
ffmpeg -framerate 16 -i "$frames/%04d.png" -c:v libx264 -crf 16 -preset fast -pix_fmt yuv420p -movflags +faststart studio.mp4
```

Verifikasi ulang lewat verify-creator.sh selesai dengan kode keluar 0. Pada pengulangan, studio penuh 24,97 FPS, slider 16,23 FPS dan plaza 5,96 FPS. Log lengkap kedua pengukuran ada di [proof-2.txt](art/naia/proof-2.txt). Driver llvmpipe melaporkan fallback MSAA 2× ke 1× ketika inspeksi verbose. Sebagian garis rambut dan tepi tipis terlihat bergerigi.
