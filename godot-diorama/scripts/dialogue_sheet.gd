extends RefCounted
## Baris jawaban tuduhan untuk sheet Bicara, fase 8.
## Muncul hanya saat lawan bicara punya tuduhan pengambilan.
## Petunjuk aku lihat atau aku dengar membedakan saksi dan
## pembawa kabar sebelum pemain memilih jawaban.

const ACTIONS := ["bohong", "rayu", "ancam"]


static func rows_for(origin_kind: String) -> Array:
	if origin_kind == "":
		return []
	var seen = origin_kind == "langsung"
	var hint = "Dia melihatnya sendiri" if seen \
		else "Dia cuma dengar kabar"
	return [
		{"action": "bohong", "label": "Bohong",
			"desc": "Sangkal tuduhan. " + hint, "cost": "5 mnt",
			"danger": seen},
		{"action": "rayu", "label": "Rayu",
			"desc": "Tawarkan 1 pangan dari tasmu", "cost": "1 pangan",
			"danger": false},
		{"action": "ancam", "label": "Ancam",
			"desc": "Dia takut dan menjaga jarak", "cost": "5 mnt",
			"danger": true},
	]
