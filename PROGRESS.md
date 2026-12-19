# Diorama Pulau · 0.9.0 (code 27)

## Status

Implementasi kendali dari sasaran selesai. [Desain dan peta aksi](DESAIN-UI-090.md) mencakup 43 tindakan lama. Format simpanan dunia tetap. Pengaturan ukuran tombol tersimpan terpisah.

- Ketukan dunia dan tombol mengunci sasaran saat jari turun. Perubahan aksi, biaya atau sasaran saat ditahan membatalkan perintah tanpa biaya. Sebelas tindakan berisiko meminta tahan 0,8 detik dan lepas di dalam tombol.
- Kartu nonaktif memperlihatkan alasannya. Halaman tambahan menjaga semua pilihan bisa dibuka. Jeda menyatukan status lengkap, catatan, pengaturan, Debug dan akses mode.
- Tinjauan ulang memeriksa cubit cepat, perubahan pompa saat disentuh, rumah milik wajah lama, keterbacaan percakapan panjang serta penempatan setelah masuk dari Kamera Dewa.

## Verifikasi

Godot 4.8 stabil di Linux menjalankan 19 suite dengan data terpisah per proses. Seluruh 1.018 pemeriksaan lulus. Uji tambahan selama 240 frame memeriksa batal cepat, tahan dengan waktu nyata, satu kali pemotongan biaya dan pemulihan ukuran tombol.

Dari direktori `godot-diorama` dengan Godot di PATH, jalankan semua suite dengan cara berikut.

```sh
set -e
for suite in tests/test_*.gd
do
    XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --script "res://$suite"
done
```

`tests/capture_views.gd` menghasilkan 17 gambar 1280 × 720 dengan renderer Mobile Vulkan, Xvfb dan llvmpipe. Tampilan pagi, senja, malam, kamera Dewa, lembar warga, Jeda, Bangun dan Kuasa sudah diperiksa. Untuk mengulang pada mesin dengan layar dan Vulkan, gunakan direktori data baru.

```sh
shots="$(mktemp -d)"
echo "$shots"
XDG_DATA_HOME="$(mktemp -d)" godot --path . --rendering-method mobile \
    --resolution 1280x720 --fixed-fps 30 --script tests/capture_views.gd -- "$shots"
```

## Verifikasi perangkat yang masih terbuka

Paket Android belum dibuat di lingkungan ini. Build rilis dan penandatanganan dilakukan di mesin rilis. Uji pembaruan dari 0.8.1 dengan simpanan lama, sentuhan di tepi layar, perpindahan aplikasi saat menahan, suara dan FPS di HP masih menunggu perangkat fisik. Angka profil renderer perangkat lunak hanya mewakili lingkungan uji Linux.
