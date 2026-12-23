extends RefCounted

const GROUPS := {
	"face": {"jaw":"Rahang", "chin":"Dagu", "cheek":"Pipi", "eyes":"Ukuran mata",
		"gap":"Jarak mata", "tilt":"Sudut mata", "brow":"Alis", "nose":"Hidung",
		"mouth":"Mulut", "iris":"Iris"},
	"body": {"height":"Tinggi", "shoulders":"Bahu", "torso":"Torso", "waist":"Pinggang",
		"hips":"Pinggul", "legs":"Panjang kaki"},
	"hair": {"bangs":"Poni", "back":"Belakang","base":"Dasar","highlight":"Highlight"},
	"outfit":{"top":"Atasan","cloth":"Warna atasan","bottom":"Bawahan","fabric":"Warna bawahan",
		"shoes":"Sepatu","leather":"Warna sepatu","accessory":"Aksesori","accent":"Warna aksesori"}
}
const CHOICES := {"bangs":["Fringe","Sweep"], "back":["Waves","Bob","Knot"],
	"top":["Blouse","Knit"],"bottom":["Wrap","Flare"],"shoes":["Loafers","Boots"],
	"accessory":["Cuff","Watch"]}
const COLORS := {"iris":"7ed4ff","base":"df996b","highlight":"fff4e9",
	"cloth":"d9d9e6","fabric":"246075","leather":"522e40","accent":"2d828f"}
const SUNSET := {"top":"Knit","cloth":"ae4556","bottom":"Flare","fabric":"f4c589",
	"accessory":"Watch","accent":"393354","shoes":"Boots","leather":"623447",
	"base":"5a273c","highlight":"cf745c","iris":"76c59a","bangs":"Sweep","back":"Waves"}
const PRESETS := {
	"Naia": {},
	"Laras": {"jaw":.95, "chin":.66, "cheek":.53, "eyes":-.64, "tilt":.63, "gap":.46,
		"nose":.89, "brow":-.47, "mouth":.75, "height":.52, "shoulders":.63,
		"waist":.4, "legs":.36, "bangs":"Sweep","back":"Bob"},
	"Suri": {"jaw":-.52,"chin":-.73,"cheek":.85,"eyes":.72,"gap":-.57,"tilt":-.87,
		"nose":-.53,"mouth":-.45,"brow":.79,"height":-.45,"hips":.55,"torso":-.37,
		"shoulders":-.52,"back":"Knot"}
}


static func clean(input: Dictionary) -> Dictionary:
	var result := {}
	for group in GROUPS.values():
		for id in group:
			var value = input.get(id)
			if CHOICES.has(id):
				result[id] = value if value in CHOICES[id] else CHOICES[id][0]
			elif COLORS.has(id):
				result[id] = value if value is String and value.length()==6 and value.is_valid_html_color() else COLORS[id]
			else:
				result[id] = clampf(value,-1,1) if (value is float or value is int) and is_finite(value) else 0.0
	return result
