# Naia · tinjauan fase 1b

Revisi dari `bd39174` di `lane/e-iki-overhaul`. Semua PNG berasal dari viewport Godot 4.8. Camera studio dan plaza memakai pengaturan fase 1. Satu pengambilan tambahan menurunkan kamera untuk melihat kemeja sampai pinggang.

| Sudut | Fase 1 | Fase 1b |
| --- | --- | --- |
| Depan | [Sebelum](shots-naia/front.png) | [Sesudah](shots-naia-1b/front.png) |
| Tiga perempat | [Sebelum](shots-naia/quarter.png) | [Sesudah](shots-naia-1b/quarter.png) |
| Profil | [Sebelum](shots-naia/profile.png) | [Sesudah](shots-naia-1b/profile.png) |
| Plaza pagi | [Sebelum](shots-naia/plaza.png) | [Sesudah](shots-naia-1b/plaza.png) |

[Belakang](shots-naia-1b/back.png) · [Kemeja](shots-naia-1b/blouse.png) · [Setengah kedip](shots-naia-1b/half.png) · [Kedip penuh](shots-naia-1b/blink.png) · [Menoleh](shots-naia-1b/glance.png) · [Rahang maksimum](shots-naia-1b/jaw.png)

## Hasil pemeriksaan visual

- **Depan.** Warna iris, blush, tahi lalat, dan lengkung senyum dipertahankan. Bibir sedikit lebih berwarna. Perubahan lokal pada rahang sekarang menghindari area mulut agar sudut senyum tetap utuh ketika JawWidth mencapai 1.
- **Profil dan ¾.** Hidung lebih bulat, rahang bawah naik ke arah telinga dan dagu lebih maju. Bibir atas dan bawah punya volume terpisah. Setelah beberapa iterasi, sudut senyum terlihat dari samping. Pada 90° garisnya masih pendek dan iris tampak tipis di tepi mata. Bidang rongga mata dan kelengkungan kornea diubah agar mata jauh di 45° lebih terbuka. Poni masih dekat dengan ujung luar kelopak itu.
- **Belakang dan samping.** Kelompok ikal berselang-seling, helai pendamping dan bayangan madu memecah bentuk helm. Masih ada pertemuan helai yang keras dekat ubun-ubun dan beberapa ujung bertumpuk di belakang bahu. Rambut masih mengikuti kepala sebagai satu unit.
- **Kemeja.** Permukaan kain dibentuk mengikuti lipatan bahu, pangkal dasi, dada dan pinggang. Ada jahitan kerah, kancing bertepi dan garis sambungan panel. Lipatan di pinggang masih cenderung simetris dan dasi menutup sebagian jalur kancing. Potongan ini dibuat untuk uji visual, belum diuji saat lengan terangkat atau bentuk torso berubah.
- **Plaza dan kedipan.** Respons shader terhadap cahaya matahari hangat dikurangi sehingga batas poni dan kerah lebih jelas. Blush tetap lebih halus daripada di studio. Saat mata menutup, garis kelopak bertemu dan iris tertutup.

## Verifikasi

[Log dan hash](art/naia/proof-1b.txt) memuat hasil proses Godot terpisah sebelum dan setelah cache impor VRM dipindahkan dan diimpor ulang. Sembilan pasang PNG 1200 × 1440 cocok secara biner. Blink, JawWidth, visibilitas outfit, binding dan Glance lulus. Ekspor ulang [source Blender](art/naia/naia.blend) menghasilkan SHA-256 identik dengan [VRM](godot-diorama/naia/naia.vrm). Tidak ada dependensi atau aset pihak ketiga baru. Rincian plugin dan lisensi mengikuti [fase 1](FASE-1-NAIA.md).

Dari root repo, gunakan Godot 4.8 dan Vulkan. Untuk membuka preview dan menjalankan pengujian terpisah di Linux dengan Xvfb, gunakan

```sh
godot --path godot-diorama --import
godot --path godot-diorama --rendering-method mobile --rendering-driver vulkan --resolution 1200x1440 res://naia/studio.tscn
GODOT=godot xvfb-run -a art/naia/verify.sh "$(mktemp -d)"
```

## Kesiapan creator

Basis potret siap dinilai untuk prototipe kontrol wajah. Creator runtime belum dibangun. Basis tubuh, pembobotan pakaian untuk gerak dan koreksi saat morph tubuh masih diperlukan untuk creator lengkap. Mesh VRM berisi 178.848 segitiga sebelum LOD dan pass outline, naik dari 83.280 di fase 1. Rambut memakai 85.264 dan kemeja 44.920 segitiga. Angka ini berasal dari jumlah indeks sumber, bukan statistik frame. Uji dilakukan dengan Vulkan Mobile desktop pada llvmpipe. **Performa Android belum terverifikasi.**
