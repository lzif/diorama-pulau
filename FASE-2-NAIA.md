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
