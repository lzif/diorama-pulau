# Ronde 4 · Diorama Tes 0.17.0 · Naia dan Kirana

[Galeri](cek/duet/) · [Kontrol 390×844](cek/duet/sangga-dekat.png) · [360×640](cek/duet/pendek.png) · [844×390](cek/duet/lanskap.png)

**18+** Kedua karakter dewasa. Beberapa tangkapan layar memuat ketelanjangan.

## Coba Sangga

Buka **Adegan intim 18+**, pilih **Tatap** dan **Dekat**, lalu ketuk **Sangga**. Naia menekuk lutut dan bersandar miring. Kirana membuka pijakan dan menyangga punggung serta pinggang Naia. Perhatikan tangan saat keduanya merendah. Di **Wajah**, perubahan tatapan dari Rayu ke Gesek lalu Reda lebih mudah terlihat.

Keempat sudut dan pose bisa dipilih langsung. Warna hijau menandai sudut dan warna persik menandai tujuan pose serta fase. Seret untuk memutar, cubit untuk zum, ketuk sudut aktif untuk mengembalikan bingkai. Tombol − dan + mengatur tempo dari 0,5× hingga 2× dalam langkah 0,25×. Ketuk angkanya untuk kembali ke 1×. Memilih pose lain atau fase melanjutkan gerak dari jeda.

Tombol [busana per karakter](cek/duet/campur.png) menampilkan kondisi sekarang. Ketuk untuk berpindah dari Lengkap ke Pakaian dalam, Telanjang, lalu Lengkap. [Jeda dan kamera manual](cek/duet/jeda.png) memperlihatkan petunjuk pemulihan sudut. Kontrol berukuran minimal 48 unit pada sisi terpendek dengan ruang tersendiri di luar bidang gestur.

## Penilaian visual

Saya membuka hasil render Godot Vulkan Mobile melalui Xvfb dan llvmpipe. Setiap strip memuat enam sampel dengan lebar asli 390 piksel per frame dan bagian kontrol dipotong. Strip fase melewati Rayu, Gesek, Reda, lalu mulai kembali ke Rayu.

| Pose | Rayu | Gesek | Reda | Sudut lain | Strip |
| --- | --- | --- | --- | --- | --- |
| Peluk | [Penuh](cek/duet/rayu.png) | [Penuh](cek/duet/gesek.png) | [Penuh](cek/duet/reda.png) | [Dekat](cek/duet/dekat.png) · [Wajah](cek/duet/wajah.png) · [Sisi](cek/duet/sisi-20.png) | [Fase](cek/duet/fase-peluk.png) · [Gerak](cek/duet/gerak-peluk.png) |
| Rangkul | [Penuh](cek/duet/rangkul-rayu.png) | [Penuh](cek/duet/rangkul-gesek.png) | [Penuh](cek/duet/rangkul-reda.png) | [Dekat](cek/duet/rangkul-dekat.png) · [Wajah](cek/duet/rangkul-wajah.png) · [Sisi](cek/duet/rangkul-sisi.png) | [Fase](cek/duet/fase-rangkul.png) · [Gerak](cek/duet/gerak-rangkul.png) |
| Tatap | [Penuh](cek/duet/tatap-rayu.png) | [Penuh](cek/duet/tatap-gesek.png) | [Penuh](cek/duet/tatap-reda.png) | [Dekat](cek/duet/tatap-dekat.png) · [Wajah](cek/duet/tatap-wajah.png) · [Sisi](cek/duet/tatap-sisi.png) | [Fase](cek/duet/fase-tatap.png) · [Gerak](cek/duet/gerak-tatap.png) |
| Sangga | [Penuh](cek/duet/sangga-rayu.png) | [Penuh](cek/duet/sangga-gesek.png) | [Penuh](cek/duet/sangga-reda.png) | [Dekat](cek/duet/sangga-dekat.png) · [Wajah](cek/duet/sangga-wajah.png) · [Sisi](cek/duet/sangga-sisi.png) | [Fase](cek/duet/fase-sangga.png) · [Gerak](cek/duet/gerak-sangga.png) |

- **Sangga** paling jelas di Dekat. Garis miring kedua tubuh, kepala yang saling mendekat dan tangan di pinggang terbaca bersama. Pada percobaan awal lutut Naia keluar dari rok, paha Kirana memotong kelim, telapak meleset hingga 8,3 cm dan kamera memotong wajah Naia. Saya mengubah pijakan, arah lutut, bentuk kain saat melangkah, sasaran lengan dan bingkai kamera. Pada hasil akhir tangan penopang di belakang masih tersembunyi. Di Sisi kedua tungkai dalam dan sepatu kadang bertumpuk secara visual.
- **Tatap** mempertahankan dua wajah dan telapak di antara tubuh. Perbedaan tinggi jari dan tekukan siku mengurangi kesan bercermin. Saya menggeser titik temu menjauh dari poni. Masih ada celah kecil di ujung jari dan helai tipis bisa tampak menyentuh jari saat orbit ekstrem.
- **Rangkul** paling jelas menunjukkan susunan tangan dekat gelang. Jari lebih rapat dan mengikuti ayunan, tetapi jari di bahu masih tampak sejajar. Perbedaan fase paling samar di pose ini. Rig berhenti di pergelangan. Shader melengkungkan jari dan kuku tanpa sendi per ruas.
- **Peluk** memperlihatkan kedua wajah dari sudut utama. Tangan di dada lebih rendah sehingga poni lebih bebas. Siku Naia yang mengarah ke kamera tetap terlihat pendek. Saat zum dari Sisi, tombol sempat menutup dahi. Bingkai manual kini mengikuti posisi kepala. Zum maksimum atau orbit belakang masih bisa mengeluarkan tangan dari bingkai atau menyembunyikan satu wajah.
- [Peluk → Rangkul](cek/duet/alih.png), [Rangkul → Tatap](cek/duet/alih-tatap.png) dan [Tatap → Sangga](cek/duet/alih-sangga.png) masing-masing 1,65 detik. [Sangga → Peluk](cek/duet/alih-peluk.png) memadukan tiga gerak selama 3,63 detik. Tidak terlihat lompatan besar di sampel akhir. Jari sempat bertumpuk ketika tangan berputar turun. Kontak belakang dan kain masih berisiko beririsan dari sudut lain.

## Pengujian lokal

- Godot 4.8 stable meluluskan impor, menu Tes, adegan mandiri, 33 skrip tests/test_*.gd dan naia/test_chain.gd dengan data terisolasi. Sesi pertama terhenti saat test_sim. Pengulangan test_sim lulus dengan 177 pemeriksaan dan seluruh skrip sisanya lulus.
- Uji Vulkan 390×844, 360×640 dan 844×390 lulus. Cakupan termasuk 12 arah perpindahan pose, perubahan tujuan saat menurun dan berbalik, fase, jeda, batas tempo, perubahan pakaian, rotasi, zum dan pemulihan kamera. Galeri mencatat perpindahan sendi maksimum 2,21 cm dan rotasi 7,13° per 1/60 detik. Galat pusat telapak terhadap sasaran IK di pose menetap kurang dari 0,003 mm. Ini tidak mengukur benturan permukaan.
- Untuk mengulang galeri dari godot-diorama, jalankan `godot --audio-driver Dummy --rendering-method mobile --rendering-driver vulkan --resolution 390x844 -s res://naia/duet/review.gd -- /tmp/cek-duet gallery` pada layar Vulkan.
- Preset Android Tes memakai `id.luki.dioramapulau.poles`, versi 0.17.0 (40), arm64-v8a saja, tanpa flag debuggable. Tanda tangan v2 dan v3 valid dengan sertifikat yang sama seperti 0.16.0. Ikon adaptif memuat background, foreground dan monochrome. Seluruh 25 berkas mipmap identik dengan 0.16.0. aapt2 masih memperingatkan referensi tambahan themed_icon.xml yang hilang. Ikon launcher yang dirujuk aplikasi adalah icon.xml dan tersedia.
- Aset dari APK membuka naia/tes.tscn versi 0.17.0 dan menjalankan keempat pose × tiga fase di Godot Linux. Instalasi, ikon launcher, sentuhan fisik dan performa Android belum diuji pada perangkat.
