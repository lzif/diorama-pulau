# Game Sandbox Pulau: Konsep

Catatan keputusan dari diskusi Luki, 16 Desember 2026. Dokumen ini mencatat yang sudah diputuskan dan yang masih terbuka. Yang terbuka jangan dianggap terkunci.

## Framing

- Proyek private buat Luki sendiri, karena suka dan ambisi. Bukan orientasi pasar atau duit, jangan dibingkai begitu kecuali Luki yang membuka topiknya.
- Sandbox bebas, tapi ada quest, story, dan achievement yang sistemik. Tanpa level manual.
- Dunia hidup jalan sendiri, pemain mengendalikan satu karakter di dalamnya. Lebar di kebebasan, sempit di simulasi, biar tidak jadi proyek gemuk kedua.

## Keputusan konsep

- **Peran tidak dikunci di awal.** Pemain bisa jadi warga biasa yang naik lewat reputasi, pendatang misterius, dewa yang turun jadi manusia, pertapa, tiran, orang suci, bencana, atau peran lain yang muncul dari perbuatannya, dalam save yang sama. Game tidak melarang atas nama peran; dunia menjawab lewat pujaan, takut, ketergantungan, terima kasih, pemberontakan, dan sayembara.
- **Bebas bukan berarti kuat.** Badan pemain kroco dan mortal. Bertindak seenaknya saat masih lemah bisa mati, termasuk oleh bahaya yang dia unleash sendiri.
- **Mati bukan reset.** Bangkit langsung tidak jauh dari tempat mati, dengan wajah baru yang tidak dikenali siapa pun. Reputasi dan relasi hilang; nama, gelar, rumah, dan pengikut tidak otomatis berpindah. Yang tetap: ingatan pemain, pengetahuan soal pulau, bekas fisik perbuatannya, dan kronik/achievement lama sebagai sejarah. Pemain bisa mengaku dan membuktikan identitas, diam memanfaatkan anonimitas, atau mulai sebagai orang baru.
- **Quest lahir dari ketegangan dunia**, bukan papan misi statis: kelaparan, perseteruan, festival, kekurangan, politik desa. Pemain bisa membantu, memanfaatkan, atau mengabaikan; dunia bisa menyelesaikan sendiri dengan hasil berbeda.
- **Story adalah kronik pulau.** Achievement terasa seperti catatan kronik dan gelar yang diperoleh, bisa bertentangan antar desa. Progres adalah reputasi, relasi, pengetahuan, rumah/alat, dan gelar.
- **Tone: cozy di permukaan, gelap kalau digali. Gelapnya dari manusia sendiri.** Bukan jumpscare, bukan kejahatan kuno. Warga bertindak dari lapar, takut, setia, iri, cinta, ambisi, dan melindungi keluarga. Kuasa pemain memperbesar sifat itu: mukjizat melahirkan ketergantungan dan kultus, bencana melahirkan kambing hitam.
- **Setting campur di semua desa:** makhluk kuno + magic + steampunk + medieval, di setiap desa sekaligus, beda proporsi dan siapa yang pegang kuasa saja.
  - Medieval: struktur sosial, desa petani, kepala desa, penjaga, lumbung, pasar, pernikahan antar keluarga.
  - Magic: kuasa lewat kepercayaan, penyembuh, peramal cuaca, pendeta pemberkat panen.
  - Steampunk: kuasa lewat industri, pompa dan senjata uap, penggilingan, kereta tambang; butuh batu bara, logam, buruh, dan melahirkan kelas pemilik/pekerja.
  - Makhluk kuno: hewan raksasa tua yang acuh, lewat seperti cuaca, bukan sumber kejahatan. Manusia yang memburu, memuja, membangun di sarangnya, atau memanfaatkannya.
- **Yang bikin pemain spesial: dia dikendalikan manusia asli.** Tidak ada chosen one. NPC tunduk aturan yang sama dan bisa belajar magic, membangun mesin, jadi pemimpin atau legenda, dan membunuh pemain. Keunggulan pemain adalah kreativitas, ingatan lintas hidup, kesabaran, dan rasa penasaran.
- **Tampilan: 3D diorama low-poly**, zoom mulus dari pandangan dewa seluruh pulau turun ke belakang karakter. Karakter chibi, siang pastel lembut, malam lampu hangat dan rune menyala, kabut pagi buat makhluk kuno. Kontrol HP: joystick jalan, cubit zoom, seret orbit, tap interaksi. Tanpa kamera first-person.

## Masih terbuka, belum diputuskan Luki

- Kata kerja sandbox dan prioritasnya: bangun/hancurkan, spawn, ubah terrain, god tools. Luki eksplisit memilih diskusi konsep dulu, jangan kunci ini sekarang.
- Skala pulau dan NPC: sedikit orang yang semuanya individu penuh, banyak orang sebagian angka populasi, atau satu desa sangat dalam.
- Loop keseharian pemain.
- Kedalaman ingatan dan relasi NPC.
- Bumbu NSFW: pernah ditanyakan, belum diputuskan, jangan diasumsikan masuk atau keluar.
- Engine final: Godot dipilih untuk prototipe APK dan direkomendasikan, tapi lock engine produksi belum dinyatakan.

## Status prototipe, 16 Desember 2026 malam

- Space Three.js `3d-diorama-pulau`: diorama visual/kamera. Luki: visual oke, kamera nabrak terrain/bangunan. Perbaikan tabrakan kamera selesai dan terverifikasi builder; verdict HP Luki untuk versi perbaikannya belum tercatat.
- Godot APK `id.luki.dioramapulau` di `godot-diorama/`, APK di `~/workspace/your_files/game-sandbox-pulau-godot/diorama-pulau.apk`.
  - v1.0 dites Luki di HP: ada shape tumpang tindih dan tidak nyambung, analog tidak bisa mundur dan tidak pindah ke tap pertama.
  - v1.1 (versionCode 2) dikirim 16 Des 22:56 WIB: analog floating mengikuti tap pertama, arah mundur diperbaiki, layout diaudit 0 overlap, atap/cerobong/tangki/jalan diperbaiki. Verifikasi mesin lulus; **verdict HP Luki untuk v1.1 belum masuk**, itu langkah berikutnya sebelum iterasi lanjutan.
- Belum ada quest, combat, bangun/hancurkan, spawn, atau ubah terrain di prototipe mana pun, sesuai tahap uji tampilan dan kamera.
- Tidak ada repo, push GitHub, atau publikasi yang diizinkan untuk proyek ini.

## Cara kerja lane ini

- Diskusi di side chat "Game sandbox pulau", bahasa Indonesia santai, istilah teknis boleh Inggris. Main chat cukup ringkasan.
- Build belum terbukti sebelum dites Luki di HP fisik; hasil mesin/probe/emulator dilabeli terpisah dari bukti device.
