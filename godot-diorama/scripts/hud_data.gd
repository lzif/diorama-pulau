extends RefCounted
## Sasaran menentukan pilihan. Label, biaya dan alasan aktif mengikuti
## resolver. Risiko tetap berlaku juga sebelum pratinjau pertama.

const DialogueSheet = preload("res://scripts/dialogue_sheet.gd")

const VERBS := {
	"bicara": ["Bicara", "Sapa dan dengar kabarnya", "5 mnt", false],
	"janji-pangan": ["Janji Seporsi", "Janji 1 pangan dalam 6 jam; ingkar merusak kepercayaan", "5 mnt", true],
	"beri-makanan": ["Beri Pangan", "Kasih 1 pangan dari tasmu", "1 pangan", false],
	"ambil-makanan": ["Ambil Pangan", "Minta atau ambil pangan", "3 mnt", true],
	"beri-kayu": ["Beri Kayu", "Kasih 1 kayu dari tasmu", "1 kayu", false],
	"ambil-kayu": ["Ambil Kayu", "Minta atau ambil kayu", "3 mnt", true],
	"bantu": ["Bantu Kerja", "Ikut kerja di tempat ini", "45 mnt", false],
	"beli-pangan": ["Beli Pangan", "Dari lumbung desa", "10 mnt", false],
	"jual-pangan": ["Jual Pangan", "Untuk lumbung desa", "10 mnt", false],
	"luruskan": ["Luruskan Rumor", "Bantah cerita tentangmu", "10 mnt", false],
	"mengaku": ["Mengaku Identitas", "Klaim wajah lamamu", "15 mnt", true],
	"pukul": ["Pukul", "Saksi akan mengingat", "2 mnt", true],
	"bohong": ["Bohong", "Sangkal tuduhan pengambilan", "5 mnt", true],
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
	"tidur": ["Tidur", "Lihat jam bangun dan bayaran", "lihat preview", false],
	"kuasa": ["Ubah Cuaca", "Kuasa kecil, badan ikut kena", "15 mnt", true],
	"ritual": ["Ritual", "Sesaji buat kuil, hasil tidak pasti", "1 pangan · 60 mnt", false],
	"sembuh": ["Rawat Sakit", "Kamu penyembuh: badanmu -3, pasien pulih 25", "30 mnt", false],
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

## Aksi primer, judul singkat, lalu isi lembar sasaran. Primer kosong
## membuka lembar tanpa menjalankan aksi pada struktur atau tanah.
const CONTEXTS := {
	"warga": ["bicara", "Bicara",
		["bicara", "bantu", "beri-makanan", "janji-pangan", "beri-kayu",
		"ambil-makanan", "ambil-kayu", "luruskan", "mengaku",
		"pukul", "sembuh", "uap"]],
	"kuil": ["ritual", "Ritual",
		["ritual", "ramal", "bantu", "tidur", "hancurkan"]],
	"bengkel": ["bantu", "Kerja Uap", ["bantu", "hancurkan"]],
	"makhluk": ["beri-makhluk", "Beri Makan",
		["beri-makhluk", "sembah", "buru"]],
	"rumah": ["tidur", "Tidur", ["tidur", "makan", "hancurkan"]],
	"kerja": ["bantu", "Bantu Kerja", ["bantu", "hancurkan"]],
	"pasar": ["bantu", "Bantu Kerja", ["beli-pangan", "jual-pangan", "bantu", "hancurkan"]],
	"sumur": ["pompa", "Pompa", ["pompa", "bantu", "hancurkan"]],
	"struktur": ["hancurkan", "Hancurkan", ["hancurkan"]],
	"lahan": ["", "Buka pilihan", ["makan", "tidur"]],
}

const CATEGORIES := {
	"Bangun": ["bangun-pagar", "bangun-peti", "bangun-pohon", "bangun-rumah",
		"bangun-alat", "bangun-gudang", "bangun-menara", "bangun-tembok",
		"bangun-mesin", "bangun-tambang", "tanah-naik", "tanah-turun"],
	"Kuasa": ["kuasa", "ritual", "ramal", "sembuh", "uap",
		"beri-makhluk", "sembah", "buru"],
	"Diri": ["makan", "tidur"],
}
const FESTIVAL := ["urunan-pesta", "ambil-jatah", "abaikan-pesta"]
const FOLLOWER := ["minta-bekal", "titip-penerus"]


static func all_reachable_actions() -> Array:
	var out: Array = []
	for ctx in CONTEXTS.values():
		for action in ctx[2]:
			if not out.has(action):
				out.append(action)
	for cat in CATEGORIES.values():
		for action in cat:
			if not out.has(action):
				out.append(action)
	out.append_array(DialogueSheet.ACTIONS)
	out.append_array(["minta-rawat", "ajak-ikut"])
	out.append_array(FOLLOWER)
	out.append_array(FESTIVAL)
	return out


static func category_actions(cat: String, context: String) -> Array:
	if cat == "Lainnya":
		return CONTEXTS[context][2].duplicate()
	return CATEGORIES.get(cat, []).duplicate()


## Semua jalur, termasuk saat pratinjau kosong atau berubah saat ditekan.
static func requires_hold(action: String) -> bool:
	return bool(VERBS[action][3])
