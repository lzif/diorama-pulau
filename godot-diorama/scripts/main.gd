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
const SimPreview = preload("res://scripts/sim/sim_preview.gd")
const FxLayer = preload("res://scripts/fx_layer.gd")
const DynamicView = preload("res://scripts/dynamic_view.gd")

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
var _fx: Node3D
var _lock_kind := "lahan"
var _lock_person_id := -1
var _lock_building_id := -1
var _lock_label := "Lahan Kosong"
var _sheet_open := ""
var _greeter_id := -1
var _fresh_world := false
var _tap_pos := Vector2.ZERO
var _tap_time := 0

const TIME_PRESETS := {
	"pagi": {
		"sun_rot": Vector3(-52.0, -38.0, 0.0),
		"sun_color": Color(1.0, 0.94, 0.82), "sun_energy": 1.02,
		"sky_top": Color(0.36, 0.66, 0.94), "sky_horizon": Color(0.94, 0.88, 0.72),
		"ground": Color(0.45, 0.62, 0.50),
		"ambient": Color(0.72, 0.82, 0.92), "ambient_energy": 0.36,
		"fog": Color(0.88, 0.90, 0.82), "fog_density": 0.0007,
		"lamp": 0.0, "lamp_glow": 0.45, "rune": 1.6, "window": 0.3,
	},
	"senja": {
		"sun_rot": Vector3(-14.0, -112.0, 0.0),
		"sun_color": Color(1.0, 0.62, 0.38), "sun_energy": 1.05,
		"sky_top": Color(0.36, 0.42, 0.72), "sky_horizon": Color(0.99, 0.66, 0.42),
		"ground": Color(0.42, 0.36, 0.34),
		"ambient": Color(0.72, 0.58, 0.62), "ambient_energy": 0.30,
		"fog": Color(0.94, 0.66, 0.48), "fog_density": 0.0022,
		"lamp": 1.0, "lamp_glow": 2.6, "rune": 2.8, "window": 2.0,
	},
	"malam": {
		"sun_rot": Vector3(-38.0, 128.0, 0.0),
		"sun_color": Color(0.62, 0.72, 0.98), "sun_energy": 0.44,
		"sky_top": Color(0.04, 0.10, 0.26), "sky_horizon": Color(0.10, 0.30, 0.42),
		"ground": Color(0.08, 0.12, 0.16),
		"ambient": Color(0.40, 0.52, 0.74), "ambient_energy": 0.40,
		"fog": Color(0.13, 0.20, 0.36), "fog_density": 0.0028,
		"lamp": 1.8, "lamp_glow": 3.8, "rune": 4.0, "window": 3.0,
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

	_fresh_world = _load_status == "belum-ada"
	if _fresh_world:
		# Warga penyapa nyata dekat badan pemain sejak menit awal.
		var greeter = _engine.nearest_person(me.pos, 30.0)
		if greeter != null:
			_greeter_id = greeter.person_id
			greeter.pos = me.pos + Vector2(1.9, 0.7)
			greeter.target = greeter.pos
			greeter.path.clear()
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
	_hud.sheet_changed.connect(func(which: String) -> void:
		_sheet_open = which)
	_hud.guide_dismissed.connect(func() -> void:
		_sim.onboarding_stage = 99
		_hud.set_guide("")
		SaveManager.save(_sim))
	_fx = FxLayer.new()
	_fx.world_data = _world_data
	add_child(_fx)
	if _load_status == "versi-masa-depan":
		_hud.set_message("Save ini dari versi game lebih baru. Autosave dimatikan supaya save tidak tertimpa, perbarui game untuk melanjutkan.")
	elif _load_status == "rusak":
		_hud.set_message("Save lama rusak dan dikarantina, tidak dihapus. Dunia baru dimulai.")
	elif _load_status == "dari-backup":
		_hud.set_message("Save utama rusak, dunia dipulihkan dari backup.")
	elif _load_status == "belum-ada":
		_hud.set_message("Kamu yang bertudung teal. Warga di cincin cahaya menyapamu.")
		_camera_rig.set_preset("karakter")
	_sync_dynamic_structures()

	_time_current = TIME_PRESETS["pagi"].duplicate()
	_time_target = TIME_PRESETS["pagi"].duplicate()
	_sync_sun_to_sim()
	_time_current = _time_target.duplicate()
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
					var temple = _sim.world.find_kind("kuil", "A")
					if temple != null:
						_lock_kind = "kuil"
						_lock_building_id = temple.building_id
						_lock_label = labels[ctx]
					_hud._toggle_sheet("Lainnya")
		elif arg.begins_with("--time="):
			var preset := arg.trim_prefix("--time=")
			if TIME_PRESETS.has(preset):
				_sim.minute_of_day = {"pagi": 480.0, "senja": 1050.0,
					"malam": 1260.0}[preset]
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
		if _shot_frames == 20 and _shot_ctx:
			_hud._refresh_open_sheet()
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
		_creature.sim_radius = _engine.creature_radius()
		_creature.visible = _sim.creature_alive
	if _fx != null and _player != null:
		_fx.set_player_pos(_player.global_position)
		_update_marker_and_ghost()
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
		if e.kind == "weather" and e.at != Vector2.ZERO:
			_fx.spawn_lightning(e.at)
			_fx.spawn_float(e.at, "sambaran di sini",
				Color(0.80, 0.94, 1.0))
		elif e.at != Vector2.ZERO and e.kind in ["heal", "learn", "hit"]:
			_fx.spawn_ring(e.at, Color(0.45, 0.95, 0.85))
	_sim.events.clear()
	_sync_sun_to_sim()
	# Teks HUD, kronik, dan reputasi dibangun ulang maksimal 4x
	# per detik, bukan tiap frame. Konteks aksi tetap terasa responsif.
	_hud_acc += delta
	if _hud_acc < 0.25:
		return
	_hud_acc = 0.0
	if _shot_ctx:
		_hud.set_action_previews(SimPreview.all(_engine,
			_lock_person_id, _lock_building_id, _facing()))
	if not _shot_ctx:
		_update_hud_context(me)
		var locked = _sim.person_by_id(_lock_person_id) \
			if _lock_person_id > 0 else null
		var accusation = _engine.dialogue.accusation_for(locked,
			me.person_id) if locked != null else {}
		_hud.set_dialogue_origin(String(accusation.get("origin_kind", "")))
		_hud.set_festival_active(_engine.festival.active_near(me.pos))
		_hud.set_healer_near(locked != null and locked.heal_progress >= 2)
		_hud.set_follower_state("pengikut" if locked != null
			and locked.follows_id == me.person_id
			else "bisa-diajak" if locked != null and locked.follows_id < 0
			else "")
		_hud.set_action_previews(SimPreview.all(_engine,
			_lock_person_id, _lock_building_id, _facing()))
		_update_onboarding(me)
	var my_titles: Array[String] = []
	for t in _sim.titles:
		if int(t.get("person_id", -1)) == me.person_id:
			my_titles.append(String(t["title"]))
	var village = "A" if me.pos.distance_to(Geo.VILLAGE_A) \
		<= me.pos.distance_to(Geo.VILLAGE_B) else "B"
	_hud.set_player(me.display_name,
		", ".join(my_titles) if not my_titles.is_empty() else "",
		me.hunger, me.fatigue, me.health, me.wood, me.food,
		float(_sim.coal_by_village[village]),
		float(_sim.trust_by_village[village]), village)
	var minute = _sim.minute_of_day
	var phase := "Malam" if minute < 360.0 else \
		"Pagi" if minute < 660.0 else \
		"Siang" if minute < 990.0 else \
		"Sore" if minute < 1140.0 else \
		"Senja" if minute < 1200.0 else "Malam"
	var cm = int(minute) % 1440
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
	_hud.set_debug_text("Pangan ladang A %s B %s  Ketegangan %s\nBara A %.1f%s B %.1f%s\nPercaya A %.0f B %.0f  Daya ritual A %.0f B %.0f" % [
		str(snappedf(float(_sim.field_by_village["A"]), 0.1)).replace(".", ","),
		str(snappedf(float(_sim.field_by_village["B"]), 0.1)).replace(".", ","),
		"ya" if _sim.tension_food else "tidak",
		float(_sim.coal_by_village["A"]),
		"" if bool(_sim.workshop_by_village["A"]) else " (berhenti)",
		float(_sim.coal_by_village["B"]),
		"" if bool(_sim.workshop_by_village["B"]) else " (berhenti)",
		float(_sim.trust_by_village["A"]), float(_sim.trust_by_village["B"]),
		float(_sim.belief_by_village["A"]), float(_sim.belief_by_village["B"])])


func _facing() -> Vector2:
	if _player == null:
		return Vector2(0, 1)
	var yaw = _player._facing
	return Vector2(sin(yaw), cos(yaw))


## Konteks terkunci ke ID. Orang lewat tidak mengambil alih;
## kunci lepas hanya bila sasaran pergi jauh, mati, hancur,
## atau pemain mengetuk badan lain.
func _update_hud_context(me) -> void:
	if _sheet_open != "":
		return
	if _lock_still_valid(me):
		_hud.set_context_kind(_lock_kind, _lock_label)
		return
	_lock_person_id = -1
	_lock_building_id = -1
	var near = _engine.nearest_person(me.pos, 4.2)
	if near != null:
		_lock_kind = "warga"
		_lock_person_id = near.person_id
		_lock_label = "%s · %s" % [near.display_name, near.job]
		_hud.set_context_kind(_lock_kind, _lock_label)
		return
	var building = _sim.world.nearest(me.pos,
		["kuil", "bengkel", "rumah", "rumah-pemain", "ladang", "pasar", "sumur"],
		7.5)
	var creature_dist = me.pos.distance_to(_engine.creature_pos())
	var building_dist = me.pos.distance_to(building.pos) \
		if building != null else 999.0
	if _sim.creature_alive and creature_dist <= 9.0 \
			and creature_dist <= building_dist:
		_lock_kind = "makhluk"
		_lock_label = "Makhluk Kuno"
	elif building != null:
		_lock_building_id = building.building_id
		match building.kind:
			"kuil":
				_lock_kind = "kuil"
				_lock_label = "Kuil Kepercayaan desa " + building.village
			"bengkel":
				_lock_kind = "bengkel"
				_lock_label = "Bengkel Uap desa " + building.village
			"rumah", "rumah-pemain":
				_lock_kind = "rumah"
				_lock_label = SimPreview.kind_name(building.kind) \
					+ " desa " + building.village
			_:
				_lock_kind = "kerja"
				_lock_label = SimPreview.kind_name(building.kind) \
					+ " desa " + building.village
	else:
		_lock_kind = "lahan"
		_lock_label = "Lahan Kosong"
	_hud.set_context_kind(_lock_kind, _lock_label)


func _lock_still_valid(me) -> bool:
	if _lock_person_id > 0:
		var p = _sim.person_by_id(_lock_person_id)
		return p != null and p.alive \
			and me.pos.distance_to(p.pos) <= 6.5
	if _lock_building_id > 0:
		var b = _sim.building_by_id(_lock_building_id)
		return b != null and b.condition > 0.0 \
			and me.pos.distance_to(b.pos) - b.radius <= 9.5
	if _lock_kind == "makhluk":
		return _sim.creature_alive \
			and me.pos.distance_to(_engine.creature_pos()) <= 13.0
	if _lock_kind == "lahan":
		# Lahan lepas begitu ada sasaran nyata cukup dekat.
		return _engine.nearest_person(me.pos, 4.2) == null \
			and _sim.world.nearest(me.pos,
				["kuil", "bengkel", "rumah", "rumah-pemain",
				"ladang", "pasar", "sumur"], 7.5) == null
	return false


## Penanda sasaran dan bayangan bangun mengikuti kunci aktif.
func _update_marker_and_ghost() -> void:
	if _sim == null or _shot_ctx:
		return
	var me = _sim.player()
	if _lock_person_id > 0:
		var p = _sim.person_by_id(_lock_person_id)
		if p != null:
			_fx.set_marker(p.pos, 0.62, Color(0.35, 0.95, 0.88))
	elif _lock_building_id > 0:
		var b = _sim.building_by_id(_lock_building_id)
		if b != null:
			_fx.set_marker(b.pos, b.radius + 0.35,
				Color(1.0, 0.78, 0.38), 0.0)
	elif _lock_kind == "makhluk" and _sim.creature_alive:
		_fx.set_marker(_engine.creature_pos(), 3.4,
			Color(0.98, 0.62, 0.30), 0.0)
	else:
		_fx.hide_marker()
	if _sheet_open == "Bangun" or _lock_kind == "lahan":
		var kind = "peti" if _sheet_open == "Bangun" else "pohon"
		var spot = _engine.sandbox.build_spot(me, _facing())
		_fx.set_ghost(spot, _engine.sandbox.build_radius(kind),
			_engine.sandbox.build_blocker(kind, spot) == "")
	else:
		_fx.hide_ghost()


## Sapaan awal: warga nyata, upah pertama, makan, calon tidur.
## Diabaikan atau lewat tengah hari pertama berarti selesai.
func _update_onboarding(me) -> void:
	var stage = _sim.onboarding_stage
	if stage >= 99:
		_hud.set_guide("")
		_hud.set_primary_override("")
		return
	if _sim.day > 1 or _sim.minute_of_day > 720.0:
		_sim.onboarding_stage = 99
		_hud.set_guide("")
		_hud.set_primary_override("")
		return
	var greeter = _sim.person_by_id(_greeter_id)
	var gname = greeter.display_name if greeter != null else "warga desa"
	match stage:
		0:
			_hud.set_guide("%s menyapamu di cincin teal. Kamu yang bertudung teal. Tap Bicara, lalu Bantu Kerja buat upah pangan." % gname)
			_hud.set_primary_override("")
		1:
			_hud.set_guide("Bantu Kerja di dekat %s atau sumur. Tombolnya menulis upah sebelum kamu tap." % gname)
			_hud.set_primary_override("")
		2:
			if me.food > 0:
				_hud.set_guide("Upah di tasmu. Tap Makan sekarang, lapar turun 55.")
				_hud.set_primary_override("makan")
			else:
				_hud.set_guide("Lumbung lagi tipis. Bantu di ladang atau pasar, upahnya tertulis di tombol Bantu Kerja.")
				_hud.set_primary_override("")
		3:
			var bed = _sim.world.nearest(me.pos,
				["rumah", "kuil", "rumah-pemain"], 40.0)
			var where = "rumah terdekat" if bed == null else \
				"%s desa %s di cincin emas" % [
					SimPreview.kind_name(bed.kind), bed.village]
			if bed != null and _sheet_open == "":
				_lock_kind = "rumah" if bed.kind != "kuil" else "kuil"
				_lock_building_id = bed.building_id
				_lock_person_id = -1
				_lock_label = SimPreview.kind_name(bed.kind) \
					+ " desa " + bed.village
				_hud.set_context_kind(_lock_kind, _lock_label)
			_hud.set_guide("Calon tempat tidurmu %s. Dekati lalu tap Tidur, jam bangun dan bayarannya tertulis dulu." % where)
			_hud.set_primary_override("")


## Satu jam untuk HUD dan matahari, diblend antar preset.
func _sync_sun_to_sim() -> void:
	if _sim == null:
		return
	var hour: float = _sim.minute_of_day / 60.0
	var keys = [[0.0, "malam"], [5.5, "malam"], [7.0, "pagi"],
		[16.0, "pagi"], [17.5, "senja"], [19.0, "senja"],
		[20.5, "malam"], [24.0, "malam"]]
	for i in keys.size() - 1:
		if hour >= keys[i][0] and hour <= keys[i + 1][0]:
			var t = (hour - keys[i][0]) / maxf(keys[i + 1][0] - keys[i][0], 0.01)
			_time_target = _blend_presets(
				TIME_PRESETS[keys[i][1]], TIME_PRESETS[keys[i + 1][1]], t)
			return


func _blend_presets(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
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


func _on_game_action(action: String) -> void:
	var me = _sim.player()
	me.pos = Vector2(_player.global_position.x, _player.global_position.z)
	var before_food = me.food
	var msg = _engine.do_action(action, _lock_person_id,
		_lock_building_id, _facing())
	_hud.set_message(msg)
	var result = _engine.last_result
	if bool(result.get("ok", false)):
		var at: Vector2 = result.get("at", me.pos)
		_fx.spawn_ring(at, Color(0.45, 0.95, 0.85))
		_fx.spawn_float(at, String(result.get("float_text", "")),
			Color(1.0, 0.92, 0.72))
		if action in ["beri-makanan", "beri-kayu", "rayu"] \
				and _lock_person_id > 0:
			var p = _sim.person_by_id(_lock_person_id)
			if p != null:
				_fx.spawn_transfer(me.pos, p.pos)
		if action in ["ambil-makanan", "ambil-kayu", "minta-bekal"] \
				and _lock_person_id > 0:
			var p2 = _sim.person_by_id(_lock_person_id)
			if p2 != null:
				_fx.spawn_transfer(p2.pos, me.pos)
		_advance_onboarding(action, me, before_food)
	if action in ["tanah-naik", "tanah-turun"] \
			and bool(result.get("ok", false)):
		_builder.refresh_terrain()
	_sync_dynamic_structures()
	SaveManager.save(_sim)


func _advance_onboarding(action: String, me, before_food: int) -> void:
	match _sim.onboarding_stage:
		0:
			if action == "bicara":
				_sim.onboarding_stage = 1
		1:
			if action == "bantu":
				_sim.onboarding_stage = 2
		2:
			if action == "makan":
				_sim.onboarding_stage = 3
			elif action == "bantu" and me.food > before_food:
				pass
		3:
			if action == "tidur":
				_sim.onboarding_stage = 99
				_hud.set_guide("")


static func dynamic_collider_spec(kind: String) -> Array:
	return DynamicView.collider_spec(kind)


## Sinkron view struktur dari record. Sembunyi statis terikat
## building_id dan idempoten: tetangga tidak ikut hilang.
func _sync_dynamic_structures() -> void:
	var seen: Dictionary = {}
	for b in _sim.world.buildings:
		if b.kind == "pohon" and b.condition <= 0.0:
			_builder.hide_tree_at(b.pos)
			continue
		if b.condition <= 0.0 and b.kind in ["rumah", "kuil", "bengkel",
				"pasar", "sumur"]:
			_builder.hide_structure_by_id(b.building_id, b.pos)
			continue
		if b.kind not in ["pagar", "peti", "pohon-tanam",
				"rumah-pemain", "alat", "gudang", "menara", "tembok",
				"mesin", "tambang"]:
			continue
		seen[b.building_id] = true
		if b.condition <= 0.0:
			if _dynamic_nodes.has(b.building_id):
				(_dynamic_nodes[b.building_id] as Node3D).queue_free()
				_dynamic_nodes.erase(b.building_id)
			continue
		if _dynamic_nodes.has(b.building_id):
			var node = _dynamic_nodes[b.building_id] as Node3D
			node.position.y = _world_data.height_at(b.pos.x, b.pos.y)
			continue
		var node = DynamicView.build_node(b.kind, b.condition)
		node.position = Vector3(b.pos.x,
			_world_data.height_at(b.pos.x, b.pos.y), b.pos.y)
		add_child(node)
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


## Tap badan memilih warga di kerumunan. Seret tetap orbit
## kamera, tap yang bergerak jauh tidak memilih siapa pun.
func _unhandled_input(event: InputEvent) -> void:
	var pos := Vector2.ZERO
	var pressed := false
	var released := false
	if event is InputEventScreenTouch:
		pos = event.position
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventMouseButton \
			and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
		pressed = event.pressed
		released = not event.pressed
	else:
		return
	if pressed:
		_tap_pos = pos
		_tap_time = Time.get_ticks_msec()
	elif released and Time.get_ticks_msec() - _tap_time < 300 \
			and pos.distance_to(_tap_pos) < 28.0:
		_tap_select(pos)


func _tap_select(screen_pos: Vector2) -> void:
	if _sim == null or _camera_rig == null or _sheet_open != "":
		return
	var cam = _camera_rig._camera as Camera3D
	if cam == null:
		return
	var me = _sim.player()
	var best = null
	var best_d = 80.0
	for person in _sim.persons:
		if person.person_id == me.person_id or not person.alive:
			continue
		if me.pos.distance_to(person.pos) > 8.0:
			continue
		var world_pos = Vector3(person.pos.x,
			_world_data.height_at(person.pos.x, person.pos.y) + 1.1,
			person.pos.y)
		if cam.is_position_behind(world_pos):
			continue
		var d = cam.unproject_position(world_pos).distance_to(screen_pos)
		if d < best_d:
			best_d = d
			best = person
	if best != null:
		_lock_kind = "warga"
		_lock_person_id = best.person_id
		_lock_building_id = -1
		_lock_label = "%s · %s" % [best.display_name, best.job]
		_hud.set_context_kind(_lock_kind, _lock_label)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _sim != null:
		SaveManager.save(_sim)
