extends RefCounted
## Data statis HUD: kata kerja cadangan, konteks, kategori.
## Label dan biaya hidup datang dari preview resolver, data ini
## hanya fallback sebelum preview pertama dan peta konteks.

const DialogueSheet = preload("res://scripts/dialogue_sheet.gd")

const VERBS := {
	"bicara": ["Bicara", "Sapa dan dengar kabarnya", "5 mnt", false],
	"beri-makanan": ["Beri Pangan", "Kasih 1 pangan dari tasmu", "1 pangan", false],
	"ambil-makanan": ["Ambil Pangan", "Minta atau ambil pangan", "3 mnt", false],
	"beri-kayu": ["Beri Kayu", "Kasih 1 kayu dari tasmu", "1 kayu", false],
	"ambil-kayu": ["Ambil Kayu", "Minta atau ambil kayu", "3 mnt", false],
	"bantu": ["Bantu Kerja", "Ikut kerja di tempat ini", "45 mnt", false],
	"luruskan": ["Luruskan Rumor", "Bantah cerita tentangmu", "10 mnt", false],
	"mengaku": ["Mengaku Identitas", "Klaim wajah lamamu", "15 mnt", false],
	"pukul": ["Pukul", "Saksi akan mengingat", "2 mnt", true],
	"bohong": ["Bohong", "Sangkal tuduhan pengambilan", "5 mnt", false],
	"rayu": ["Rayu", "Tawarkan 1 pangan dari tasmu", "1 pangan", false],
	"ancam": ["Ancam", "Dia takut dan menjaga jarak", "5 mnt", true],
	"urunan-pesta": ["Urunan Pesta", "Kasih 1 pangan ke lumbung pesta", "1 pangan", false],
	"ambil-jatah": ["Ambil Jatah Dulu", "Ambil 1 pangan dari lumbung pesta", "5 mnt", true],
	"abaikan-pesta": ["Abaikan Pesta", "Biarkan warga memutuskan", "gratis", false],
	"minta-rawat": ["Minta Dirawat", "Dia sudah belajar Sembuh", "30 mnt", false],
	"ajak-ikut": ["Ajak Ikut", "Minta dia jadi pengikutmu", "5 mnt", false],
	"minta-bekal": ["Minta Bekal", "Seporsi dari pengikutmu", "5 mnt", false],
	"titip-penerus": ["Titip Penerus", "Dia memimpin pengikutmu nanti", "10 mnt", false],
	"makan": ["Makan", "Isi perut dari tas", "1 pangan", false],
	"tidur": ["Tidur", "Jam bangun dan bayaran di tombol utama", "lihat preview", false],
	"kuasa": ["Ubah Cuaca", "Kuasa kecil, badan ikut kena", "15 mnt", true],
	"ritual": ["Ritual", "Sesaji buat kuil, hasil tidak pasti", "1 pangan · 60 mnt", false],
	"sembuh": ["Rawat Warga Sakit", "Kamu penyembuh: badanmu -3, pasien pulih 25", "30 mnt", false],
	"ramal": ["Ramal", "Tanya tanda musim", "20 mnt", false],
	"uap": ["Senjata Uap", "Tembak uap bertekanan", "5 mnt", true],
	"sembah": ["Sembah Makhluk", "Berlutut di hadapannya", "30 mnt", false],
	"beri-makhluk": ["Beri Makan Makhluk", "Kasih pangan ke makhluk", "2 pangan · 15 mnt", false],
	"buru": ["Buru", "Berburu makhluk kuno", "45 mnt", true],
	"pompa": ["Pompa", "Nyalakan atau matikan pompa", "5 mnt", false],
	"hancurkan": ["Hancurkan", "Robohkan struktur terdekat", "15 mnt", true],
	"tanah-naik": ["Tanah Naik", "Angkat tanah di kakimu", "45 mnt", false],
	"tanah-turun": ["Tanah Turun", "Turunkan tanah di kakimu", "45 mnt", false],
	"bangun-pagar": ["Bangun Pagar", "Pagar kayu sederhana", "2 kayu · 30 mnt", false],
	"bangun-peti": ["Pasang Peti", "Peti penyimpanan", "2 kayu · 30 mnt", false],
	"bangun-pohon": ["Tanam Pohon", "Bibit pohon baru", "1 kayu · 20 mnt", false],
	"bangun-rumah": ["Bangun Rumah", "Rumahmu sendiri", "12 kayu · 120 mnt", false],
	"bangun-alat": ["Buat Alat", "Alat kerja bengkel", "6 kayu · 60 mnt", false],
	"bangun-gudang": ["Bangun Gudang", "Simpan hasil desa", "10 kayu · 90 mnt", false],
	"bangun-menara": ["Bangun Menara", "Menara pandang", "10 kayu · 90 mnt", false],
	"bangun-tembok": ["Bangun Tembok", "Tembok batu", "2 kayu · 45 mnt", false],
	"bangun-mesin": ["Bangun Mesin", "Mesin uap produksi", "14 kayu · 120 mnt", false],
	"bangun-tambang": ["Buka Tambang", "Gali batu bara", "14 kayu · 120 mnt", false],
}
const CONTEXTS := {
	"warga": ["bicara", "Bicara",
		["bantu", "makan", "beri-makanan", "ambil-makanan",
		"beri-kayu", "ambil-kayu", "luruskan", "mengaku", "pukul"]],
	"kuil": ["ritual", "Ritual",
		["sembuh", "ramal", "bantu", "tidur"]],
	"bengkel": ["bantu", "Kerja Uap",
		["uap", "pompa", "bangun-alat", "bangun-mesin"]],
	"makhluk": ["beri-makhluk", "Beri Makan",
		["sembah", "buru"]],
	"rumah": ["tidur", "Tidur",
		["makan", "bantu", "hancurkan"]],
	"kerja": ["bantu", "Bantu Kerja",
		["makan", "pompa", "hancurkan"]],
	"lahan": ["bangun-pohon", "Tanam Pohon",
		["hancurkan", "bangun-pagar", "bangun-peti",
		"tanah-naik", "tanah-turun", "tidur"]],
}
const CATEGORIES := {
	"Bangun": ["bangun-pagar", "bangun-peti", "bangun-pohon", "bangun-rumah",
		"bangun-alat", "bangun-gudang", "bangun-menara", "bangun-tembok",
		"bangun-mesin", "bangun-tambang", "pompa", "hancurkan"],
	"Kuasa": ["kuasa", "ritual", "sembuh", "ramal", "sembah",
		"beri-makhluk", "buru", "uap"],
	"Dunia": ["makan", "tidur", "bicara", "beri-makanan", "ambil-makanan",
		"beri-kayu", "ambil-kayu", "bantu", "pukul", "luruskan", "mengaku",
		"tanah-naik", "tanah-turun"],
}
static func all_reachable_actions() -> Array:
	var out: Array = []
	for ctx in CONTEXTS.values():
		if not out.has(ctx[0]):
			out.append(ctx[0])
		for a in ctx[2]:
			if not out.has(a):
				out.append(a)
	for cat in CATEGORIES.values():
		for a in cat:
			if not out.has(a):
				out.append(a)
	for a in ["urunan-pesta", "ambil-jatah", "abaikan-pesta",
			"minta-rawat", "ajak-ikut", "minta-bekal",
			"titip-penerus"]:
		if not out.has(a):
			out.append(a)
	for a in DialogueSheet.ACTIONS:
		if not out.has(a):
			out.append(a)
	return out

## Kategori terpangkas per konteks: grid satu layar, bukan
## daftar panjang. Bangun tetap semua pilihan bangun (10 sel),
## Kuasa dan Dunia hanya kata kerja yang relevan di tempat ini.
## Kata kerja lain tetap terjangkau lewat Lainnya konteksnya.
static func category_actions(cat: String, context: String) -> Array:
	match cat:
		"Bangun":
			return ["bangun-pagar", "bangun-peti", "bangun-pohon",
				"bangun-rumah", "bangun-alat", "bangun-gudang",
				"bangun-menara", "bangun-tembok", "bangun-mesin",
				"bangun-tambang"]
		"Kuasa":
			var kuasa: Array = ["kuasa", "ritual", "sembuh", "ramal"]
			if context == "makhluk":
				kuasa.append_array(["sembah", "beri-makhluk", "buru"])
			elif context in ["warga", "bengkel"]:
				kuasa.append("uap")
			return kuasa
		"Dunia":
			match context:
				"warga":
					return ["makan", "tidur", "bicara",
						"beri-makanan", "ambil-makanan",
						"beri-kayu", "ambil-kayu", "bantu", "pukul",
						"luruskan", "mengaku"]
				"bengkel", "kerja":
					return ["makan", "tidur", "bantu", "pompa",
						"hancurkan", "tanah-naik", "tanah-turun"]
				"rumah":
					return ["makan", "tidur", "bantu", "hancurkan",
						"tanah-naik", "tanah-turun"]
				"kuil", "makhluk":
					return ["makan", "tidur", "tanah-naik",
						"tanah-turun"]
				_:
					return ["makan", "tidur", "hancurkan",
						"tanah-naik", "tanah-turun"]
	return []
