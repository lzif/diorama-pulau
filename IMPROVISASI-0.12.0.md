# 0.12.0 · Janji Seporsi · code 35

Sambungan pasar ke hubungan antarorang: tas kosong bukan akhir percakapan.
Pemain boleh menjanjikan satu bekal kepada warga yang lapar dan tidak
membawa pangan, lalu bekerja atau barter dan kembali sebelum tenggat.
Janji bukan quest wajib; mengabaikan kebutuhan tanpa berjanji tidak dihukum.

## Irisan rilis

- Satu janji aktif milik wajah sekarang, kepada satu warga ber-ID.
  Penerima lapar minimal 55 dan bekalnya kosong; pemain bertangan kosong.
  Kalau pemain sudah membawa pangan, gunakan Beri Pangan langsung.
- Janji memakan 5 menit, tenggat 6 jam game sejak diucapkan. Tahan 0,8
  detik agar tidak terucap karena salah sentuh. Tidak ada hadiah saat
  berjanji, dan hanya sekali setiap 24 jam game per wajah.
- Beri Pangan biasa kepada penerima melunasi janji. Warga tetap makan,
  bekerja, dan berpindah; bekal tetap berguna walau ia sudah kenyang.
  Rayu, jual ke lumbung, atau beri ke orang lain tidak melunasi.
- Lunas menambah hormat 1 di luar pemberian biasa dan ingatan janji +3.
  Lewat tenggat mengurangi hormat serta sayang masing-masing 2 dan
  meninggalkan ingatan -3. Tidak mengarang saksi atau rumor.
- Tidur dan catch-up memajukan tenggat. Penerima mati menggugurkan janji
  tanpa denda; pemain mati menutup janji wajah lama dalam kronik,
  tidak mengalihkan tugas atau reputasi kepada wajah baru.
- Kartu warga, kabar Bicara, dan catatan ringkas di jam menunjukkan
  kebutuhan atau janji. Tidak ada panel quest baru. Skema save naik ke
  10; skema lama dimigrasi tanpa mengarang janji masa lalu.

## Gerbang selesai

Semua `tests/test_*.gd` hijau, nol SCRIPT ERROR, Sim30 seed 20261216 dan
777 bersih, tes siklus janji serta save/migrasi dan sentuh UI. Render
Mobile Vulkan melalui Xvfb/lvp pada 1280×720 serta 1080×540, tiga ukuran
UI; teks utuh, panel Interaksi maksimal sekitar 22% lebar, tidak ada aksi
ganda. Scout, review, dan roast fresh-context; temuan valid diperbaiki.
File produksi di bawah 1.000 baris. Commit dan push main; tidak build APK
atau membuat rilis GitHub di box ini.

## Batas yang dinamai

- Janji pangan pemain saja: warga belum membuat kontrak timbal balik.
  Tinjau saat kesetaraan NPC diperluas; dampaknya satu hubungan bekal
  aktif, tanpa daftar tugas atau ekonomi utang baru.
- Tidak ada tombol melacak atau teleport ke penerima. Nama, desa, dan
  jadwal warga menjadi petunjuk untuk kembali menemuinya.
- Named limit lama tetap berlaku: spawn bebas, kuasa dewa penuh, NSFW,
  politik faksi penuh, serta fitur terbuka lain di PLAN tidak dibuka.

Status: implementasi dan verifikasi berlangsung. Hasil aktual dicatat di
PROGRESS.md setelah gerbang selesai; uji HP tetap milik koordinator.
