# Diorama Pulau Tes 0.19.0

## Integrasi dan konflik

Pemeriksaan langsung ke origin, fetch dan merge-base mengonfirmasi `main` di `34a329bd030b4ed2dfc97fbaafe5a997a2159fe4` dan `lane/e-iki-overhaul` di `615bbfb35e620eabce8f018ed8c271d9d1d294c8`. Tag v0.18.0 juga menunjuk ke 615bbfb. GitHub mencatat APK 0.18.0 berukuran 49.776.956 byte dengan SHA-256 yang cocok dengan salinan lokal.

Branch `lane/e-merge-main` dibuat dari origin/main. [Merge b7ef0a8](https://github.com/lzif/diorama-pulau/commit/b7ef0a888555360b7ecbadd7cbaa90f409007805) memiliki kedua induk di atas dalam urutan itu. **Nol konflik.** Main sudah merupakan ancestor overhaul sehingga tidak ada bagian berkas yang perlu dipilih atau diselesaikan manual. Pohon Git hasil merge identik dengan 615bbfb.

- Dibandingkan main, kode HUD, panel aksi, pagar diagonal, rangkaian dan navigasi di scripts/sim tetap utuh. Perbedaan dalam scripts terbatas pada camera_rig.gd untuk ruang panel dan pemulihan offset, main.gd untuk pembingkaian Kuasa dan main_feedback.gd untuk petunjuk avatar slot.
- Empat pose dan kontrolnya tetap seperti di 615bbfb. Tidak ada perubahan gameplay, rig atau save untuk rilis ini. Versi Android Tes dan override poles naik dari 0.18.0 (41) ke 0.19.0 (42). Preset Android biasa tetap 0.14.0 (37).
- Kedua workflow menerima push branch kerja. Godot Mobile juga menerima push main dan memeriksa versi baru. CI mengekspor APK tanpa tanda tangan untuk pemeriksaan internal. Rilis menggunakan preset Android Tes bertanda tangan.

## Bukti visual pada ukuran HP

Saya membuka 12 PNG baru dari Godot 4.8 Vulkan Mobile di Xvfb dengan llvmpipe. Gambar potret 390×844 dan lanskap 844×390. Sentuhan disimulasikan.

| Tampilan | Penilaian |
| --- | --- |
| [Ghost diagonal](cek/merge-main-019/ghost.png) | Pratinjau hijau toska dan kedua cincin terlihat. Panel bawah terpisah dari rel. Panjang 3,76 m, sudut 29°, 4 kayu, 60 mnt, lelah +8 dan Pasang terbaca. Label status di kiri atas kecil dan kabur. |
| [Rangkaian](cek/merge-main-019/run.png) | Panel menyebut 2 ruas dan lelah +16. Kayu terpasang, ruas kuning terkunci dan ujung toska bisa dibedakan. Ruas kuning di kanan tampak sangat pendek dari sudut ini. |
| [Sesudah Pasang](cek/merge-main-019/placed.png) dan [HUD](cek/merge-main-019/hud.png) | Panel melaporkan 2 ruas terpasang dan sisa 4 kayu. Setelah Selesai, analog dan aksi Bicara kembali. Lingkaran efek melintasi rel sesaat. |
| Peluk [potret](cek/merge-main-019/peluk.png) · [lanskap](cek/merge-main-019/peluk-lanskap.png) | Tangan bertumpuk di pinggang, jari sisi jauh hanya tampak sebagian. |
| Rangkul [potret](cek/merge-main-019/rangkul.png) · [lanskap](cek/merge-main-019/rangkul-lanskap.png) | Tangan di bahu dan pertemuan telapak dekat gelang terbaca. Sepatu berdekatan. |
| Tatap [potret](cek/merge-main-019/tatap.png) · [lanskap](cek/merge-main-019/tatap-lanskap.png) | Telapak terangkat bertemu di antara kedua badan. Jari saling menutupi. Rambut hampir bersentuhan di fase Gesek. |
| Sangga [potret](cek/merge-main-019/sangga.png) · [lanskap](cek/merge-main-019/sangga-lanskap.png) | Kontak di pinggang terlihat, tangan belakang tersembunyi sebagian dan siluet kaki bertumpuk. |

Pada bingkai Penuh, wajah dan kaki masuk layar. UI tidak menutup wajah di kedua orientasi. Tidak terlihat tembus badan yang mencolok di sampel ini. Tumpang tindih jari dan kaki membuat clipping kecil sulit dipastikan. Uji jarak telapak hanya mengukur jarak ke target rig, sehingga tidak menjamin permukaan model bebas penetrasi di setiap frame.

## Uji lokal

- Godot 4.8 stable dengan XDG_DATA_HOME terpisah untuk setiap tes. Impor, menu Tes, adegan mandiri, 36 skrip `tests/test_*.gd` dan `naia/test_chain.gd` lulus. Proses pembungkus pertama berakhir dengan status 143 saat tes resume. Log resume selesai dengan 106 lulus. Saya mengulang resume untuk memeriksa kode keluar dan menjalankan seluruh sisa suite secara terpisah.
- Termasuk 177 pemeriksaan simulasi, 28 diagonal, 13 rangkaian, 13 navigasi dengan 1.800 rute dan 8 pemeriksaan lintas mode. [Tes lintas mode](godot-diorama/tests/test_menu_pulau.gd) membuka Sangga, keluar ke Pulau slot 001, memasang pagar, memeriksa pemulihan kamera dan pergantian mode serta memuat ulang dua ruas beserta arah dan navigasinya.
- Uji tambahan untuk tangkapan pagar lulus 24 pemeriksaan. Simulasi aktif, posisi pemain diatur, kamera diberi 25 frame untuk stabil sebelum proyeksi dan waktu kerja dipercepat. Batal, biaya, collider, save pagar lama, sambungan, tabrakan, Urung, Pasang, Selesai dan kembali ke adegan diperiksa.
- `naia/duet/review.gd` lulus pada dua orientasi. Empat pose, tiga fase, semua arah pergantian pose, pergantian di tengah gerak, busana, tempo, jeda, orbit, cubit, sudut kamera, Keluar dan Kembali diperiksa. Galat maksimum titik telapak terhadap target sekitar 0,00000031 m. Potret juga membuka Studio, Plaza, Pulau dan slot. `naia/figure_review.gd` lulus untuk Naia dan Kirana di 576×324.
- Tidak ditemukan regresi gabungan yang perlu diperbaiki. Instalasi, pembaruan, ikon launcher, sentuhan, performa dan rendering pada Android fisik belum diuji.
