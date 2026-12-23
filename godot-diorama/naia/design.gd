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
const KIRANA_CHOICES := {
	"bangs":["Wave","Split"], "back":["Indigo","Short"], "top":["Compass","Sail"],
	"bottom":["Tide","Mini"], "shoes":["Laced","Ankle"], "accessory":["Drop","Stud"]
}
const KIRANA_COLORS := {"iris":"ffc260","base":"34334c","highlight":"398f96",
	"cloth":"f4ebe6","fabric":"f5ebe4","leather":"eee5dc","accent":"30a9b1"}
const KIRANA_SUNSET := {"model":"Kirana","top":"Sail","bottom":"Mini","shoes":"Ankle",
	"accessory":"Stud","cloth":"ae4556","fabric":"f4c589","leather":"623447","accent":"65c9c7"}
const CLOTHING := {"full":"Lengkap", "underwear":"Pakaian dalam", "bare":"Telanjang"}
const PRESETS := {
	"Naia": {},
	"Laras": {"preset":"Laras", "jaw":.95, "chin":.66, "cheek":.53, "eyes":-.64, "tilt":.63, "gap":.46,
		"nose":.89, "brow":-.47, "mouth":.75, "height":.52, "shoulders":.63,
		"waist":.4, "legs":.36, "bangs":"Sweep","back":"Bob"},
	"Suri": {"preset":"Suri", "jaw":-.52,"chin":-.73,"cheek":.85,"eyes":.72,"gap":-.57,"tilt":-.87,
		"nose":-.53,"mouth":-.45,"brow":.79,"height":-.45,"hips":.55,"torso":-.37,
		"shoulders":-.52,"back":"Knot"},
	"Kirana": {"model":"Kirana"}
}


# The optional discriminator belongs to the design, independent of the current
# preset name. A modified Kirana keeps her rig through history and JSON v1.
static func is_kirana(input: Dictionary) -> bool:
	return input.get("model") == "Kirana"


static func character(input: Dictionary) -> String:
	if is_kirana(input):
		return "Kirana"
	return input.preset if input.get("preset") in ["Laras", "Suri"] else "Naia"


static func has_body(input: Dictionary) -> bool:
	return character(input) in ["Naia", "Kirana"]


static func choices_for(input: Dictionary) -> Dictionary:
	return KIRANA_CHOICES if is_kirana(input) else CHOICES


static func colors_for(input: Dictionary) -> Dictionary:
	return KIRANA_COLORS if is_kirana(input) else COLORS


static func defaults(input: Dictionary, sunset := false) -> Dictionary:
	if is_kirana(input):
		return clean(KIRANA_SUNSET if sunset else PRESETS.Kirana)
	return clean(SUNSET if sunset else PRESETS.Naia)


static func clean(input: Dictionary) -> Dictionary:
	var result := PRESETS.Kirana.duplicate() if is_kirana(input) else {}
	if not has_body(input):
		result.preset = character(input)
	var state = input.get("clothing")
	result.clothing = state if has_body(input) and state in CLOTHING else "full"
	var choices := choices_for(input)
	var colors := colors_for(input)
	for group in GROUPS.values():
		for id in group:
			var value = input.get(id)
			if choices.has(id):
				result[id] = value if value in choices[id] else choices[id][0]
			elif colors.has(id):
				result[id] = value if value is String and value.length()==6 and value.is_valid_html_color() else colors[id]
			else:
				result[id] = clampf(value,-1,1) if (value is float or value is int) and is_finite(value) else 0.0
	return result
