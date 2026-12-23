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
