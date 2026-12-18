# Improvisasi Diorama Pulau 0.8.0 | Dari Sumur ke Mangkuk

**Astra · Rencana satu sesi lokal · Dasar 0.7.0, `acc6144`**

Bimo sudah mengulurkan tangan. Danu malah menyodorkan mangkuk ke Ratri, orang rumahnya. Bimo menarik tangannya, sebentar saja. Di belakang mereka tinggal satu baki buah. Pemain boleh membagikan upah pertamanya, mengambil bekal orang, menyalakan pompa untuk jam berikutnya, atau lewat terus. Dari jauh desanya hangat. Dari dekat, kelihatan siapa yang Danu utamakan.

**Target rilis ini sederhana.** Pemain bisa membaca urusan pangan desa lewat tangan warga dan barang yang mereka pakai. Satu motif tiga bulir menyambung topi penjaga, lapak, dan bungkusan upah. Satu perubahan stok bisa mengubah siapa yang kebagian. Malamnya, jendela menunjukkan siapa yang pulang. Lima pekerjaan P0 di bawah membentuk satu paket. Dua pengaman rilis melindungi aksi dan performa. P1 disimpan untuk sesi lain.

Ini hasil baca skrip dan tes, belum ada perubahan game, rekaman HP, atau hasil menjalankan Godot. Angka hasil simulasi di bawah diturunkan dari kode dan kondisi uji. Semua durasi kerja dan batas performa baru adalah usulan. Jalur `tests/` relatif ke `godot-diorama/`, nama skrip relatif ke `godot-diorama/scripts/`. Nomor baris merujuk commit di atas.

## Sehari kalau pemain diam saja

| Waktu | Yang perlu kelihatan | Sumber kebenaran |
|---|---|---|
| 07.00, 20 detik pertama | Penyapa yang sama mengangkat telapak sebentar. Orang mulai jalan dari rumah. Begitu berhenti, petani menabur, penjaga menghitung, pedagang menawarkan dagangan. Asap pagi hanya dari rumah berpenghuni yang punya cerobong. | `main.gd:99-115`, `sim/sim_state.gd:188-243`, `sim/sim_engine.gd:237-258`. Jangan tahan mereka demi kamera. |
| 09.00 | Makhluk kuno tetap bisa menginjak ladang A. Kalau hasilnya melewati ambang, dua lapak A berubah bersama. B tetap punya nasib sendiri. | `sim/sim_engine.gd:167-191` dan `world_sync.gd:13-35`. Tidak perlu undian baru. |
| 12.00 sampai 13.00 | Sebagian orang datang membawa bekal, sebagian menunggu. Tepat 12.45 tangan penjaga memilih satu orang bila ada yang memenuhi syarat. Bisa juga tak ada pembagian. | `sim/sim_economy.gd:20-114`. Pakai catatan hari dan ID setempat. |
| Mulai 21.30 | Jendela menghangat satu per satu sewaktu warga benar-benar sampai di rumah. Rumah kosong tetap redup. | `sim/sim_engine.gd:237-245`, posisi dan `home_building_id`. |

Dunia baru mulai pukul 07.00 dengan stok A 68, B 40, 16 warga A, 8 warga B, pemain lapar 55 dan tanpa bekal. Dengan 0,5 detik per menit, jatah baru tiba sekitar **172,5 detik** setelah mulai jika tak ada menu atau aksi. Dari sana tinggal 7,5 detik ke pukul 13.00. Makanya sapaan, kerja, dan lapak harus sudah enak ditonton pagi-pagi. Jangan bikin warga sengaja kelaparan untuk memamerkan adegan langka. Lihat `main.gd:24-26,294-307` dan `sim/sim_state.gd:23-43,188-243`.

### Satu skenario uji dari sumur sampai ke tangan warga

Perluas `tests/test_sim.gd:1218-1258`. Di desa A, batu bara 5, bengkel sehat, stok 21,90. Danu satu-satunya penjaga yang tersedia. Ratri keluarganya, lapar 56. Bimo lapar 68. Keduanya tak punya bekal. Fixture ini hanya menjalankan dua tick, 11.59 ke 12.00 lalu 12.44 ke 12.45. Angka berikut berlaku tanpa konsumsi sela.

| Kondisi saat ganti jam | Bara dan stok sebelum jatah | Tangan Danu pukul 12.45 | Stok sesudahnya |
|---|---|---|---|
| Pompa hidup, saluran utuh | 4,55 dan 22,15, dua baki | Bimo menerima, lapar 68 → 26. Tak ada yang disalip. | 21,79, satu baki |
| Sumur roboh atau pompa mati | 4,65 dan 21,90, satu baki | Ratri menerima, lapar 56 → 14. Bimo menarik tangan. | 21,54, satu baki |

**Di kedua skenario, isi lapak akhirnya sama.** Lapak menunjukkan stok sekarang. Gestur, ucapan, dan kronik harus membaca keputusan saat itu dari `lunch_by_village`. Menghitung ulang pilih kasih dari jumlah baki sesudah makan akan memfitnah Danu di cabang pertama.

Di antara penjaga lumbung sedesa yang hidup, bebas dan berjarak maksimal 7 dari pusat, pilih ID terkecil. Calon penerima juga harus hidup, bebas, sedesa, paling jauh 7 dari pusat dan 5,2 dari penjaga. Pemain dan penjaga yang membagi tak ikut antre. Bekal pangan kosong, lapar minimal 55. Dahulukan lapar tertinggi lalu ID terkecil. Di bawah 22, keluarga penjaga bisa mendahului. `favor` hanya benar kalau ada yang **lebih lapar** tersalip. Satu mangkuk mengurangi 0,36 stok dan 42 lapar, tanpa menambah isi tas. Stok ≤1, penjaga absen, atau tak ada calon tetap menghabiskan kesempatan hari itu. Semua aturan ini sudah ada.

## Bug nyata di 0.7.0 yang bisa dikejar

Ini jalur kode yang bisa direproduksi. Baris terakhir soal tampilan perlu dibuktikan lagi dengan rekaman. Kolom kanan menunjuk pekerjaan beserta tes, biaya, dan risikonya.

| Pemicu dan gejala | Jejak di kode | Masuk |
|---|---|---|
| Bimo diam, bekal kosong, disalip. Begitu jadwal mengisi `makan siang`, ia ikut mengangkat mangkuk berisi makanan. | `sim/sim_engine.gd:259-261,293-298` memberi label jadwal. `npc.gd:241-262` memanggil `sip` seperti transaksi makan sungguhan. `hand_props.gd:52-69` bahkan mengisi mangkuk. | P0.1 |
| Pemain dekat sumur dan penyapa. Resolver menemukan sumur, tetapi Pompa tak ada di lembar mana pun selama konteks warga. | `main.gd:103-108,459-473`, `hud_data.gd:54-56,72-79,107-127`, `hud.gd:474-510`. Daftar `CATEGORIES` yang punya Pompa berbeda dari `category_actions()` yang dirender. | P0.2 |
| Bangun gudang saat stok 119, hasilnya 129. Tanpa perubahan lain, satu putaran pompa malah membuang 9 pangan. | `sim/sim_sandbox.gd:90-92` mengizinkan 150. `sim/sim_engine.gd:161-163` menjepit seluruh saldo ke 120 saat menambah 0,25. | P0.2 |
| Beri Bimo satu pangan. Angka di atas Bimo berbunyi `-1 pangan`. Ambil membalik tanda itu. | `sim/sim_engine.gd:406-461` mengisi `float_text` dari tas pemain. `main.gd:818-831` mencetaknya di `at` milik sasaran. | P0.4 |
| Robohkan rumah yang dihuni dua orang. Penghuni kedua masih punya alamat itu dan kembali tidur di puing. | `sim/sim_state.gd:230-240` memasangkan dua orang per rumah. `sim/sim_sandbox.gd:154-159` hanya mencabut alamat pemilik. `sim/sim_engine.gd:240-245` menerima rumah berkondisi nol. | P0.5 |
| Mulai Bantu pada satu-satunya penjaga 12.44 lalu batal sebelum tick. Penjaga dianggap sibuk sampai delapan tick. Jatah hari itu hangus. | `main.gd:710-716,737-744,774-787`, `sim/sim_economy.gd:46-68`. `sim/person.gd:58,106` juga menyimpan status sibuk. | G1 |
| Mati saat menggali. Pada frame berikutnya badan baru sudah hidup. Pekerjaan lama bisa disahkan di posisi baru kalau masih sah di sana. | `main.gd:250-257,722-732,760-793` mengunci sasaran dan arah, tanpa ID pelaku. `sim/sim_engine.gd:83-85` dan `sim/sim_death.gd:59-113` mengganti pelaku. | G1 |
| Mayat kosong sudah dibersihkan dari simulasi setelah dua hari, tetapi node lama masih memegang orang tersebut dan bisa tetap tergambar sampai muat ulang. | `sim/sim_economy.gd:236-245` membuang record. `main.gd:203-211,250-255` dan `world_sync.gd:63-80` menambah node. `npc.gd:131-160` tetap memprosesnya. | G2 |

## Apa yang masih jelek dari aset 0.7.0 menurut kode

Ukiran kayunya sudah niat. Yang paling mengganggu justru barang yang tetap terlihat berlimpah saat orang di sebelahnya lapar, dan gerak yang seragam meski pekerjaan beda. Ini diagnosis dari bentuk, ukuran, serta kondisi render. Perlu cek di HP untuk memastikan bagian yang tertutup atap, tangan, atau HUD.

`camera_rig.gd:45-51,115-146` memberi FOV 50°, jarak karakter 9,5 dan dewa sekitar 130 di 16:9. Di tengah gambar 720p, lebar satu unit kira-kira `720 / (2 × jarak × tan 25°)`, sekitar 81 piksel dekat dan 6 jauh. Sudut, kedalaman, serta kamera yang tertarik mendekat bisa mengubah hasil. Di 360p tinggal separuh. **Dahulukan siluet.** Jarum selebar 0,025 unit kira-kira 2 piksel dekat. Lipatan kain selebar 0,65 unit sekitar 53 piksel dekat dan 4 jauh.

| Urutan detail paling terasa di HP | Yang masih lemah | Detail termurah yang layak masuk HP |
|---|---|---|
| 1. Tangan dan kepala, P0.1 | Penjaga dan pedagang berbagi profil topi. Kunci kecil di pinggang belakang sulit terlihat. Semua orang bekerja dengan ayunan yang sama. `wardrobe.gd:72-88,131-140`, `npc.gd:241-262`. | Tiga bulir krem menyembul miring di sisi topi penjaga, satu noda merah tua di pangkal. Tangan terbuka, berhenti, lalu turun jelas melawan badan gelap. Terbaca saat karakter membelakangi kamera. |
| 2. Lapak, P0.3 | Tujuh lajur tenda menaungi tiga baki. Tiap baki penuh punya enam buah dengan pola 2 × 3. Lima panji dan karung menggembung tetap ada saat stok nol. `architecture.gd:246-314`, `world_decor.gd:134-159`. | Ganti keramaian kecil dengan satu lipatan kain per baki isi, menonjol di garis atap. Pangkas buah kembar, tonjolkan satu di atas tumpukan. Bekas cat di tepi baki kosong tetap tinggal. |
| 3. Rumah, P0.5 | Sudah ada variasi nok dan taman, tapi satu nilai menyalakan semua kaca. Semua cerobong rumah mendapat perintah mengepul. `architecture.gd:36-46,96-113`, `daylight.gd:109-121`, `world_sync.gd:46-58`. | Pakai beda terang satu bidang kaca dan jeda asap di cerobong lama. Dari kamera dewa, kelompok rumah gelap di B lebih berharga daripada menambah paku di pintu. |
| 4. Sumur, P0.3 | Ada pipa, manometer, ember dan asap. Jarum terpahat permanen, shader riak ember tak tahu pompa hidup. `architecture.gd:136-195`, `well_water.gdshader:3-13`. | Garis aus pucat di bawah mulut pipa dan satu riak lebar saat mesin aktif. Biarkan kuningan dan warna pernis terbaca. Uap tetap penanda utama dari samping. |
| 5. Barang pindah, P0.4 | Mangkuk terbang berwarna bata berisi lauk, mangkuk di tangan biru berlis krem. Kayu dan pangan sama-sama terbang sebagai bola emas. `fx_layer.gd:230-251`, `hand_props.gd:52-69`. | Samakan bibir krem dan warna luar mangkuk di dua ukuran. Bedakan siluet bungkusan segitiga dari dua bilah kayu berikat. Ulang cap karung `props.gd:50-59`. |

Jaga arah D di **kedua desa**. Kuil tetap punya rune teal, bengkel tetap oranye berbara. Pangan memakai warna linen, gandum dan merah bata yang dicat di kayu, tanpa cahaya sihir tambahan. `world_builder.gd:309-355` sudah mencampur kedua bangunan itu di A dan B. `world_nature.gd:28-81` menaruh 100 tanaman per ladang lewat dua MultiMesh. Gandum di tanah dan cadangan lumbung bisa berbeda. Jangan hilangkan tanaman saat orang makan atau mengubah empat undian per tanaman. Detail kecil yang ditunda mencakup jarum bergerak, lampu per jendela, serta partikel per bulir.

## Paket inti P0, urut dampak

### 1. Tangan warga bercerita | 75 sampai 95 menit

**Masalah pemain.** Dari kejauhan tukang dan penjaga tampak mengerjakan hal yang sama. Dari dekat, orang yang ditolak malah terlihat kenyang. Adegan terpenting selesai sebelum sempat dipahami.

**Kerja konkret.**

- Di `main.gd::_ready` tandai `greeter_person_id` sesudah `_spawn_npcs` pada dunia baru. Di `_process` panggil `play_gesture("sapa", 0.9)` sekali ketika zoom karakter mendekati sasaran dan penyapa masih dekat. Hapus tanda bila pemain menjauh atau mengganti kamera. Kamera mulai jauh di `camera_rig.gd:18-25`. Pertahankan alur `_update_onboarding`, upah, dan kebebasan jalan. Di `npc.gd::_activity_pose` pecah hanya tiga pose kerja diam. Petani menabur rendah menyamping, penjaga mengetuk hitungan di telapak, pedagang membuka dua lengan lalu jeda. Sisanya pakai ayunan lama. Fase dari ID yang sudah ada. `wardrobe.gd::hat` pahat tanda tiga bulir pada sendi kepala yang sama.
- Di `npc.gd::_activity_pose`, `makan` dan `makan di kuil` tetap suap. Saat `sarapan` atau `makan siang`, bekal positif boleh terlihat. Kalau tas kosong, tangan istirahat. Saat makan siang dengan tas kosong dan lapar ≥55, lirik telapak dan tunggu tanpa mangkuk. Keranjang profesi dari `_dress` tetap aksesori kerja. Jangan mengurangi makanan dari view. `sim/sim_engine.gd:192-215` sudah mengurus konsumsi otomatis saat lapar >72, termasuk dapur kuil.
- Perluas sambungan `main.gd::_play_jatah_fx` ke `npc.gd::play_gesture/_apply_gesture`. Pertahankan cek menit 765, hari dan jarak penerima ≤16. Tambah validasi `e.person_id == rec.recipient_id`, desa sesuai `e.variant` dan tokoh masih hidup. Danu mengulur 1,1 detik, mangkuk tiba dan ketukan lama berbunyi sekali pada detik 0,9, penerima menahan tangan 1,2 detik lalu menyuap sebentar walau jadwal sudah berganti. Bila `favor` dan `skipped_id` valid, orang itu sempat menggapai lalu menarik tangan kosong. Batalkan reaksi bila sudah makan, diberi bekal, mati atau pergi. Jangan putar ulang setelah tidur, muat ulang, atau lompatan waktu.
- `npc.gd::_animate/_process` tetap menggerakkan kaki saat berjalan. Gestur sesaat menguasai lengan, menyembunyikan keranjang dan mangkuk sampai waktunya. Mayat tak bereaksi. Panggil `Factory.update_skin` sekali di ujung. Di `sim/sim_dialogue.gd::lunch_text` buat kalimat penjaga berlaku sebagai ingatan, misalnya “Tadi kudahulukan orang rumah. Waktu itu Bimo masih antre.” Bicara tetap pendek, tak menuduh pemain, tak menambah rumor.

**Save dan biaya HP.** Timer hanya di node, tanpa properti baru di `Person`, rute, undian, atau transaksi kedua. Delapan sendi dan satu permukaan figur tetap cukup. Buat mangkuk saat pertama diperlukan. Hindari satu timer Godot per warga. Pertahankan ketukan sintesis dan mute `ambient_audio.gd:43-76`.

**Bukti.** Perluas `tests/test_figurines.gd::_portraits/_pose` untuk delapan profesi unik dengan seed sama, tiap figur <5.000 segitiga, interpolasi setengah langkah pada 0,25 detik, tangan kosong dan prioritas gestur. `tests/test_paket_b.gd::_test_activity_pose` tetap lulus untuk pekerjaan lain. Di `tests/test_jatah.gd` pakai `stage(10.0)`, lalu buat variannya untuk B dengan Rian, Sinta, Hadi. Uji seri lapar, keluarga paling lapar, penjaga sibuk, tak ada makanan dan ID hilang. Hanya yang benar-benar disalip menarik tangan, hanya sekali. Rekam 20 detik dunia baru tanpa tap dan tanpa kamera yang dipaksa mengikuti NPC.

### 2. Pompa yang bisa ditemukan dan dipercaya | 75 sampai 95 menit

**Masalah pemain.** Saat berdiri di samping sumur, penyapa menyembunyikan aksi yang bisa mengubah jatah. Begitu ditemukan, pesannya mengatakan ladang sudah terairi padahal bara baru diperiksa saat jam berganti. Bahkan ladang yang sudah rata masih mendapat tambahan.

**Kerja konkret.**

- Jarak awal pemain ke tepi sumur A sekitar 1,68, jauh di dalam batas 6,5. `sim/sim_preview.gd::all` sudah membawa ID sumur. Di `hud.gd::_sheet_actions` tambah Pompa di sel ke-12 hanya untuk Dunia + warga saat preview punya `building_id > 0` dan belum ada duplikat. Tetap tampil redup saat cooldown. `_verb_row` meneruskan `(-1, well_id, village)` milik baris itu. Marker orang tetap terkunci selama sah. Di `main.gd::_update_marker_and_ghost` sembunyikan pratinjau galian khusus Dunia + warga. `main.gd:557-560` sekarang menggambar lingkar tanah meski kedua aksi tanah absen. Kategori dasar Dunia untuk warga tetap 11, Bangun 10, Lainnya tak kehilangan slot.
- Pertahankan awalan Nyalakan/Matikan dari `sim/sim_resolve.gd::_resolve_pump` untuk `action_grid.gd::short_label`. Pertahankan `desc` panjang termasuk `+0,25 pangan/jam` saat Matikan sesuai `tests/test_sim.gd:1154-1158`. Salurkan `desc_short` melalui `SimPreview.all`, `_sheet_signature_now` dan `_verb_row`. Contoh dua baris untuk menyalakan, “A · pakai 0,1 bara” dan “≤0,25 pangan/jam”. Biaya aksi tetap 5 menit. Saat mematikan tunjukkan penghentian air dan penghematan. `_toggle_pump` menyebut pemeriksaan setiap pergantian jam, sesudah bengkel. Saat gagal pakai alasan lengkap ketika diketuk. `action_grid.gd:351-367` memotong deskripsi setelah dua baris.
- **Keputusan desain baru** untuk sandbox, pompa perlu sumur dan ladang lokal yang masih utuh. Tambah `sim/world_data.gd::irrigation_ready(v)` memakai `find_kind` dan `condition > 0` untuk keduanya. Pakai di `sim/sim_engine.gd::_init/_hourly_rules`, `sim/sim_resolve.gd::_resolve_pump` dan `sim/sim_sandbox.gd::_toggle_pump`. Tolak sebelum cooldown dan biaya. `_destroy_structure` mematikan pompa setempat saat salah satu runtuh, sebelum menit aksi dimajukan. Deskripsi `_resolve_destroy` harus memperingatkan dari depan, misalnya “Pompa ikut mati. Irigasi A putus permanen.” Saat pompa padam tetap sebut akibat permanen. Kedua bangunan belum dapat dibangun ulang. Panen dasar, jalur kuil dan kerja petani tetap.
- `sim/sim_engine.gd::_hourly_rules` mendahulukan bengkel sehat yang memakai sampai 0,35. Pompa hanya membakar 0,1 bila sisanya `> 0.100001`. Tambah `clampf(120.0 - stok, 0.0, 0.25)` ke saldo lama. Mesin aktif tetap membakar bara di batas produksi. Jangan menjanjikan tambahan saat penuh. Batasi perbaikan saldo ke pompa. Batas 120 untuk panen harian dan kerja petani di `_new_day/_update_needs` masih bisa memangkas surplus. Isolasi tes pompa dari kedua jalur itu.

**Save dan biaya HP.** v9 tetap. Saat load, padamkan kombinasi lama pompa hidup dan ladang roboh, seperti penanganan sumur lama. Tanpa penagihan balik. Jaga A/B terpisah. Hitung saat validasi, perubahan bangunan dan pergantian jam. Untuk asap, shader dan `ambient_audio.gd::update_from_sim` teruskan status lokal yang sama, jangan menambah pencarian bangunan setiap frame. Simpan referensi sumur/ladang per desa setelah load bila perlu, bangun ulang saat state berganti.

**Bukti.** `tests/test_grid_work.gd::_test_grid_layout/_test_main_integration` harus membuka Dunia sungguhan, menunggu layout, mengecek 11/12 sel, deskripsi muat dua baris, area sentuh minimal 64 px, tanpa scroll, lalu menekan Pompa. Cek lingkar tanah hilang di warga dan tetap ada di lahan sesuai `tests/test_grid_work.gd:429-434`. Cek ID, +5 tick, tak memulai `WorkAction`, cooldown 30 tersisa 25, tombol redup tak mengirim aksi. Sumur hilang setelah preview harus gagal nol biaya tanpa pindah sasaran. Pertahankan uji bara 0,45 dan 0,46 serta stok dekat batas di `tests/test_sim.gd:1146-1258`. Tambah kasus 129 → 129, ladang A roboh, B utuh, load lama. Bedakan eksekusi langsung 11.59 dari animasi penghancuran 2,6 detik yang bisa melewati 12.00 sebelum pukulan terakhir. Tak ada pembatalan hasil jam yang sudah lewat.

### 3. Baki dan riak yang berubah bersama desa | 55 sampai 75 menit

**Masalah pemain.** Saat berlari melewati pasar, buah kecil tertutup tenda. Pemain tak tahu kalau stok baru saja menipis. Pompa hidup dan padam sulit dibedakan dari atas.

**Kerja konkret.**

- `architecture.gd::_build_market_stall` mempertahankan lengkung tenda, tali dan tiga baki kayu. Hapus lima panji kecil yang selalu terpasang. Ganti karung yang selalu penuh dengan bekas gesekan lebar di meja dan kain terlipat rata. Di `world_decor.gd::stall_fruit_mesh` bentuk buah dalam dua tinggi, beri celah dan satu panji kain pendek tebal terlipat di atas nok per baki terisi. Lebar sekitar 0,65, pusat lokal x di 0, −0,85, +0,85 mengikuti urutan baki. Dua sisi terbaca dari belakang, ujung bergerigi dan cap bulir krem di bidang merah tua. Naikkan batas atas `_register_fadeable` sampai puncak panji dengan menyesuaikan pusat dan setengah tinggi bersamaan. Batas bawah tetap. Batas atas lama 2,9 sudah di bawah nok 2,994. Ukiran ini masuk mesh isi yang sudah dicache.
- `world_sync.gd::stock_trays/sync_stalls` membaca nilai mentah. Pakai konstanta `SimEconomy.THIN_STOCK` untuk 22. Kosong bila ≤1, satu bila >1 dan <22, dua mulai 22 sampai 70, tiga di atas 70. `tension_food` bisa telat, jadi jangan pakai untuk visual. Pertahankan `StallFruit`, `no_batch`, `null` saat kosong dan root lama agar lapak roboh tak muncul lagi.
- `architecture.gd::_build_well` cat bibir batu tepat di bawah pipa. Simpan referensi `shimmer` yang sudah unik per sumur pada root. Di `world_sync.gd::sync_machines` ubah uniform `pump_on` hanya saat status berubah. `well_water.gdshader::fragment` menambahkan satu lengkung pucat dari arah pipa saat aktif. Pusatkan di dalam air, misalnya XZ lokal (0,55, 0,32), sebab ujung pipa lewat radius 0,88. Riak ember tetap pelan saat padam. Riak mesin menandakan status sakelar saja.

**Save dan biaya HP.** Visual turunan, tanpa state baru atau perubahan urutan RNG. Tiga mesh cache global untuk isi lapak. Tanpa material tambahan, panji transparan, node buah, atau emitter baru. Waspadai kedipan permukaan bertumpuk. Uji air paling akhir jika shader mahal.

**Bukti.** Di `tests/test_architecture.gd::_check_stock/_check_batches/_check_machines` dan `tests/test_paket_b.gd::_test_stall_and_gesture` uji 1, 1,01, 21,99, 22, 70, 70,01. Cocokkan jumlah panji dari geometri di atas nok, ID resource sama saat kembali ke kelas lama, 100 pergantian tanpa node baru, dua lapak per desa, satu roboh tetap hilang. Balik pompa A sambil B padam, cek kedua material dan asap. Potret dekat dari dua arah, kamera terdesak dinding, kamera dewa dan gambar abu-abu. Pemain harus bisa membedakan lapak kosong, tipis dan ramai dari bentuknya.

### 4. Beri dan Ambil terasa di kedua tangan | 55 sampai 75 menit

**Masalah pemain.** Setelah menyerahkan upah pertama, pemain melihat angka negatif di kepala penerima. Saat mencuri, bola emas yang sama terbang balik. Sulit tahu siapa kehilangan apa, apalagi kalau tiga menit aksi sekaligus mengubah giliran jatah.

**Kerja konkret.**

- Pertahankan `sim/sim_actions.gd::_give_take` sebagai satu-satunya transaksi. Tambah `near_hunger` di `sim/sim_engine.gd::_snapshot`. Hitung delta sasaran dari dua snapshot yang sudah diambil sebelum `_advance` di `do_action`. Di `_finish` tambahkan `target_float_text` untuk empat aksi beri/ambil yang sukses. Pertahankan `food_delta`, `wood_delta`, `float_text` dan biaya versi pemain untuk pemanggil lama.
- `main.gd::_commit_action` menampilkan satu label di atas sasaran hanya untuk empat aksi tadi. `result.at` menyimpan posisi awal. Saat warga bergerak, pakai posisi node dari `_npc_nodes[result.person_id]` untuk label dan ujung lintasan di `fx_layer.gd::_process` selama ID masih valid. Bila hilang, akhiri efek. Contohnya “Bimo +1 pangan · lapar −18” jika lapar 68 turun ke 50, cukup “lapar −6” untuk bagian lapar kalau awalnya 6. Ambil menampilkan “Ratri −1 pangan” tanpa kenaikan lapar palsu. Perubahan tas pemain ikut pesan yang ada. Jika penerima masih di situ, beri gerak singkat meraih saat diberi atau mendekap tas saat diambil lewat `npc.gd::_apply_gesture`. Prioritaskan jatah bila bertabrakan. Jangan mengganti ID dengan tetangga.
- Pisahkan **ambang pilih kasih 22** dari **ambang upah di atas 25**. Di `sim/sim_actions.gd::help_plan/_help_work`, stok 21,90 ditambah hasil Bantu biasa 2,50 menjadi 24,40 tanpa alat atau bonus krisis. Lapak sudah dua baki, tapi `sim/sim_actions.gd:125-136,193-205` masih bilang lumbung tipis. Ganti teks preview dan hasil cabang itu menjadi “Tanpa upah · pangan untuk desa” dan sebut hasil nyata dari `plan.production` pada pesan akhir. Jangan munculkan bungkusan upah. Ini cara pemain bisa mengubah giliran meski ia pulang dengan tangan kosong.
- `fx_layer.gd::spawn_transfer` menerima jenis barang opsional setelah argumen `bowl`. Buat dua mesh `Timber` sekali, pakai ulang untuk pangan dan kayu, termasuk upah Bantu yang benar-benar diterima (`food_delta > 0` atau `wood_delta > 0`, perluasan `main.gd:828-829`). Ambil terbang dari warga ke pemain. Beri sebaliknya. Pertahankan lintasan 0,9 detik, `hold_transfer_mid`, bola default dan mangkuk dua bagian. Selaraskan cat mangkuk dengan `hand_props.gd::bowl`. Gagal hanya mendapat tanda penolakan lama.

**Save dan biaya HP.** Hanya hasil sementara dan dua resource bersama. Satu label menggantikan satu label, batas 14 efek di `fx_layer.gd:298-303` tetap. Jangan menulis memori kedua, menambah saksi atau memberi reputasi dari jatah. `sim/sim_followers.gd:30-55` membedakan ingatan baik langsung dan bekas pencurian. Wajah baru tak mewarisi pujian lama.

**Bukti.** Perluas `tests/test_jatah.gd::_test_tick_sleep_give_take`. Beri Ratri satu bekal saat stok tipis, Bimo kebagian. Dari keadaan lain ambil satu-satunya bekal Ratri, ia kembali didahulukan. Ada kekeliruan di tes `tests/test_jatah.gd:366-391`. Komentar bilang 12.43, nilai 762 berarti 12.42. Pertahankan 762 → 765 dan tambah 763 → 766. Uji lewat scene di `tests/test_paket_b.gd` bahwa kedua catatan sah, hanya cabang pertama memutar mangkuk dan ketukan. Cek tanda, lapar 6, kayu tak mengubah lapar, arah, sasaran bergerak, cooldown 60 tersisa 57, gagal tanpa transfer, upah yang batal. Perluas `tests/test_paket_a.gd:754-765` dengan stok 21,90, 22,50 dan 22,51. Cocokkan teks, hasil, dua baki dan upah masing-masing 0, 0 dan 1 sebelum kebutuhan lain berjalan. Ulang `tests/test_followers.gd`, `tests/test_dialogue.gd` dan `tests/test_succession.gd` untuk konsekuensi sosial.

### 5. Jendela menunggu orang pulang | 50 sampai 70 menit

**Masalah pemain.** Pemain keliling desa B malam-malam dan semua rumah kelihatan sama hidup. Padahal delapan warga B cuma menempati empat dari delapan rumah. Menghancurkan rumah masih bisa menyisakan orang yang pulang ke sana.

**Kerja konkret.**

- `architecture.gd::_build_house` titipkan referensi `win` pada root. `world_builder.gd::_assign_structure_ids` kaitkan root, material dan cerobong dengan ID setelah batching. Asap rumah tak punya tag desa, pakai parent yang benar. Biarkan `window_mats` berisi material seperti sekarang. Batasi ke rumah warga statis. Kaca `rumah-pemain` terpisah di `dynamic_view.gd:138-142`.
- Tambah `world_sync.gd::sync_homes`. Sekali tiap tick yang berubah, load atau mutasi, kelompokkan warga hidup menurut `home_building_id`. Pukul 05.30 sampai 08.00, nyalakan asap singkat bergiliran menurut ID rumah berpenghuni. Pastikan giliran pagi mencakup 07.00. Mulai emitter rumah dalam keadaan mati di `_add_smoke`. Lewati rumah di `sync_machines` agar hanya `sync_homes` yang mengubahnya. Asap hanya jejak perapian, tak mengambil pangan. Jendela menjadi hangat saat jam tidur dan sedikitnya satu penghuni sudah dekat, misalnya jarak ≤ radius + 3,3 agar mencakup `_person_offset` dan toleransi tiba. Kosong tetap redup, roboh selalu mati. `daylight.gd::apply` kalikan `t.window` dengan faktor per material. Biarkan rune, api bengkel dan lampu jalan memakai ritme lama.
- `sim/sim_sandbox.gd::_destroy_structure` cabut semua alamat yang cocok dengan ID rumah, termasuk rumah tanpa pemilik aktif. Jangan tambah hukuman atau memori baru. Kosongkan hanya rute tidur ke puing. Pertahankan rute kerja dua titik di `tests/test_resume.gd:122-129,150-158`. `sim/sim_engine.gd::_schedule_target` gunakan tujuan cadangan lama di pusat bila rumah hilang atau roboh. Periksa juga alamat v9 lama di `sim/sim_state.gd::restore` setelah pencocokan bangunan.

**Save dan biaya HP.** Gunakan `home_building_id = -1` yang sudah ada. Jangan pindahkan orang ke rumah kosong otomatis. Satu lintasan warga dan rumah, tanpa pencarian tiap pasangan per frame, OmniLight atau emitter tambahan. `static_batcher.gd:31-56` sudah mengecualikan material emissive.

**Bukti.** Perluas `tests/test_paket_b.gd::_test_homes` memakai dunia asli dari builder. A punya delapan rumah terisi, B empat. Pindahkan penghuni terakhir dari jauh ke depan rumah pada 21.30, periksa material rumah itu setelah dua `apply`, tetangga tetap redup. Bunuh satu penghuni, lalu robohkan rumah lain yang berdua, simpan dan muat ulang. `tests/test_sim.gd` memeriksa kedua alamat, tujuan malam cadangan dan satu penalti lama. `tests/test_architecture.gd` memastikan cerobong yang tak ada tidak dibuat.

## Dua pengaman rilis P0

### G1. Kerja yang batal tak meninggalkan utang | 40 sampai 55 menit

**Masalah dan perubahan.** Bantu bisa menghilangkan giliran Danu. Kerja yang sedang berjalan juga bisa terbawa ke wajah baru. Di `main.gd::_on_game_action` masukkan `actor_id` ke `WorkAction.cfg`. Ganti penulisan `busy_until_tick` untuk Bantu dengan satu ID sementara di `SimEngine` yang hanya dibaca `sim/sim_engine.gd::_move_person`. Selama animasi, cukup tahan langkah sasaran. Pada `main.gd::_process` batalkan sebelum `WorldSync.sync_identity` kalau ID berubah. Cek lagi di `_update_work` sebelum pengesahan. Lepas tahanan di `_cancel_work` **dan** begitu `advance` mengembalikan `finished`, sebelum pemeriksaan upah dan `_commit_action`. `work_action.gd:208-212` sudah membuat `active = false` saat itu. Jangan mengandalkan `_cancel_work` sendiri. Pulihkan proxy, marker, alat dan kontrol lewat jalur pembatalan yang ada.

**Save dan biaya HP.** Dua ID runtime, cek konstan. Jangan menghapus `busy_until_tick` penyembuh dari `sim/sim_apprentice.gd:135,169`, termasuk yang terbaca dari v9. Biarkan waktu alami berjalan. Pembatalan tak memotong biaya aksi atau memajukan onboarding.

**Bukti.** Di `tests/test_grid_work.gd::_test_main_integration` pakai `_place_player` dekat Danu, mulai Bantu 12.44 dan batal sebelum tick. Bandingkan jatah 12.45 dengan kontrol tanpa aksi. Ulang saat upah berubah, saat sukses dan saat menyimpan di tengah animasi. Untuk ganti badan, mulai Tanah Naik yang sah dengan lapar 99, lelah 10, kesehatan 0,01, tas serta lumbung kosong. Jalankan tick lalu frame. Harus muncul ID baru dengan reputasi awal, tanpa perubahan tanah, upah, atau sisa alat. Ulang ketika menebang untuk memastikan pohon lama pulih.

### G2. Kuburan ikut bersih di layar | 20 sampai 35 menit

**Masalah dan perubahan.** Makin sering mati, makin banyak figur lama yang tetap diproses. Tambah `world_sync.gd::prune_npcs`, dipanggil `main.gd::_process` setelah sinkron identitas dan tick bila hari atau identitas berubah, termasuk setelah aksi panjang dan debug. Buat himpunan ID dari `sim.persons` sekali. Hapus entri `_npc_nodes` yang sudah hilang dari sim dan `queue_free` node valid. Putus referensi efek dan lock lama. Pertahankan mayat yang masih ada di sim beserta hak jarahnya.

**Save dan biaya HP.** Hanya view. Satu lintasan saat perubahan, tanpa `person_by_id` berulang tiap frame. Jangan hapus riwayat atau memori tokoh mati.

**Bukti.** Perluas `tests/test_paket_b.gd::_test_identity` dengan lima siklus mati dan dua kali ganti hari per siklus. Setelah satu frame pembersihan, kunci node harus sama dengan ID orang di sim selain pemain. Pakai kontrol mayat masih membawa kayu jauh dari penjarah. Bandingkan jumlah figur, node, serta draw sebelum dan sesudah buka ulang.

## P1, dua pekerjaan terpisah sesudah paket inti

**P1.1 | Pohon yang ditebang harus tetap pohon yang sama | 75 sampai 110 menit.** Risiko kehilangan progres. `main.gd:83-89` memuat tinggi hasil galian sebelum builder memilih posisi. `landscape.gd:243-267,287-303` dan `world_nature.gd:232-270` memakai tinggi itu untuk menerima calon. Satu calon yang gugur bisa menggeser urutan RNG dan ID. `sim/world_data.gd:88-100` memberi ID berurutan, `sim/sim_state.gd:165-173` menyalin kondisi menurut ID dan jenis saja. Akibatnya pohon tetangga bisa mewarisi status ditebang.

- Reproduksi dahulu lewat `tests/test_resume.gd::_test_app_path_resume`. Tandai `pohon0` ditebang, panggil `mutate_area` delapan kali di XZ (−11,97384, −26,11471) dengan radius 4 dan delta −0,55. Dari rumus grid `sim/world_data.gd:24-35,60-71` perkiraan tingginya turun dari 4,52 ke 0,39, melewati ambang 0,9. Muat ulang dua kali. Cek urutan 204 footprint, posisi dan status pohon berikutnya serta batu lewat `tests/test_landscape.gd::_placement`. Ini prediksi statis yang perlu dibuktikan di mesin.
- Bila terbukti, di `world_builder.gd::build` pakai satu grid `WorldData` awal untuk seleksi di `landscape.gd::_build_forest` dan `world_nature.gd::build_rocks_and_flowers`. Tinggi gambar tetap dari grid mutasi. Biaya tambahan sementara sekitar 23 KiB data tinggi saat membangun dunia. Risiko v9 tinggi untuk save yang sudah bergeser. Di `SimState.restore` cocokkan pula koordinat tersimpan dalam toleransi 0,001 untuk pohon dan batu. Kalau ambigu, pertahankan cadangan dan lindungi file asli lewat `save_blocked`. `main.gd::_init_sim` perlu menggabungkan status itu dengan `_load_blocked` agar tak tertimpa di baris 194. Uji penolakan autosave serta pemulihan dari cadangan. Jangan tebak tetangga.

**P1.2 | Bibit jadi satu mangkuk | 60 sampai 90 menit.** `godot-diorama/README.md:262-266` menyebut pohon tumbuh dan menyumbang pangan. `sim/sim_sandbox.gd:55-82` menyetel kondisi awal 25. Tak ada langkah pertumbuhan harian. `dynamic_view.gd:45-49` menampilkan pohon berbuah kecil sejak awal dan `world_sync.gd:106-109` hanya memperbarui tinggi node.

- Usulan aturan kecil di `sim/sim_engine.gd::_new_day` sebelum dagang, naikkan `condition` pohon tanam hidup 25 → 50 → 75 → 100. Sekali saat pertama matang tambahkan sampai 0,36 ke lumbung desa pohon, terbatas ruang ke 120. Nol tetap mati. Pemilik lama boleh sudah meninggal.
- `dynamic_view.gd::build_node` dan `world_sync.gd::structures` pakai satu mesh muda tanpa buah dan mesh matang `flora.gd::tree(false)`. Segarkan skala saat hari berganti lewat `main.gd::_sync_dynamic_structures`. `flora.gd::attach_falling_tree` perlu menyalin mesh aktual dan basis untuk kedua fase. Biaya satu lintasan harian, cache dua bentuk, tanpa RNG baru. v9 sudah menyimpan kondisi. Risiko utamanya panen ganda setelah load dan perubahan ambang festival.
- Perluas pemeriksaan record tanam di `tests/test_sim.gd:413-429` sampai tiga malam dan pastikan malam keempat tidak membayar lagi. `tests/test_resume.gd` bandingkan jalan terus, tidur, save tepat pukul 23.59 dan catch-up. `tests/test_models.gd` serta `tests/test_grid_work.gd` periksa collider, batal tebang lintas malam dan pohon yang sudah roboh. Ulang `tests/test_festival.gd::_test_sim30`.

## Pembagian kerja satu sesi lokal

**Asumsi kapasitas** sekitar 4 jam 30 menit untuk satu koordinator dan tiga subagen aktif. Estimasi per pekerjaan di atas sudah termasuk tes terarah. Pekerjaan yang menyentuh file bersama dibagi menurut tabel ini. Tiap file punya satu penulis. Kirim nama fungsi, input, output dan kasus gagal ke pemiliknya dulu.

| Pemilik | Gelombang pertama, menit 20 sampai 115 | Gelombang kedua, menit 115 sampai 195 |
|---|---|---|
| Koordinator | `main.gd`, `work_action.gd` dan `tests/test_grid_work.gd`. G1, pemanggil sapaan, pergantian ID dan integrasi sel Pompa. | Sambung P0.1, P0.4, P0.5 dan G2. Pegang `tests/test_paket_b.gd` dan `tests/profile_perf.gd`. Taruh pengujian adegan panjang di `tests/test_desa.gd` baru. |
| Warga | `npc.gd`, `wardrobe.gd`, `sim/sim_dialogue.gd`, `tests/test_figurines.gd` dan `tests/test_jatah.gd`. P0.1 berikut varian desa B. | `hand_props.gd`, `fx_layer.gd` dan `tests/test_models.gd`. P0.4, arah barang dan benturan gestur. |
| Simulasi dan tombol | Semua skrip `sim/` lain yang disebut, `hud.gd`, `tests/test_sim.gd` dan `tests/test_paket_a.gd`. P0.2, ID sementara untuk G1 dan kontrak delta P0.4 lebih dulu. | Bagian simulasi P0.4 dan P0.5, `tests/test_resume.gd`. Audit biaya, perubahan alamat, dan save lama. |
| Seni dan dunia | `architecture.gd`, `world_decor.gd`, `world_builder.gd`, `world_sync.gd`, `well_water.gdshader`, `ambient_audio.gd`, `tests/test_architecture.gd`. P0.3 dan siapkan kait jendela. | P0.5 bersama `daylight.gd`, lalu G2. Cek material, asap, batas fade dan jumlah node. |

Kalau tersedia enam subagen, pisahkan tiga pekerjaan sejak awal. Serahkan seluruh HUD dan tes grid ke satu orang, properti tangan serta efek ke satu orang, pengujian adegan dan profil ke satu orang. Pindahkan kepemilikan file itu sepenuhnya. Penulis `npc.gd` tetap satu. `main.gd` sudah 966 baris dan `hud.gd` 990. Taruh logika pemilihan gestur kelompok dalam fungsi `play_lunch` di file baru `village_view.gd` milik koordinator. Sisakan pemanggilan singkat di `_play_jatah_fx`. Hindari memecah modul lain dalam sesi ini.

- **Menit 0 sampai 20.** Koordinator ambil profil, tangkapan awal dan hash layout sebelum perubahan. Tiga jalur lain baca kontrak, siapkan kasus gagal. Sepakati `actor_id`, `target_float_text`, `desc_short`, `pump_on`, dan siapa yang memanggil `sync_homes`. Gunakan satu baseline 0.7.0 yang sama.
- **Menit 195 sampai 240.** Jalankan seluruh suite, uji jatah dua cabang di scene, periksa save, ukur ulang render. Berbagi hasil, jangan memperbaiki file milik jalur lain serentak.
- **Menit 240 sampai 270.** Putar ulang di HP, benahi yang gagal, ulang tes terkait. Asumsi editor, template Android dan HP siap saat mulai. Kalau waktu mepet, potong riak baru, variasi pose pedagang lalu giliran asap. Pertahankan kebenaran isi tangan, ID, jatah, harga, status rumah dan tes save. P1 tetap di luar sesi.

## Cara membuktikan selesai

### Simulasi dan input

Dari `godot-diorama/`, pakai Godot 4.8 sesuai `project.godot`. Contoh di Linux untuk 16 suite lama dan setiap `test_*.gd` baru. Pisahkan direktori data tiap proses karena beberapa tes menulis save dan pengaturan audio. Semua perintah di sini untuk sesi implementasi.

```sh
for suite in tests/test_*.gd
do
    XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --script "res://$suite" || exit 1
done
```

- Bandingkan hasil dan kode keluar setiap suite dengan baseline. `tests/test_input.gd` memeriksa katalog. Tetap tekan sel di HUD asli. Uji tap, drag kronik, joystick, ganti kamera, marker ID saat orang melintas, ghost bangunan dan pembatalan lewat gerak/menu. Sheet terbuka membekukan tick. Dunia baru masih menyapa, Bantu 45 menit game memberi upah yang dijanjikan, dan pemain bisa langsung Makan.
- `tests/test_resume.gd::_test_sim30` memakai seed 20261216 dan 777 selama 30 hari. Pertahankan 25 hidup, nol kematian pemain, ≥20 berpindah, ≤3 lapar berat, nol hari macet, tanpa ID ganda, stok nonnegatif dan save <200.000 byte. `dead_links` di baris 549 dan 572 tidak pernah dinaikkan. Tambahkan cek eksplisit alamat warga hidup yang masih positif harus menunjuk rumah utuh sedesa. Jangan menolak referensi historis ke wajah lama.
- `tests/test_resume.gd::_test_resume_equivalence` menjalankan 1.439 tick dari menit 420 di baris 463-475. Itu berakhir **06.59 hari kedua**. Tambahkan save dengan `minute_of_day = 1439` sungguhan dan satu di menit 764. Bandingkan `state_canon` jalan terus dengan load dua kali, catch-up 0/1/1.440 menit dan tidur. Jaga skema 9, migrasi lama, pemulihan saat save utama rusak dan blokir penimpaan versi lebih baru di `sim/save_manager.gd`.

### Bukti visual dari simulasi yang berjalan

`tests/capture_views.gd:10-55` membekukan simulasi setelah sepuluh frame lalu mengganti pencahayaan. `shot_mode.gd:222-242` bahkan mengisi penerima sendiri dan menahan gestur 999 detik. Keduanya berguna untuk komposisi. Untuk membuktikan sebab akibat, tambahkan `tests/test_desa.gd::_run` yang memuat `main.tscn` dan membiarkan `_tick_sim` memanggil `lunch_check`. Jangan menulis hasil jatah langsung.

1. Salin hanya syarat awal skenario 21,90. Untuk gambar, letakkan penjaga, keluarga, dan warga lapar di sisi lapang relatif terhadap pusat, misalnya (−3, −2), (−4, 0), (−3, 2). Periksa collider dan jarak. Fixture lama menaruh penjaga di tengah sumur. Batasi orang lain lewat data uji saja. Pada waktu kontinu catat lapar tepat sebelum transaksi karena pembaruan kebutuhan berjalan bergiliran.
2. Ambil gambar sebelum, pertengahan lintasan, sesudah ketuk dan setelah tangan turun. Rekam juga orang yang tak terbantu. Bandingkan ID penerima, `skipped_id`, `favor`, debit dengan toleransi 0,001, kronik dan jumlah efek. Ulang dari jarak >16, saat tidur dan sesudah load. Semuanya tetap punya hasil simulasi yang sesuai, tanpa efek lama.
3. Lihat ulang tanpa suara dan tanpa membaca toast. Minta penguji menunjuk penjaga, siapa menerima, siapa urung, serta lapak mana yang tipis. Putar lagi dengan suara. Cek satu ketuk per mangkuk, mute bertahan, mesin dekat padam saat rusak, ombak dan burung tetap ada. Uji 21.30 dengan waktu sim berjalan, termasuk rumah kosong B. Pastikan tangan dan baki terbaca di layar kecil tanpa zoom khusus.

### Performa Vulkan Mobile

Jalankan dengan render sungguhan dari direktori yang sama. Gunakan data baru pada setiap proses, keluaran gambar di luar repo. Pisahkan pengambilan gambar berkecepatan tetap dari pengukuran kecepatan render.

```sh
out="$(mktemp -d)"
XDG_DATA_HOME="$(mktemp -d)" godot --path . --rendering-method mobile --fixed-fps 30 \
    --script res://tests/capture_views.gd -- "$out"
XDG_DATA_HOME="$(mktemp -d)" godot --path . --rendering-method mobile \
    --script res://tests/profile_perf.gd
```

`tests/profile_perf.gd::_process` sudah punya kamera karakter desa A, yaw 2,65, 20 frame pemanasan dan 60 sampel. Jalankan tiga kali sebelum dan sesudah pada mesin, resolusi, kamera dan renderer sama. Pakai median hasil. Catat backend dan GPU. Angka 273 draw di `godot-diorama/README.md:917-924` berasal dari 0.4.2 dengan render perangkat lunak. Ukur ulang `acc6144` untuk pembanding.

| Pemeriksaan | Syarat lolos yang diusulkan |
|---|---|
| Dunia diam, kamera sama | Hash `occupied` sama. Tanpa tambahan draw permanen. Primitif rata-rata naik maksimal 3%. `tests/test_architecture.gd:39-61` tetap satu permukaan per mesh, maksimum rumah 3, kuil 4, bengkel 5, lampu 2, pasar 3, sumur 2. |
| Kerumunan 12.45 dan aksi beruntun | Puncak paling banyak 2 draw tambahan dibanding adegan lama yang sama. Setelah efek habis, tak ada pertumbuhan node setelah 100 pergantian stok dan 20 transfer berurutan. Hangatkan cache mangkuk dahulu. |
| HP target | `PLAN.md` di root baris 140 menargetkan minimal 30 FPS stabil. Rekam 60 detik dekat pasar dan 60 detik kamera dewa. Target waktu frame persentil ke-95 tak memburuk lebih dari 5%. Tambahkan sampel selisih `Time.get_ticks_usec()` pada alat profil kedua versi untuk persentil. Skrip sekarang hanya melaporkan rata-rata monitor dan maksimum delta. |
| Jika turun | Matikan riak tambahan dahulu, kurangi geometri buah dan cek jumlah material, lalu ukur ulang. Pertahankan Vulkan Mobile, kualitas bayangan lama, figur bersendi, pose dan label biaya. Tanpa perangkat, laporkan status HP belum teruji. |

**Batas yang tetap tertutup.** Tidak ada spawn bebas, kuasa dewa penuh, NSFW, kesetaraan NPC penuh, feud keluarga penuh, politik faksi penuh, kalender festival, atau percakapan panjang. Tak ada misi wajib, kelas permanen atau penilaian moral baru. Pemain bebas mengambil peran apa pun. Wajah baru tetap kehilangan reputasi pribadi, pulau tetap menyimpan akibatnya.

## Ringkasan tema dan lima usulan teratas

**Dari Sumur ke Mangkuk** membuat pemain bisa melihat apa yang berubah di desa, siapa yang diuntungkan, dan kapan ia masih bisa ikut campur. Kalau pemain hanya berdiri di alun-alun, cerita tetap jalan.

1. **Tangan warga** membedakan pekerjaan, orang yang makan, dan orang yang urung menerima jatah.
2. **Pompa** mudah ditemukan dekat penyapa, menghabiskan bara secara jujur dan bergantung pada ladang setempat.
3. **Lapak dan sumur** memperlihatkan stok dan mesin lewat siluet kain, buah dan riak.
4. **Beri dan Ambil** menunjukkan barang, arah, serta perubahan yang benar pada orang yang dituju.
5. **Jendela rumah** menyala saat penghuni pulang. Rumah kosong dan puing menyisakan jejak keputusan pemain.
