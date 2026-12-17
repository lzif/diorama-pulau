extends Node3D
## Orkestrasi prototipe diorama: dunia, pemain, warga, makhluk kuno,
## kamera, HUD, dan siklus waktu pagi/senja/malam.

const Geo = preload("res://scripts/geo.gd")
const WorldBuilder = preload("res://scripts/world_builder.gd")
const PlayerScript = preload("res://scripts/player.gd")
const NpcScript = preload("res://scripts/npc.gd")
const CreatureScript = preload("res://scripts/creature.gd")
const CameraRigScript = preload("res://scripts/camera_rig.gd")
const HudScript = preload("res://scripts/hud.gd")
const SimState = preload("res://scripts/sim/sim_state.gd")
const SimEngine = preload("res://scripts/sim/sim_engine.gd")
const SaveManager = preload("res://scripts/sim/save_manager.gd")
const WorldData = preload("res://scripts/sim/world_data.gd")

## Satu tick sim = 1 menit game, dipanggil tiap 0,5 detik nyata.
## Hari game 1440 menit = 720 detik = 12 menit nyata, sesuai plan.
const SIM_TICK_SECONDS := 0.5

var _player: CharacterBody3D
var _camera_rig: Node3D
var _hud: CanvasLayer
var _sun: DirectionalLight3D
var _env: Environment
var _sky_mat: ProceduralSkyMaterial
var _world: Dictionary = {}
var _time_current: Dictionary = {}
var _time_target: Dictionary = {}
var _elapsed := 0.0
var _shot_mode := ""
var _shot_out := ""
var _shot_frames := 0
var _shot_ctx := false
var _sim: RefCounted
var _engine: RefCounted
var _tick_acc := 0.0
var _save_acc := 0.0
var _hud_acc := 1.0
var _message_until := 0.0
var _saved: Dictionary = {}
var _load_status := "belum-ada"
var _load_blocked := false
var _world_data: RefCounted
var _creature: Node3D
var _builder: Node3D
var _dynamic_nodes: Dictionary = {}
var _known_player_id: int = -1

const TIME_PRESETS := {
	"pagi": {
		"sun_rot": Vector3(-52.0, -38.0, 0.0),
		"sun_color": Color(1.0, 0.94, 0.82), "sun_energy": 1.02,
		"sky_top": Color(0.32, 0.62, 0.92), "sky_horizon": Color(0.78, 0.90, 0.97),
		"ground": Color(0.45, 0.62, 0.50),
		"ambient": Color(0.72, 0.82, 0.92), "ambient_energy": 0.36,
		"fog": Color(0.78, 0.90, 0.97), "fog_density": 0.0007,
		"lamp": 0.0, "lamp_glow": 0.35, "rune": 1.5, "window": 0.25,
	},
	"senja": {
		"sun_rot": Vector3(-14.0, -112.0, 0.0),
		"sun_color": Color(1.0, 0.62, 0.38), "sun_energy": 1.05,
		"sky_top": Color(0.36, 0.42, 0.72), "sky_horizon": Color(0.99, 0.66, 0.42),
		"ground": Color(0.42, 0.36, 0.34),
		"ambient": Color(0.72, 0.58, 0.62), "ambient_energy": 0.30,
		"fog": Color(0.94, 0.66, 0.48), "fog_density": 0.0022,
		"lamp": 0.85, "lamp_glow": 2.0, "rune": 2.4, "window": 1.7,
	},
	"malam": {
		"sun_rot": Vector3(-38.0, 128.0, 0.0),
		"sun_color": Color(0.62, 0.72, 0.98), "sun_energy": 0.32,
		"sky_top": Color(0.05, 0.09, 0.24), "sky_horizon": Color(0.16, 0.24, 0.44),
		"ground": Color(0.08, 0.12, 0.16),
		"ambient": Color(0.34, 0.44, 0.68), "ambient_energy": 0.28,
		"fog": Color(0.13, 0.20, 0.36), "fog_density": 0.0028,
		"lamp": 1.6, "lamp_glow": 3.2, "rune": 3.4, "window": 2.6,
	},
}


func _ready() -> void:
	_build_environment()
	# Save dimuat sebelum dunia digambar supaya mutasi heightfield
	# dari save adalah yang tergambar, bukan terrain dasar.
	var load_result = SaveManager.load_with_status()
	_saved = load_result["dict"]
	_load_status = String(load_result["status"])
	_load_blocked = bool(load_result["blocked"])
	_world_data = WorldData.new()
	_world_data.apply_height_deltas(_saved.get("height_deltas", {}))
	_builder = WorldBuilder.new()
	_builder.world_data = _world_data
	add_child(_builder)
	_world = _builder.build()
	_init_sim()

	_player = PlayerScript.new()
	var me = _sim.player()
	var spawn = Vector3(me.pos.x, 0, me.pos.y)
	spawn.y = _world_data.height_at(spawn.x, spawn.z) + 0.4
	_player.position = spawn
	add_child(_player)

	_spawn_npcs()
	_creature = CreatureScript.new()
	_creature.world_data = _world_data
	_creature.sim_minute = _sim.minute_of_day
	add_child(_creature)

	_camera_rig = CameraRigScript.new()
	_camera_rig.target_node = _player
	_camera_rig.roofs = _world["roofs"]
	_camera_rig.world_data = _world_data
	add_child(_camera_rig)

	_hud = HudScript.new()
	add_child(_hud)
	_hud.camera_preset.connect(func(mode: String) -> void:
		_camera_rig.set_preset(mode))
	_hud.time_preset.connect(_set_time_preset)
	_hud.game_action.connect(_on_game_action)
	_hud.debug_action.connect(_on_debug_action)
	if _load_status == "versi-masa-depan":
		_hud.set_message("Save ini dari versi game lebih baru. Autosave dimatikan supaya save tidak tertimpa, perbarui game untuk melanjutkan.")
	elif _load_status == "rusak":
		_hud.set_message("Save lama rusak dan dikarantina, tidak dihapus. Dunia baru dimulai.")
	elif _load_status == "dari-backup":
		_hud.set_message("Save utama rusak, dunia dipulihkan dari backup.")
	else:
		_hud.set_message("Kamu pendatang lapar di tepi desa. Bantu kerja, makan, cari tempat tidur.")
	_sync_dynamic_structures()

	_time_current = TIME_PRESETS["pagi"].duplicate()
	_time_target = TIME_PRESETS["pagi"].duplicate()
	_apply_time()
	_setup_screenshot_mode()


## Mode verifikasi render: --shot=dewa|karakter --out=/path.png
## --time=pagi|senja|malam. Dipakai screenshot bukti, bukan gameplay.
func _setup_screenshot_mode() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot_mode = arg.trim_prefix("--shot=")
		elif arg.begins_with("--out="):
			_shot_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--ctx="):
			var ctx := arg.trim_prefix("--ctx=")
			var labels := {"warga": "Sari · Petani", "kuil": "Kuil Kepercayaan",
				"bengkel": "Bengkel Uap", "makhluk": "Makhluk Kuno",
				"lahan": "Lahan Kosong", "panel": "Lahan Kosong"}
			if labels.has(ctx):
				_shot_ctx = true
				_hud.set_context_kind(ctx if ctx != "panel" else "lahan",
					labels[ctx])
				if ctx == "panel":
					_hud._open_panel("Kronik")
				elif ctx == "kuil":
					_hud._toggle_sheet("Lainnya")
		elif arg.begins_with("--time="):
			var preset := arg.trim_prefix("--time=")
			if TIME_PRESETS.has(preset):
				_time_current = TIME_PRESETS[preset].duplicate()
				_time_target = TIME_PRESETS[preset].duplicate()
				_apply_time()
	if _shot_mode == "karakter":
		_player.position = Vector3(Geo.VILLAGE_A.x + 1.5,
			_world_data.height_at(Geo.VILLAGE_A.x + 1.5, Geo.VILLAGE_A.y + 6.5) + 0.4,
			Geo.VILLAGE_A.y + 6.5)
		_camera_rig.yaw = 2.65
		_camera_rig.zoom_t = 1.0
		_camera_rig.set_preset("karakter")
	elif _shot_mode == "dewa":
		_camera_rig.yaw = 0.75
		_camera_rig.zoom_t = 0.0
		_camera_rig.set_preset("dewa")


func _build_environment() -> void:
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.shadow_bias = 0.06
	_sun.shadow_normal_bias = 1.6
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_max_distance = 130.0
	_sun.light_angular_distance = 1.2
	add_child(_sun)

	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sun_angle_max = 24.0
	_sky_mat.sun_curve = 0.08
	var sky := Sky.new()
	sky.sky_material = _sky_mat
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.tonemap_exposure = 0.94
	_env.fog_enabled = true
	_env.glow_enabled = true
	_env.glow_intensity = 0.55
	_env.glow_strength = 0.85
	_env.glow_bloom = 0.08
	var world_env := WorldEnvironment.new()
	world_env.environment = _env
	add_child(world_env)


func _init_sim() -> void:
	# Restore mencocokkan record save ke footprint berdasarkan id dan
	# jenis, dan menangani save v1 tanpa person.
	_sim = SimState.restore(_saved, _world["occupied"], _world_data)
	_sim.save_blocked = _load_blocked
	_engine = SimEngine.new(_sim)
	# Catch-up maksimal satu hari game, badan pemain tidak dihukum,
	# dan disimpan segera supaya tidak berulang saat dibuka lagi.
	SaveManager.apply_catchup(_sim, _engine,
		int(_saved.get("saved_unix", 0)),
		int(Time.get_unix_time_from_system()))


func _spawn_npcs() -> void:
	for p in _sim.persons:
		if p.person_id == _sim.player_person_id:
			continue
		var npc := NpcScript.new()
		npc.world_data = _world_data
		add_child(npc)
		npc.bind_person(p, 1000 + p.person_id * 37)


func _set_time_preset(name: String) -> void:
	if TIME_PRESETS.has(name):
		_time_target = TIME_PRESETS[name].duplicate()
		_sim.minute_of_day = {"pagi": 480.0, "senja": 1050.0,
			"malam": 1260.0}[name]


func _process(delta: float) -> void:
	_elapsed += delta
	if _shot_mode != "" and _shot_out != "":
		_shot_frames += 1
		if _shot_frames == 45:
			var img := get_viewport().get_texture().get_image()
			img.save_png(_shot_out)
			print("SCREENSHOT SAVED: ", _shot_out)
			get_tree().quit()
	if _player != null and _hud != null and _camera_rig != null:
		_player.joystick_vector = _hud.joystick_vector
		_player.camera_yaw = _camera_rig.yaw
	if _player != null and _player.fall_impact > 0.0:
		var fall_msg = _engine.hazard_fall(_player.fall_impact)
		if fall_msg != "":
			_hud.set_message(fall_msg)
		_player.fall_impact = 0.0
	if _sim != null and _player != null \
			and _sim.player_person_id != _known_player_id:
		# Wajah baru: badan view pindah ke person sim yang baru.
		var fresh = _sim.player()
		_player.global_position = Vector3(fresh.pos.x,
			_world_data.height_at(fresh.pos.x, fresh.pos.y) + 0.2,
			fresh.pos.y)
		_known_player_id = _sim.player_person_id
		SaveManager.save(_sim)
	_tick_sim(delta)
	# Kristal melayang berputar, roda gigi bengkel berputar.
	for crystal in _world.get("crystals", []):
		var c := crystal as Node3D
		c.rotation.y += delta * 0.9
		c.position.y = 3.1 + sin(_elapsed * 1.7 + c.global_position.x) * 0.16
	for entry in _world.get("gears", []):
		if bool(_sim.workshop_by_village.get(entry["village"], false)):
			(entry["node"] as Node3D).rotation.z += delta * 0.85
	if _creature != null:
		_creature.sim_minute = _sim.minute_of_day
	# Transisi waktu halus.
	var w := clampf(delta * 2.4, 0.0, 1.0)
	for key in _time_target.keys():
		var cur = _time_current[key]
		var tgt = _time_target[key]
		if cur is Color:
			_time_current[key] = (cur as Color).lerp(tgt, w)
		elif cur is Vector3:
			_time_current[key] = (cur as Vector3).lerp(tgt, w)
		elif cur is float:
			_time_current[key] = lerpf(cur, tgt, w)
	_apply_time()


func _apply_time() -> void:
	if _time_current.is_empty():
		return
	_sun.rotation_degrees = _time_current["sun_rot"]
	_sun.light_color = _time_current["sun_color"]
	_sun.light_energy = _time_current["sun_energy"]
	_sky_mat.sky_top_color = _time_current["sky_top"]
	_sky_mat.sky_horizon_color = _time_current["sky_horizon"]
	_sky_mat.ground_bottom_color = (_time_current["ground"] as Color).darkened(0.25)
	_sky_mat.ground_horizon_color = _time_current["sky_horizon"]
	_env.ambient_light_color = _time_current["ambient"]
	_env.ambient_light_energy = _time_current["ambient_energy"]
	_env.fog_light_color = _time_current["fog"]
	_env.fog_density = _time_current["fog_density"]
	for light in _world.get("lamp_lights", []):
		(light as OmniLight3D).light_energy = _time_current["lamp"]
	for m in _world.get("lamp_mats", []):
		(m as StandardMaterial3D).emission_energy_multiplier = _time_current["lamp_glow"]
	for m in _world.get("rune_mats", []):
		(m as StandardMaterial3D).emission_energy_multiplier = _time_current["rune"]
	for m in _world.get("window_mats", []):
		(m as StandardMaterial3D).emission_energy_multiplier = _time_current["window"]


func _tick_sim(delta: float) -> void:
	if _sim == null:
		return
	var me = _sim.player()
	me.pos = Vector2(_player.global_position.x, _player.global_position.z)
	_tick_acc += delta
	while _tick_acc >= SIM_TICK_SECONDS:
		_tick_acc -= SIM_TICK_SECONDS
		_engine.tick()
	_save_acc += delta
	if _save_acc >= 30.0:
		_save_acc = 0.0
		SaveManager.save(_sim)
	for e in _sim.events:
		_hud.set_message(e.message)
	_sim.events.clear()
	# Teks HUD, kronik, dan reputasi dibangun ulang maksimal 4x
	# per detik, bukan tiap frame. Konteks aksi tetap terasa responsif.
	_hud_acc += delta
	if _hud_acc < 0.25:
		return
	_hud_acc = 0.0
	var near = _engine.nearest_person(me.pos, 4.2)
	if not _shot_ctx:
		_update_hud_context(me, near)
		var accusation = _engine.dialogue.accusation_for(near,
			me.person_id) if near != null else {}
		_hud.set_dialogue_origin(String(accusation.get(
			"origin_kind", "")))
		_hud.set_festival_active(_engine.festival.active_near(me.pos))
		_hud.set_healer_near(near != null and near.heal_progress >= 2)
		_hud.set_follower_state("pengikut" if near != null
			and near.follows_id == me.person_id
			else "bisa-diajak" if near != null and near.follows_id < 0
			else "")
	var my_titles: Array[String] = []
	for t in _sim.titles:
		if int(t.get("person_id", -1)) == me.person_id:
			my_titles.append(String(t["title"]))
	_hud.set_player(me.display_name,
		", ".join(my_titles) if not my_titles.is_empty() else "pendatang",
		me.hunger, me.fatigue, me.health, me.wood, me.food,
		float(_sim.coal_by_village["A"]) + float(_sim.coal_by_village["B"]),
		_sim.temple_trust)
	var phase := "Pagi" if _sim.minute_of_day < 660 else \
		"Siang" if _sim.minute_of_day < 990 else \
		"Sore" if _sim.minute_of_day < 1170 else "Malam"
	var cm = int(_sim.minute_of_day) % 1440
	_hud.set_clock("Hari %d, %02d:%02d, %s, %s" % [_sim.day,
		cm / 60, cm % 60, phase, _sim.season()])
	_hud.set_fps(Engine.get_frames_per_second())
	var chronicle_lines: Array[String] = []
	for entry in _sim.chronicle:
		chronicle_lines.append("Hari %d    %s" % [entry["day"], entry["text"]])
	chronicle_lines.reverse()
	var gelar_text := "Belum ada gelar. Warga mengingat perbuatanmu, gelar datang dari reputasi faksi."
	if not my_titles.is_empty():
		gelar_text = "\n".join(my_titles.map(
			func(t: String) -> String: return "★  " + t))
	_hud.set_panel_texts("\n\n".join(chronicle_lines), gelar_text,
		_sim.reputation_text(me.person_id))
	_hud.set_debug_text("Pangan ladang %.0f  Ketegangan %s\nBara A %.0f%s B %.0f%s" % [
		_sim.field_food, "ya" if _sim.tension_food else "tidak",
		float(_sim.coal_by_village["A"]),
		"" if bool(_sim.workshop_by_village["A"]) else " (berhenti)",
		float(_sim.coal_by_village["B"]),
		"" if bool(_sim.workshop_by_village["B"]) else " (berhenti)"])


## Konteks UI dari entitas terdekat, fallback lahan kosong.
func _update_hud_context(me, near) -> void:
	if near != null:
		_hud.set_context_kind("warga", "%s · %s" % [near.display_name, near.job])
		return
	var creature_dist: float = me.pos.distance_to(_engine.creature_pos())
	var building = _sim.world.nearest(me.pos,
		["kuil", "bengkel", "rumah", "rumah-pemain", "ladang", "pasar", "sumur"],
		7.5)
	var building_dist := 999.0
	if building != null:
		building_dist = me.pos.distance_to(building.pos)
	if creature_dist <= 9.0 and creature_dist <= building_dist:
		_hud.set_context_kind("makhluk", "Makhluk Kuno")
	elif building != null:
		match building.kind:
			"kuil":
				_hud.set_context_kind("kuil", "Kuil Kepercayaan")
			"bengkel":
				_hud.set_context_kind("bengkel", "Bengkel Uap")
			"rumah", "rumah-pemain":
				_hud.set_context_kind("rumah", "Rumah")
			_:
				_hud.set_context_kind("kerja", building.kind.capitalize())
	else:
		_hud.set_context_kind("lahan", "Lahan Kosong")
	_sync_sun_to_sim()


func _sync_sun_to_sim() -> void:
	var hour: float = _sim.minute_of_day / 60.0
	var name := "pagi" if hour >= 6.0 and hour < 16.5 else \
		"senja" if hour >= 16.5 and hour < 19.5 else "malam"
	_time_target = TIME_PRESETS[name].duplicate()


func _on_game_action(action: String) -> void:
	var me = _sim.player()
	me.pos = Vector2(_player.global_position.x, _player.global_position.z)
	_hud.set_message(_engine.do_action(action))
	if action in ["tanah-naik", "tanah-turun"]:
		_builder.refresh_terrain()
	_sync_dynamic_structures()
	SaveManager.save(_sim)


## Collider struktur dinamis besar, pemain dan kamera tidak
## menembusnya. Kosong berarti jenis itu tidak dikenal.
static func dynamic_collider_spec(kind: String) -> Array:
	var sizes = {
		"pagar": [Vector3(0, 0.5, 0), Vector3(1.9, 1.0, 0.35)],
		"peti": [Vector3(0, 0.4, 0), Vector3(1.0, 0.8, 0.8)],
		"pohon-tanam": [Vector3(0, 0.8, 0), Vector3(0.5, 1.6, 0.5)],
		"rumah-pemain": [Vector3(0, 1.4, 0), Vector3(3.4, 2.8, 3.0)],
		"gudang": [Vector3(0, 1.2, 0), Vector3(3.6, 2.4, 3.0)],
		"menara": [Vector3(0, 2.2, 0), Vector3(2.0, 4.4, 2.0)],
		"tembok": [Vector3(0, 0.8, 0), Vector3(2.6, 1.6, 0.6)],
		"mesin": [Vector3(0, 1.1, 0), Vector3(2.6, 2.2, 2.0)],
		"tambang": [Vector3(0, 0.9, 0), Vector3(2.8, 1.8, 1.6)],
		"alat": [Vector3(0, 0.6, 0), Vector3(1.3, 1.2, 0.9)],
	}
	return sizes.get(kind, [])


## Gambar struktur sandbox dinamis dari record data. Record adalah
## sumber kebenaran, node hanya view.
func _sync_dynamic_structures() -> void:
	var seen: Dictionary = {}
	for b in _sim.world.buildings:
		if b.kind == "pohon" and b.condition <= 0.0:
			_builder.hide_tree_at(b.pos)
			continue
		if b.condition <= 0.0 and b.kind in ["rumah", "kuil", "bengkel",
				"pasar", "sumur"]:
			_builder.hide_structure_at(b.pos)
			continue
		if b.kind not in ["pagar", "peti", "pohon-tanam",
				"rumah-pemain", "alat", "gudang", "menara", "tembok", "mesin", "tambang"]:
			continue
		seen[b.building_id] = true
		if b.condition <= 0.0:
			if _dynamic_nodes.has(b.building_id):
				(_dynamic_nodes[b.building_id] as Node3D).queue_free()
				_dynamic_nodes.erase(b.building_id)
			continue
		if _dynamic_nodes.has(b.building_id):
			continue
		var node := Node3D.new()
		var gy = _world_data.height_at(b.pos.x, b.pos.y)
		node.position = Vector3(b.pos.x, gy, b.pos.y)
		add_child(node)
		if b.kind == "pagar":
			for sx in [-0.8, 0.0, 0.8]:
				Geo.box(node, Vector3(sx, 0.5, 0), Vector3(0.14, 1.0, 0.14),
					Color(0.40, 0.29, 0.19))
			Geo.box(node, Vector3(0, 0.72, 0), Vector3(1.9, 0.12, 0.1),
				Color(0.52, 0.38, 0.25))
			Geo.box(node, Vector3(0, 0.38, 0), Vector3(1.9, 0.12, 0.1),
				Color(0.52, 0.38, 0.25))
		elif b.kind == "peti":
			Geo.box(node, Vector3(0, 0.35, 0), Vector3(0.95, 0.7, 0.7),
				Color(0.58, 0.40, 0.24))
			Geo.box(node, Vector3(0, 0.76, 0), Vector3(1.02, 0.14, 0.76),
				Color(0.40, 0.29, 0.19))
		elif b.kind == "pohon-tanam":
			var grow = clampf(b.condition / 100.0, 0.25, 1.0)
			Geo.cyl(node, Vector3(0, 0.55 * grow, 0), 0.14, 1.1 * grow,
				Color(0.40, 0.29, 0.19), Vector3.ZERO, 7)
			Geo.cone(node, Vector3(0, (1.1 + 1.1 * grow), 0),
				0.95 * grow, 2.2 * grow, Color(0.26, 0.55, 0.30), 9)
		elif b.kind == "rumah-pemain":
			Geo.box(node, Vector3(0, 1.1, 0), Vector3(3.4, 2.2, 3.0),
				Color(0.93, 0.85, 0.70))
			Geo.prism(node, Vector3(0, 2.2, 0), Vector3(3.9, 1.5, 3.5),
				Color(0.58, 0.36, 0.24))
			Geo.box(node, Vector3(0, 0.75, 1.52), Vector3(0.8, 1.5, 0.08),
				Color(0.40, 0.29, 0.19))
		elif b.kind == "gudang":
			Geo.box(node, Vector3(0, 1.0, 0), Vector3(3.6, 2.0, 3.0),
				Color(0.72, 0.55, 0.36))
			Geo.prism(node, Vector3(0, 2.0, 0), Vector3(4.1, 1.4, 3.5),
				Color(0.45, 0.32, 0.22))
		elif b.kind == "menara":
			Geo.cyl(node, Vector3(0, 2.2, 0), 1.1, 4.4,
				Color(0.78, 0.74, 0.68), Vector3.ZERO, 10)
			Geo.cone(node, Vector3(0, 5.3, 0), 1.7, 1.8,
				Color(0.36, 0.42, 0.55), 10)
		elif b.kind == "tembok":
			Geo.box(node, Vector3(0, 0.8, 0), Vector3(2.6, 1.6, 0.5),
				Color(0.66, 0.62, 0.56))
		elif b.kind == "mesin":
			Geo.box(node, Vector3(0, 0.9, 0), Vector3(2.6, 1.8, 2.0),
				Color(0.34, 0.36, 0.40))
			Geo.cyl(node, Vector3(0.8, 2.4, 0), 0.32, 1.6,
				Color(0.55, 0.40, 0.26), Vector3.ZERO, 10)
			Geo.cyl(node, Vector3(-0.7, 1.0, 1.05), 0.75, 0.25,
				Color(0.78, 0.58, 0.28), Vector3(PI / 2, 0, 0), 14)
		elif b.kind == "tambang":
			Geo.box(node, Vector3(0, 0.8, 0), Vector3(2.8, 1.6, 0.4),
				Color(0.30, 0.24, 0.20))
			Geo.box(node, Vector3(-1.2, 0.9, 0), Vector3(0.3, 1.8, 0.5),
				Color(0.48, 0.36, 0.24))
			Geo.box(node, Vector3(1.2, 0.9, 0), Vector3(0.3, 1.8, 0.5),
				Color(0.48, 0.36, 0.24))
			Geo.box(node, Vector3(0, 0.35, 1.2), Vector3(1.2, 0.7, 0.9),
				Color(0.18, 0.18, 0.20))
		elif b.kind == "alat":
			Geo.box(node, Vector3(0, 0.45, 0), Vector3(1.3, 0.9, 0.9),
				Color(0.38, 0.40, 0.44))
			Geo.cyl(node, Vector3(0, 1.25, 0), 0.42, 0.7,
				Color(0.78, 0.58, 0.28), Vector3.ZERO, 12)
		var spec = dynamic_collider_spec(b.kind)
		if not spec.is_empty():
			Geo.collider_box(node, spec[0], spec[1])
		_dynamic_nodes[b.building_id] = node
	for bid in _dynamic_nodes.keys():
		if not seen.has(bid):
			(_dynamic_nodes[bid] as Node3D).queue_free()
			_dynamic_nodes.erase(bid)


func _on_debug_action(action: String) -> void:
	match action:
		"loncat":
			for i in 60:
				_engine.tick()
			_hud.set_message("Debug: waktu loncat 1 jam.")
		"tension":
			_hud.set_message(_engine.debug_force_tension())
		"kill":
			_hud.set_message(_engine.debug_kill_player())
		"revive":
			_hud.set_message(_engine.debug_revive_player())
		"save":
			var err := SaveManager.save(_sim)
			_hud.set_message("Debug: save %s." % ("berhasil" if err == OK else "gagal"))
	SaveManager.save(_sim)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _sim != null:
		SaveManager.save(_sim)
