extends RefCounted

const GROUPS := {
	"face": {"jaw":"Rahang", "chin":"Dagu", "cheek":"Pipi", "eyes":"Ukuran mata",
		"gap":"Jarak mata", "tilt":"Sudut mata", "brow":"Alis", "nose":"Hidung",
		"mouth":"Mulut", "iris":"Iris"},
	"body": {"height":"Tinggi", "shoulders":"Bahu", "torso":"Torso", "waist":"Pinggang",
		"hips":"Pinggul", "legs":"Panjang kaki"},
	"hair": {"bangs":"Poni", "back":"Belakang"}
}
const CHOICES := {"bangs":["Fringe","Sweep"], "back":["Waves","Bob","Knot"]}
const COLORS := {"iris":"7ed4ff"}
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
