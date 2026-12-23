# Naia · fase 2

Branch `lane/e-iki-overhaul`, basis potret `191360e`. Jalankan dari root repo dengan Godot 4.8, Vulkan Mobile. Sumber orisinal Blender 4.3.2 di [art/naia](art/naia), termasuk generator `build.py` dan `wardrobe.py`. Build ulang dengan `blender -b --factory-startup --python-exit-code 1 -P art/naia/build.py`. VRM, plugin, alat dan lisensi mengikuti [fase 1](FASE-1-NAIA.md). Tidak ada aset referensi atau dependensi runtime baru.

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

Format JSON v1 memuat `version` dan `values`, dengan ID dan default di [design.gd](godot-diorama/naia/design.gd). Kode warna RGB enam digit. ID pilihan mengacu ke nama mesh. `user://naia-001.json` dimuat saat startup. Duplikat menulis slot berikutnya. Panah memilih slot untuk Simpan atau Muat. Versi asing ditolak. Riwayat sampai 80 perubahan serta kunci acak berlaku selama sesi. Satu drag dihitung satu perubahan.

Tombol Plaza membuat instance baru di dunia dari WorldBuilder dan Daylight. `res://naia/plaza_view.tscn` juga bisa dibuka mandiri. Ini pratinjau plaza tanpa NPC atau simulasi. Pemain dan save di main.tscn tetap seperti semula. Kamera awal terhalang dedaunan dan satu bot masuk ke paving. FOV diperlebar dan posisi kaki dinaikkan mengikuti tinggi batu.

Dua proses Godot menghasilkan nol kegagalan saat memeriksa round trip, duplikat, undo/redo, kunci, reset, nilai rusak, restart, kesamaan data dunia serta isolasi material dan rahang. Jalankan pada direktori uji kosong.

```sh
export XDG_DATA_HOME="$(mktemp -d)"
for mode in write restart; do
  godot --path godot-diorama --resolution 1280x720 -s res://naia/album_review.gd -- /tmp/naia-album "$mode"
done
```
