extends RefCounted
## Satu jam untuk langit, bayangan matahari, cat dan cahaya di kedua desa.
const PRESETS := {
	"pagi": {
		"sun_rot": Vector3(-48, -41, 0),
		"sun_color": Color("ffe3ae"), "sun_energy": 1.10,
		"zenith": Color("3f9db8"), "horizon": Color("ffe7b0"),
		"ambient": Color("d9e8c2"), "ambient_energy": 0.34,
		"fog": Color("cfe3bd"), "fog_density": 0.0025,
		"lamp": 0.0, "lamp_glow": 0.04, "rune": 1.0, "window": 0.05,
		"night": 0.0, "exposure": 0.92,
	},
	"senja": {
		"sun_rot": Vector3(-23, 68, 0),
		"sun_color": Color("ff9950"), "sun_energy": 1.32,
		"zenith": Color("775895"), "horizon": Color("ffb367"),
		"ambient": Color("e4b6ce"), "ambient_energy": 0.34,
		"fog": Color("f59978"), "fog_density": 0.0048,
		"lamp": 1.45, "lamp_glow": 1.45, "rune": 1.65, "window": 1.15,
		"night": 0.25, "exposure": 0.96,
	},
	"malam": {
		"sun_rot": Vector3(-37, 134, 0),
		"sun_color": Color("99c2ff"), "sun_energy": 0.15,
		"zenith": Color("161943"), "horizon": Color("597daa"),
		"ambient": Color("91aaee"), "ambient_energy": 0.13,
		"fog": Color("435789"), "fog_density": 0.006,
		"lamp": 2.55, "lamp_glow": 1.85, "rune": 1.95, "window": 1.55,
		"night": 1.0, "exposure": 0.84,
	},
}

var sun := DirectionalLight3D.new()
var env := Environment.new()
var sky_mat := ShaderMaterial.new()
var _shadow_guard: Node


## Fade kamera menyalakan lagi cast_shadow semua node bangunan.
## Penjaga prioritas akhir ini mematikan lagi node emissive kecil
## dan air sumur sesudah fade, tanpa mengubah transparansinya.
class _ShadowGuard:
	extends Node
	var nodes: Array = []

	func _process(_delta: float) -> void:
		for node in nodes:
			if node != null and is_instance_valid(node):
				(node as MeshInstance3D).cast_shadow = \
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func setup(parent: Node3D) -> void:
	sun.shadow_enabled = true
	sun.shadow_bias = 0.025
	sun.shadow_normal_bias = 0.38
	# Satu peta bayangan. Jangkauannya mengikuti zoom agar kaki, lis atap
	# dan daun tetap membentuk siluet jelas saat kamera mendekat.
	# Mode dewa dibatasi supaya peta 1024 tidak menyebar terlalu tipis.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 160.0
	sun.shadow_blur = 1.28
	parent.add_child(sun)
	_shadow_guard = _ShadowGuard.new()
	_shadow_guard.process_priority = 1000
	parent.add_child(_shadow_guard)
	var shader := Shader.new()
	shader.code = """
shader_type sky;
uniform vec3 zenith : source_color;
uniform vec3 horizon : source_color;
uniform float night;
void sky(){
	vec3 d = EYEDIR;
	float altitude = max(d.y,0.);
	float a = atan(d.x,d.z);
	vec3 col = mix(horizon,zenith,smoothstep(0.,.62,pow(altitude,.69)));
	// Pangkal awan datar dan tepian bergerigi seperti guntingan kertas.
	float lobe = abs(sin(17.*a + 1.6*sin(8.*a)));
	float top = .085+.06*lobe+.075*sin(9.*a)+.038*sin(28.*a);
	float cloud = smoothstep(.032,.064,d.y)*(1.-smoothstep(top,top+.014,d.y));
	col = mix(col, horizon*1.24, cloud*.72);
	vec2 cell = vec2(54.*a,80.*d.y);
	float seed = fract(52.982 * fract(dot(floor(cell),vec2(.06711,.00584))));
	float star = 1.-smoothstep(.02,.135,length(fract(cell)-.5));
	col += star*smoothstep(.84,.99,seed)*night*smoothstep(.05,.18,d.y);
	float sun = max(dot(d,LIGHT0_DIRECTION),0.);
	float day_disc = pow(sun,84.)*.62 + 2.*smoothstep(.997,.998,sun);
	// Malam hari cakram yang sama menjadi bulan sabit pucat.
	vec3 bite_dir = normalize(LIGHT0_DIRECTION + vec3(.014,.007,0.));
	float bite = smoothstep(.9981,.9988,max(dot(d,bite_dir),0.));
	float moon_disc = smoothstep(.9985,.9991,sun) * (1.-bite);
	float moon_halo = pow(sun,180.)*.20;
	col += vec3(1.,.75,.49)*day_disc*(1.-night);
	col += vec3(.82,.90,1.)*(moon_disc*1.35 + moon_halo)*night;
	COLOR = col;
}
"""
	sky_mat.shader = shader
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky_mat
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.9
	env.fog_enabled = true
	env.fog_sky_affect = 0.14
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_strength = 0.95
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.15
	var node := WorldEnvironment.new()
	node.environment = env
	parent.add_child(node)


func apply(t: Dictionary, world: Dictionary, zoom: float, elapsed: float) -> void:
	sun.rotation_degrees = t.sun_rot
	sun.light_color = t.sun_color
	sun.light_energy = t.sun_energy
	var close := smoothstep(0.05,1.0,zoom)
	sun.directional_shadow_max_distance = lerpf(160.0, 34.0, close)
	if _shadow_guard != null:
		_shadow_guard.nodes = world.get("emissive_nodes", [])
	for key in ["zenith", "horizon", "night"]:
		sky_mat.set_shader_parameter(key,t[key])
	env.ambient_light_color = t.ambient
	env.ambient_light_energy = t.ambient_energy
	env.fog_light_color = t.fog
	env.tonemap_exposure = t.exposure
	for mat: ShaderMaterial in world.get("sea_mats", []):
		mat.set_shader_parameter("night", t.night)
	# Dari atas seluruh diorama berada di belakang jarak kabut desa.
	env.fog_density = t.fog_density * lerpf(0.096, 1.0, close)
	var hearth := 1.0 + 0.043*sin(elapsed*6.0) + 0.024*sin(elapsed*11.1)
	var pulse := 1.0 + 0.07*sin(elapsed*2.1)
	for light: OmniLight3D in world.get("lamp_lights", []):
		match light.get_meta("kutub", ""):
			"kuil": light.light_energy = pulse*(1.0 + t.lamp)
			"bengkel": light.light_energy = hearth*(1.25 + t.lamp)
			_: light.light_energy = t.lamp
	# Kaca mati siang hari berwarna biru. Warna hangat aslinya
	# disimpan sekali di meta supaya senja dan malam kembali oranye.
	var glass_base := Color("5d93b8").lerp(Color("16283f"), t.night)
	for mat: StandardMaterial3D in world.get("lamp_mats", []):
		if not mat.has_meta("warm_color"):
			mat.set_meta("warm_color", mat.emission)
		var warm: Color = mat.get_meta("warm_color")
		var glow: float = float(t.lamp_glow) * hearth
		var lit := clampf(glow / 1.15, 0.0, 1.0)
		mat.albedo_color = glass_base.lerp(warm, lit)
		mat.emission = glass_base.lerp(warm, lit)
		mat.emission_energy_multiplier = glow
	for mat: StandardMaterial3D in world.get("rune_mats", []):
		mat.emission_energy_multiplier = t.rune * pulse
	for mat: StandardMaterial3D in world.get("window_mats", []):
		if not mat.has_meta("warm_color"):
			mat.set_meta("warm_color", mat.emission)
		var warm: Color = mat.get_meta("warm_color")
		# sync_homes menitipkan faktor penghuni per material rumah.
		# Material jendela lain tanpa faktor memakai terang penuh.
		var factor := float(mat.get_meta("home_factor")) if mat.has_meta("home_factor") else 1.0
		var glow: float = float(t.window) * factor
		var lit := clampf(glow / 1.05, 0.0, 1.0)
		mat.albedo_color = glass_base.lerp(warm, lit)
		mat.emission = glass_base.lerp(warm, lit)
		mat.emission_energy_multiplier = glow


static func blend(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out: Dictionary = {}
	for key in a.keys():
		var va = a[key]
		var vb = b[key]
		if va is Color:
			out[key] = (va as Color).lerp(vb, t)
		elif va is Vector3:
			# Sudut matahari diblend lewat jalur terpendek.
			var d = Vector3(
				wrapf(vb.x - va.x, -180.0, 180.0),
				wrapf(vb.y - va.y, -180.0, 180.0), 0.0)
			out[key] = va + d * t
		else:
			out[key] = lerpf(float(va), float(vb), t)
	return out
