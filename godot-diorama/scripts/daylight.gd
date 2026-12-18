extends RefCounted
## Satu jam untuk langit, bayangan matahari, cat dan cahaya di kedua desa.
const PRESETS := {
	"pagi": {
		"sun_rot": Vector3(-48, -41, 0),
		"sun_color": Color("ffebc9"), "sun_energy": 1.06,
		"zenith": Color("429acd"), "horizon": Color("ffe9bd"),
		"ambient": Color("d2e1ff"), "ambient_energy": 0.32,
		"fog": Color("c3e1dc"), "fog_density": 0.0025,
		"lamp": 0.0, "lamp_glow": 0.32, "rune": 1.0, "window": 0.12,
		"night": 0.0, "exposure": 0.9,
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


func setup(parent: Node3D) -> void:
	sun.shadow_enabled = true
	sun.shadow_bias = 0.035
	sun.shadow_normal_bias = 0.9
	# Satu peta bayangan. Jangkauannya mengikuti zoom agar kaki, lis atap
	# dan daun tetap membentuk siluet jelas saat kamera mendekat.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 36.0
	sun.shadow_blur = 1.28
	parent.add_child(sun)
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
	col += vec3(1.,.75,.49)*(pow(sun,84.)*.62 + 2.*smoothstep(.997,.998,sun));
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
	sun.directional_shadow_max_distance = lerpf(192.0, 32.0, close)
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
	for mat: StandardMaterial3D in world.get("lamp_mats", []):
		mat.emission_energy_multiplier = t.lamp_glow * hearth
	for mat: StandardMaterial3D in world.get("rune_mats", []):
		mat.emission_energy_multiplier = t.rune * pulse
	for mat: StandardMaterial3D in world.get("window_mats", []):
		mat.emission_energy_multiplier = t.window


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
