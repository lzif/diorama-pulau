# Diorama Pulau Tes 0.20.0 · Ronde 6

Remote main dan tag v0.19.0 terverifikasi di `fbedfbe0627eec3cb08e15bc1589086ad415d19c`. Branch `lane/e-polish-ronde6` dibuat dari origin/main pada commit itu.

## Hasil visual

Screenshot diambil langsung dari Godot 4.8 stable dengan Vulkan Mobile dan llvmpipe di Linux. Saya membuka dan membandingkan gambar pada resolusi aslinya. Jarak kamera Pulau sedikit berbeda saat dunia dibuka. Ukuran dan posisi HUD dibandingkan pada viewport yang sama.

| Tampilan | Sebelum | Sesudah | Penilaian |
| --- | --- | --- | --- |
| HUD 390×844 | [Awal](cek/poles-020/hud390-before.png) | [Hasil](cek/poles-020/hud390-after.png) | Huruf yang sebelumnya pecah kini terbaca. Badan, Lapar dan Lelah sejajar dengan meter. Panel tetap sekitar 117×53 piksel, terpisah dari jam dan tidak menutupi pemain. |
| HUD 360×640 | [Awal](cek/poles-020/hud360-before.png) | [Hasil](cek/poles-020/hud360-after.png) | Ketiga label terbaca dan meter tetap cukup panjang. Jarak panel dengan jam sempit. |
| HUD 844×390 | [Awal](cek/poles-020/hud844-before.png) | [Hasil](cek/poles-020/hud844-after.png) | Panel kembali ringkas setelah rotasi. Tinggi bertambah sekitar dua piksel. |
| Sangga 390×844 | [Awal](cek/poles-020/sangga-gesek-before.png) | [Hasil](cek/poles-020/sangga-gesek-after.png) | Dalam bingkai Penuh fase Gesek, jari dan bagian sarung tangan Kirana terlihat di sisi luar bahu Naia. Keempat sepatu terpisah. Lengan belakang masih tertutup dan lutut bagian dalam nyaris bersinggungan dengan betis di belakangnya. |

HUD memakai tiga baris label dan meter dengan ukuran huruf langsung 40 unit di potret tinggi dan 22 di lanskap. Panel menyesuaikan tinggi isi saat rotasi. Tumpuan tangan kanan Kirana mengikuti bahu luar Naia. Posisi pijakan dan arah tekukan lutut berubah khusus saat masuk Sangga. Kamera tetap sama. Hasil juga tampak di Rayu, Reda dan [lanskap](cek/poles-020/sangga-lanskap.png). Pada sudut orbit lain kaki dapat kembali bertumpuk. Kontak permukaan jari dan kain di setiap frame belum dapat dipastikan.

## Cakupan dan pengujian

- Uji input sempat gagal karena panel baru menggunakan GridContainer. Panel kembali memakai baris HBoxContainer. Tes input, lembar aksi, mode, pekerjaan, menu Pulau dan lanskap lulus saat diulang tanpa mengubah tes.

- Godot 4.8 lulus review empat pose dan tiga fase di 390×844 serta 844×390. Pemeriksaan baru mengukur posisi sarung tangan terhadap bahu dan jarak antarkaki sepanjang sumbu horizontal kamera. Galat telapak terhadap target rig paling besar sekitar 0,00000031 m.
- Android Tes dan override poles naik ke 0.20.0 (43). Preset biasa tetap. Kedua workflow mengenali branch ini.
- Jurnal, story dan gelar ditunda untuk menjaga lingkup dan anggaran. Tidak ada perubahan parsial pada ketiganya. File ghost placement bangunan dan navigasi pintu warga tidak disentuh.
- Android fisik belum diuji, termasuk pemasangan, pembaruan, sentuhan, kinerja dan rendering di perangkat.
