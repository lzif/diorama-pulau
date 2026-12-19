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
const ShotMode = preload("res://scripts/shot_mode.gd")
const WorkAction = preload("res://scripts/work_action.gd")
const AmbientAudio = preload("res://scripts/ambient_audio.gd")
const WorldSync = preload("res://scripts/world_sync.gd")
const WorldPick = preload("res://scripts/world_pick.gd")
const SimResolve = preload("res://scripts/sim/sim_resolve.gd")

## Satu tick sim = 1 menit game, dipanggil tiap 0,5 detik nyata.
## Hari game 1440 menit = 720 detik = 12 menit nyata, sesuai plan.
const SIM_TICK_SECONDS := 0.5

var _player: CharacterBody3D
var _camera_rig: Node3D
var _hud: CanvasLayer
const Daylight = preload("res://scripts/daylight.gd")
var _light := Daylight.new()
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
var _lock_label := "Lahan"
var _sheet_open := ""
var _panel_open := false
var _npc_nodes: Dictionary = {}
var _last_previews: Dictionary = {}
var _preview_actor_id := -1
var _fresh_world := false
const MOUSE_POINTER := -2
var _tap_pointer := -1
var _tap_pos := Vector2.ZERO
var _tap_time := 0
var _tap_target: Dictionary = {}
var _stick_target: Dictionary = {}
var _work: Node3D = null
var _ambient: Node = null
var _shot_work_hold := false
var _guide_snoozed := false
var _ghost_build_kind := ""
var _sapa_done := false
var _prune_day := -1
var _homes_minute := -1

const TIME_PRESETS := Daylight.PRESETS


func _ready() -> void:
	_light.setup(self)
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
		# ID-nya disimpan di state supaya resume onboarding
		# menyapa orang yang sama, bukan warga acak.
		var greeter = _engine.nearest_person(me.pos, 30.0)
		if greeter != null:
			_sim.greeter_person_id = greeter.person_id
			greeter.pos = me.pos + Vector2(1.9, 0.7)
			greeter.target = greeter.pos
			greeter.path.clear()
	elif _sim.onboarding_stage < 99:
		var saved_greeter = _sim.person_by_id(_sim.greeter_person_id)
		if saved_greeter == null or not saved_greeter.alive:
			var replacement = _engine.nearest_person(me.pos, 30.0)
			if replacement != null:
				_sim.greeter_person_id = replacement.person_id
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
	# Dari sisi sumur, lapak tidak menutup penyapa di dunia baru.
	_camera_rig.yaw = -0.72
	_camera_rig.set_preset("karakter")

	_hud = HudScript.new()
	add_child(_hud)
	_hud.camera_preset.connect(func(mode: String) -> void:
		_camera_rig.set_preset(mode))
	_hud.time_preset.connect(_set_time_preset)
	_hud.game_action.connect(_on_hud_action)
	_hud.multitouch_started.connect(_clear_tap)
	# Tap singkat di luar cakram analog juga bisa memilih figur.
	# Seret tetap langsung menggerakkan badan seperti biasa.
	_hud.stick_candidate.connect(func(pos: Vector2) -> void:
		_stick_target = WorldPick.at(self, pos))
	_hud.stick_tapped.connect(func(pos: Vector2) -> void:
		if not _stick_target.is_empty():
			_tap_select(pos, _stick_target)
		_stick_target = {})
	_hud.debug_action.connect(_on_debug_action)
	_hud.panel_requested.connect(_on_panel_requested)
	_hud.sheet_changed.connect(func(which: String) -> void:
		_sheet_open = which
		_ghost_build_kind = ""
		_engine.sandbox.has_spot_override = false
		_camera_rig.ghost_drag = which == "Bangun"
		if which == "Bangun":
			_hud.set_dewa(false)
			_hud.set_build_stock(_sim.player().wood)
			_refresh_lock_context(_sim.player())
			_camera_rig.frame_build(_facing())
		_sync_modal())
	_hud.panel_changed.connect(func(open: bool) -> void:
		_panel_open = open
		_sync_modal())
	_ambient = AmbientAudio.new()
	add_child(_ambient)
	_hud.set_muted_label(_ambient.muted)
	_hud.mute_changed.connect(func(m: bool) -> void:
		_ambient.set_muted(m))
	_hud.sensitivity_changed.connect(func(v: float) -> void:
		_camera_rig.sensitivity = v)
	_camera_rig.sensitivity = _hud.SENS[_hud.cam_sens_idx]
	_ambient.set_muted(_hud._muted)
	_hud.guide_dismissed.connect(func() -> void:
		# Abaikan hanya menidurkan panduan sesi ini. Milestone
		# yang belum selesai tetap ditunjuk saat aplikasi dibuka
		# lagi, tanpa schema baru.
		_guide_snoozed = true
		_hud.set_guide("")
		_hud.set_primary_override(""))
	_hud.build_kind_hover.connect(func(kind: String) -> void:
		_ghost_build_kind = kind)
	_fx = FxLayer.new()
	_fx.world_data = _world_data
	add_child(_fx)
	_work = WorkAction.new()
	add_child(_work)
	_work.hit.connect(func(at: Vector2) -> void:
		_fx.impact(at, _work.cfg.get("target_kind","") in ["pohon","pohon-tanam"]))
	if _load_status == "versi-masa-depan":
		_hud.set_message("Save ini dari versi game lebih baru. Autosave dimatikan supaya save tidak tertimpa, perbarui game untuk melanjutkan.")
	elif _load_status == "rusak":
		_hud.set_message("Save lama rusak dan dikarantina, tidak dihapus. Dunia baru dimulai.")
	elif _load_status == "dari-backup":
		_hud.set_message("Save utama rusak, dunia dipulihkan dari backup.")
	_sync_dynamic_structures()
	if _fresh_world:
		SaveManager.save(_sim)

	_time_current = TIME_PRESETS["pagi"].duplicate()
	_time_target = TIME_PRESETS["pagi"].duplicate()
	_sync_sun_to_sim()
	_time_current = _time_target.duplicate()
	_apply_time()
	_setup_screenshot_mode()


func _setup_screenshot_mode() -> void:
	var result = ShotMode.setup(self)
	_shot_mode = String(result[0])
	_shot_out = String(result[1])
	_shot_ctx = bool(result[2])
	# Shot dapat langsung membuka lembar sebelum kamera punya
	# frame pertama untuk mencapai posisi yang diminta.
	if _shot_mode != "":
		_camera_rig.set_process(true)


func _modal_open() -> bool:
	# Bangun hidup: joystick, kamera, NPC dan sim tetap jalan.
	return _panel_open or (_sheet_open != "" and _sheet_open != "Bangun")


func _sync_modal() -> void:
	var paused := _modal_open()
	_player.set_physics_process(not paused)
	_camera_rig.set_process_unhandled_input(not paused)
	_camera_rig.set_process(not paused)
	_creature.set_process(not paused)
	for npc in _npc_nodes.values():
		npc.set_process(not paused)
	_hud_acc = 1.0
	_camera_rig.clear_frame()
	if not paused:
		return
	_camera_rig.frame_sheet(WorldPick.focus_point(self))
	_clear_tap()
	_camera_rig.cancel_gesture()
	_player.joystick_vector = Vector2.ZERO
	_cancel_work("Batal, tidak ada biaya.")
	var me = _sim.player()
	me.pos = Vector2(_player.global_position.x, _player.global_position.z)
	if _panel_open:
		_update_status(me)
	else:
		# Saat masuk lembar, bekukan biaya dan titik bangun persis
		# dari posisi dan arah badan terbaru. ID sasaran tetap.
		_hud.set_build_stock(me.wood)
		_refresh_lock_context(me)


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
		_npc_nodes[p.person_id] = npc


func _set_time_preset(name: String) -> void:
	if TIME_PRESETS.has(name):
		_time_target = TIME_PRESETS[name].duplicate()
		_sim.minute_of_day = {"pagi": 480.0, "senja": 1050.0,
			"malam": 1260.0}[name]
		_update_status(_sim.player())


func _save_shot() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_shot_out)
	print("SCREENSHOT SAVED: ", _shot_out)
	get_tree().quit()


func _process(delta: float) -> void:
	_elapsed += delta
	if _shot_mode != "" and _shot_out != "":
		_shot_frames += 1
		if _shot_frames == 7 and _shot_ctx:
			_hud._refresh_open_sheet()
		if _shot_frames == 14:
			_save_shot()
	if _player != null and _hud != null and _camera_rig != null:
		_player.joystick_vector = Vector2.ZERO if _modal_open() \
			else _hud.joystick_vector
		_player.camera_yaw = _camera_rig.yaw
		_camera_rig.joystick_active = not _modal_open() and _hud.joystick_active()
		_camera_rig.joystick_pos = _hud.joystick_pos
		if _tap_pointer != -1 and (_hud.joystick_active() or _hud.action_held()
				or Time.get_ticks_msec() - _tap_time >= 300):
			_clear_tap()
	if not _modal_open() and _player != null and _player.fall_impact > 0.0:
		var fall_msg = _engine.hazard_fall(_player.fall_impact)
		if fall_msg != "":
			_hud.set_message(fall_msg, 2)
		_player.fall_impact = 0.0
	if _sim != null and _player != null \
			and _sim.player_person_id != _known_player_id:
		# G1: kerja wajah lama batal sebelum badan baru mewarisinya.
		_clear_tap()
		_stick_target = {}
		_cancel_work("Batal, tidak ada biaya.")
		_known_player_id = WorldSync.sync_identity(self, _sim,
			_known_player_id, _npc_nodes, _player, _world_data,
			NpcScript)
		WorldSync.prune_npcs(_sim, _npc_nodes)
		SaveManager.save(_sim)
	if _sim != null and _sim.day != _prune_day:
		_prune_day = _sim.day
		WorldSync.prune_npcs(_sim, _npc_nodes)
	_update_work(delta)
	_tick_sim(delta)
	for crystal in _world.get("crystals", []):
		var c := crystal as Node3D
		c.rotation.y += delta * 0.9
		c.position.y = 3.1 + sin(_elapsed * 1.7 + c.global_position.x) * 0.16
	WorldSync.sync_machines(_world, _sim, delta)
	WorldSync.sync_stalls(_world, _sim)
	if int(_sim.minute_of_day) != _homes_minute:
		_homes_minute = int(_sim.minute_of_day)
		WorldSync.sync_homes(_world, _sim)
	_maybe_sapa()
	WorldSync.drive_engines(_dynamic_nodes, _sim, delta)
	if _creature != null:
		_creature.sim_minute = _sim.minute_of_day
		_creature.sim_radius = _engine.creature_radius()
		_creature.visible = _sim.creature_alive
	if _ambient != null and _player != null and _sim != null:
		_ambient.update_from_sim(_sim, Vector2(_player.global_position.x, _player.global_position.z))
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
	_light.apply(_time_current, _world, _camera_rig.zoom_t, _elapsed)


func _tick_sim(delta: float) -> void:
	if _sim == null:
		return
	var me = _sim.player()
	me.pos = Vector2(_player.global_position.x, _player.global_position.z)
	# Simpan sisa pecahan tick saat jeda, tanpa mengejar durasi
	# selama pemain membaca lembar atau menjelajahi menu.
	if not _modal_open():
		# Delta besar sesudah hitch/resume tidak boleh menjalankan
		# ratusan tick sinkron dalam satu frame, itu ANR di HP.
		_tick_acc = minf(_tick_acc + delta, SIM_TICK_SECONDS * 4.0)
		while _tick_acc >= SIM_TICK_SECONDS:
			_tick_acc -= SIM_TICK_SECONDS
			_engine.tick()
	_save_acc += delta
	if _save_acc >= 30.0:
		_save_acc = 0.0
		SaveManager.save(_sim)
	for e in _sim.events:
		if e.kind == "jatah":
			_play_jatah_fx(e)
		var priority = 2 if e.kind in ["hazard", "death", "hit"] else \
			1 if e.kind in ["title", "festival", "succession",
				"tension", "weather"] else 0
		if not e.message.begins_with("Debug: "):
			_hud.set_message(e.message, priority)
		if e.kind == "weather" and e.at != Vector2.ZERO:
			if e.variant == "hujan":
				_fx.spawn_rain(e.at)
				_fx.spawn_float(e.at, "hujan di sini",
					Color(0.62, 0.86, 1.0))
			else:
				_fx.spawn_lightning(e.at)
				_fx.spawn_float(e.at, "sambaran di sini",
					Color(0.80, 0.94, 1.0))
		elif e.at != Vector2.ZERO and e.kind in ["heal", "learn", "hit"]:
			_fx.spawn_ring(e.at, Color(0.45, 0.95, 0.85))
	_sim.events.clear()
	_sync_sun_to_sim()
	# Jangan menukar nama, target atau biaya di tengah sentuhan.
	_hud_acc += delta
	if _hud_acc < 0.25 or _modal_open() or _hud.action_held() \
			or _tap_pointer != -1:
		return
	_hud_acc = 0.0
	if not _shot_ctx:
		_update_hud_context(me)
	_refresh_lock_context(me)
	if _sheet_open == "Bangun":
		_hud.set_build_stock(me.wood)
		_hud._refresh_open_sheet()
	if not _shot_ctx:
		_update_onboarding(me)
	_hud.set_condition(me.hunger, me.fatigue, me.health)
	_update_status(me)


func _my_titles(me) -> Array[String]:
	var my_titles: Array[String] = []
	for t in _sim.titles:
		if int(t.get("person_id", -1)) == me.person_id:
			my_titles.append(String(t["title"]))
	return my_titles


func _update_status(me) -> void:
	var village = "A" if me.pos.distance_to(Geo.VILLAGE_A) \
		<= me.pos.distance_to(Geo.VILLAGE_B) else "B"
	_hud.set_player(me.display_name, ", ".join(_my_titles(me)),
		me.hunger, me.fatigue, me.health, me.wood, me.food,
		float(_sim.coal_by_village[village]),
		float(_sim.trust_by_village[village]), village, float(_sim.field_by_village[village]))
	var minute = _sim.minute_of_day
	var phase := "Malam" if minute < 360.0 else \
		"Pagi" if minute < 660.0 else \
		"Siang" if minute < 990.0 else \
		"Sore" if minute < 1140.0 else \
		"Senja" if minute < 1200.0 else "Malam"
	var cm = int(minute) % 1440
	_hud.set_clock("Hari %d, %02d:%02d, %s, %s" % [_sim.day,
		cm / 60, cm % 60, phase, _sim.season()])


## Halaman buku dibangun hanya ketika diminta. Membaca gelar
## atau angka debug tidak perlu menyusun seluruh kronik.
func _on_panel_requested(tab: String) -> void:
	match tab:
		"Kronik":
			var lines: Array[String] = []
			var last_day := -1
			for i in range(_sim.chronicle.size() - 1, -1, -1):
				var entry: Dictionary = _sim.chronicle[i]
				if last_day != int(entry.day):
					last_day = int(entry.day)
					lines.append("Hari %d" % last_day)
				lines.append(entry.text)
			_hud.set_panel_texts("\n\n".join(lines) if not lines.is_empty()
				else "Belum ada catatan. Perbuatanmu di pulau akan tertulis di sini.", "", "")
		"Gelar":
			var titles := _my_titles(_sim.player())
			var text := "Belum ada gelar. Warga mengingat perbuatanmu, gelar datang dari reputasi faksi."
			if not titles.is_empty():
				text = "★  " + "\n★  ".join(titles)
			_hud.set_panel_texts("", text, "")
		"Faksi":
			_hud.set_panel_texts("", "", _sim.reputation_text(_sim.player_person_id))
		"Debug":
			_update_debug_text()


func _update_debug_text() -> void:
	_hud.set_fps(Engine.get_frames_per_second())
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


## Penyapa mengangkat telapak sekali saat kamera karakter
## mendekat di dunia baru. Sekali saja, tanpa menahan pemain.
func _maybe_sapa() -> void:
	if _sapa_done or not _fresh_world or _sim == null or _modal_open():
		return
	if _camera_rig == null or _camera_rig.zoom_t < 0.55:
		return
	var greeter = _sim.person_by_id(_sim.greeter_person_id)
	var me = _sim.player()
	if greeter == null or me == null or not greeter.alive:
		_sapa_done = true
		return
	if me.pos.distance_to(greeter.pos) > 8.0 or _elapsed > 25.0:
		_sapa_done = true
		return
	var node = _npc_nodes.get(greeter.person_id, null)
	if node != null and is_instance_valid(node):
		node.play_gesture("sapa", 0.9)
		_sapa_done = true


## Mangkuk jatah terbang dari penjaga ke penerima hanya saat
## kejadian masih menit ini dan dekat pemain. Lompatan waktu
## lewat aksi melewatkan FX lama, hasil sim tetap utuh.
func _play_jatah_fx(e) -> void:
	if int(_sim.minute_of_day) != 765:
		return
	var rec: Dictionary = _sim.lunch_by_village.get(e.variant, {})
	if int(rec.get("day", -1)) != _sim.day:
		return
	if int(rec.get("recipient_id", -1)) != e.person_id:
		return
	var me = _sim.player()
	var recipient = _sim.person_by_id(e.person_id)
	var keeper = _sim.person_by_id(int(rec.get("keeper_id", -1)))
	if me == null or recipient == null or keeper == null:
		return
	if me.pos.distance_to(recipient.pos) > 16.0:
		return
	var from_pos = keeper.pos
	var to_pos = recipient.pos
	var keeper_node = _npc_nodes.get(keeper.person_id, null)
	if keeper_node != null and is_instance_valid(keeper_node):
		var gp = (keeper_node as Node3D).global_position
		from_pos = Vector2(gp.x, gp.z)
		keeper_node.play_gesture("ulur", 1.1)
	var recip_node = _npc_nodes.get(recipient.person_id, null)
	if recip_node != null and is_instance_valid(recip_node):
		var gp2 = (recip_node as Node3D).global_position
		to_pos = Vector2(gp2.x, gp2.z)
		recip_node.play_gesture("terima", 1.9)
	_fx.spawn_transfer(from_pos, to_pos, true)
	if bool(rec.get("favor", false)):
		var skipped = _sim.person_by_id(
			int(rec.get("skipped_id", -1)))
		if skipped != null and skipped.alive \
				and skipped.village == e.variant:
			var snode = _npc_nodes.get(skipped.person_id, null)
			if snode != null and is_instance_valid(snode):
				snode.play_gesture("disalip", 1.4)
	if _ambient != null:
		get_tree().create_timer(0.9).timeout.connect(
			_ambient.play_knock)


## Segarkan semua yang terikat ID terkunci sekarang juga:
## asal tuduhan, pengikut, perawat, pesta, dan preview aksi.
## Dipakai siklus HUD 4 Hz dan tap warga, supaya tombol yang
## ditekan pada frame yang sama tidak memakai sasaran lama.
func _refresh_lock_context(me) -> void:
	if _hud == null or _engine == null or me == null:
		return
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
	_preview_actor_id = me.person_id
	_last_previews = SimPreview.all(_engine,
		_lock_person_id, _lock_building_id, _facing())
	if _lock_kind == "pasar":
		# Baca lumbung lapak yang dipilih, termasuk saat dilihat dari jauh.
		# Tampilkan satuan utuh agar stok 36,99 tidak menjanjikan 37.
		var village: String = _last_previews["jual-pangan"].village
		if _sim.field_by_village.has(village):
			_hud.market_stock = "Desa   %d pangan · %d kayu\nTas      %d pangan · %d kayu" % [
				floori(_sim.field_by_village[village]), floori(_sim.wood_by_village[village]),
				me.food, me.wood]
		else:
			_hud.market_stock = ""
	_hud.set_action_previews(_last_previews)


func _facing() -> Vector2:
	if _player == null:
		return Vector2(0, 1)
	var yaw = _player._facing
	return Vector2(sin(yaw), cos(yaw))


## Kunci dipakai bersama oleh cincin, nama dan resolver.
func _lock_person(person) -> void:
	_lock_kind = "warga"
	_lock_person_id = person.person_id
	_lock_building_id = -1
	_lock_label = "%s · %s" % [person.display_name, person.job]


func _lock_building(building) -> void:
	_lock_person_id = -1
	_lock_building_id = building.building_id
	match building.kind:
		"kuil", "bengkel", "sumur", "pasar":
			_lock_kind = building.kind
		"rumah", "rumah-pemain":
			_lock_kind = "rumah"
		"ladang":
			_lock_kind = "kerja"
		_:
			_lock_kind = "struktur"
	_lock_label = _engine.resolver.building_name(building)
	if building.kind != "pohon":
		_lock_label += " · Desa " + building.village


func _lock_place(kind: String) -> void:
	_lock_person_id = -1
	_lock_building_id = -1
	_lock_kind = kind
	_lock_label = "Makhluk Kuno" if kind == "makhluk" else "Lahan"


## Auto-lock dekat badan dengan sedikit kelonggaran saat menjauh.
## Setelah pemain mengetuk, ID bertahan selama sasaran masih ada
## dan dekat. Lahan tidak menghalangi makhluk yang melintas.
func _update_hud_context(me) -> void:
	if _modal_open() or _hud.action_held() or _tap_pointer != -1:
		return
	if _lock_still_valid(me):
		# Pekerjaan dan kepemilikan bisa berubah tanpa mengganti ID.
		if _lock_person_id > 0:
			_lock_person(_sim.person_by_id(_lock_person_id))
		elif _lock_building_id > 0:
			_lock_building(_sim.building_by_id(_lock_building_id))
	else:
		var near = _engine.nearest_person(me.pos, SimResolve.PERSON_DIST)
		if near != null:
			_lock_person(near)
		else:
			var building = _sim.world.nearest(me.pos,
				SimResolve.DESTROY_KINDS, SimResolve.WORK_EDGE)
			var edge = me.pos.distance_to(building.pos) - building.radius \
				if building != null else INF
			var dist = me.pos.distance_to(_engine.creature_pos())
			if _sim.creature_alive and dist <= SimResolve.CREATURE_DIST \
					and dist <= edge:
				_lock_place("makhluk")
			elif building != null:
				_lock_building(building)
			else:
				_lock_place("lahan")
	_hud.set_context_kind(_lock_kind, _lock_label)


func _lock_still_valid(me) -> bool:
	if _lock_person_id > 0:
		var p = _sim.person_by_id(_lock_person_id)
		return p != null and p.alive and p.person_id != me.person_id \
			and me.pos.distance_to(p.pos) <= 6.5
	if _lock_building_id > 0:
		var b = _sim.building_by_id(_lock_building_id)
		return b != null and b.condition > 0.0 \
			and me.pos.distance_to(b.pos) - b.radius <= 9.5
	return _lock_kind == "makhluk" and _sim.creature_alive \
		and me.pos.distance_to(_engine.creature_pos()) <= 18.0


## Penanda sasaran mengikuti badan view, bukan posisi sim yang
## melompat antar tick. Bayangan bangun dan tanah mengikuti
## titik resolver yang sama dengan preview.
func _update_marker_and_ghost() -> void:
	if _sim == null:
		return
	var me = _sim.player()
	if _sheet_open == "Bangun":
		_fx.hide_marker()
	elif _lock_person_id > 0:
		var node = _npc_nodes.get(_lock_person_id, null)
		if node != null and is_instance_valid(node):
			var gp = (node as Node3D).global_position
			_fx.set_marker(Vector2(gp.x, gp.z), 0.68,
				Color(0.35, 0.95, 0.88), 2.28)
		else:
			var p = _sim.person_by_id(_lock_person_id)
			if p != null:
				_fx.set_marker(p.pos, 0.68, Color(0.35, 0.95, 0.88), 2.28)
	elif _lock_building_id > 0:
		var b = _sim.building_by_id(_lock_building_id)
		if b != null:
			_fx.set_marker(b.pos, minf(b.radius + 0.35, 2.6),
				Color(1.0, 0.78, 0.38), 0.0)
	elif _lock_kind == "makhluk" and _sim.creature_alive:
		_fx.set_marker(_engine.creature_pos(), 3.4,
			Color(0.98, 0.62, 0.30), 0.0)
	else:
		_fx.hide_marker()
	if _sheet_open != "Bangun" or _ghost_build_kind == "":
		_fx.hide_ghost()
	elif _ghost_build_kind in ["tanah-naik", "tanah-turun"]:
		var resolved = _engine.resolver.resolve(_ghost_build_kind,
			-1, -1, _facing(), true)
		_fx.set_ghost(resolved["spot"], 1.6, bool(resolved["ok"]))
	else:
		var kind := _ghost_build_kind
		var spot = _engine.sandbox.effective_spot(kind, me, _facing())
		_fx.set_ghost(spot, _engine.sandbox.build_radius(kind),
			_engine.sandbox.build_blocker(kind, spot) == "", kind)


## Sapaan awal bebas urutan: bicara, bantu, makan, tidur boleh
## dalam urutan apa pun, milestone tercatat di save. Panduan
## menunjuk yang belum selesai dan tidak merebut lock pemain.
func _update_onboarding(me) -> void:
	var stage = _sim.onboarding_stage
	if stage >= 99:
		_hud.set_guide("")
		_hud.set_primary_override("")
		return
	# Panduan tidak mati diam-diam lewat tengah hari atau hari
	# berikutnya. Abaikan hanya menidurkannya sesi ini.
	if _guide_snoozed:
		_hud.set_guide("")
		_hud.set_primary_override("")
		return
	var greeter = _sim.person_by_id(_sim.greeter_person_id)
	var greeter_near = greeter != null and greeter.alive \
		and me.pos.distance_to(greeter.pos) <= 5.2
	var done: Dictionary = _sim.onboarding_done
	# Save lama tahap 1 sampai 3 tanpa milestone: tahap itu
	# sendiri bukti milestone sebelumnya sudah lewat.
	if done.is_empty() and stage > 0:
		for i in mini(stage, 3):
			done[["bicara", "bantu", "makan"][i]] = true
		_sim.onboarding_done = done
	if not bool(done.get("bicara", false)):
		if greeter_near and _lock_person_id == greeter.person_id:
			_hud.set_guide("Kamu bertudung hijau. %s menyapamu. Ketuk Bicara." % greeter.display_name)
		else:
			_hud.set_guide("Ketuk warga untuk Bicara. Cincin menandai sasaranmu.")
		_hud.set_primary_override("")
	elif not bool(done.get("bantu", false)):
		_hud.set_guide("Ketuk warga, ladang atau pasar. Cek upah lalu pilih Bantu Kerja.")
		_hud.set_primary_override("")
	elif not bool(done.get("makan", false)):
		if me.food > 0:
			_hud.set_guide("Ada pangan di tas. Buka Jeda → Diri → Makan atau bagikan ke warga.")
			_hud.set_primary_override("makan")
		else:
			_hud.set_guide("Bantu Kerja di ladang atau beli pangan di pasar. Makan lewat Jeda → Diri.")
			_hud.set_primary_override("")
	else:
		_hud.set_guide("Dekati rumah atau kuil. Buka Jeda → Diri untuk cek biaya dan jam bangun sebelum tidur.")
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
			_time_target = Daylight.blend(
				TIME_PRESETS[keys[i][1]], TIME_PRESETS[keys[i + 1][1]], t)
			return


## Jalur HUD selalu membawa ID hasil pratinjau. Periksa lagi saat
## lepas, terutama ketika pemain terus berjalan sambil menekan
## primer atau badan berganti di antara dua frame.
func _on_hud_action(action: String, person_id: int, building_id: int,
		village: String) -> void:
	_clear_tap()
	_hud_acc = 1.0
	var prev: Dictionary = _last_previews.get(action, {})
	if _preview_actor_id != _sim.player_person_id or not bool(prev.get("ok", false)) \
			or person_id != int(prev.person_id) or building_id != int(prev.building_id) \
			or village != String(prev.village):
		_hud.set_message("Sasaran berubah. Pilih lagi, belum ada biaya.", 1)
		return
	var me = _sim.player()
	me.pos = Vector2(_player.global_position.x, _player.global_position.z)
	var now = _engine.resolver.resolve(action, person_id, building_id,
		_facing(), true, village)
	if not now.ok:
		_hud.set_message(now.reason, 2)
		return
	if now.person_id != person_id or now.building_id != building_id \
			or now.village != village or now.label != prev.label \
			or now.danger != prev.danger \
			or now.get("market_wood", 0) != prev.get("market_wood", 0) \
			or now.get("market_help", 0) != prev.get("market_help", 0) \
			or now.cost_resources != prev.cost_resources \
			or now.cost_text != prev.cost or now.get("wage_kind", "") != prev.wage_kind:
		_hud.set_message("Aksi, sasaran atau biaya berubah. Cek lagi, belum ada biaya.", 1)
		return
	_on_game_action(action, person_id, building_id, village)


## Aksi fisik berdurasi dan beranimasi badan: nebang, bangun,
## hancurkan, gali, bantu. Resolver memvalidasi di awal, sim
## baru berkomitmen sesudah animasi selesai. Bergerak atau
## membuka sheet membatalkan tanpa hasil dan tanpa biaya.
## Aksi sosial dan kuasa tetap cepat lewat commit langsung.
func _on_game_action(action: String, person_id: int = -1,
		building_id: int = -1, village: String = "") -> void:
	if not WorkAction.is_physical(action):
		# Aksi cepat menyela kerja fisik: batal dulu, nol biaya,
		# baru aksi sosial atau kuasa jalan.
		_cancel_work("Batal, tidak ada biaya.")
		_commit_action(action, person_id, building_id, village)
		return
	if _work != null and _work.active:
		_hud.set_message(
			"Selesaikan dulu, atau gerak untuk batal.", 1)
		return
	var me = _sim.player()
	me.pos = Vector2(_player.global_position.x,
		_player.global_position.z)
	var facing := _facing()
	var resolved = _engine.resolver.resolve(action, person_id,
		building_id, facing, true, village)
	if not bool(resolved["ok"]):
		_hud.set_message(String(resolved["reason"]), 2)
		_fx.spawn_ring(resolved.get("at", me.pos),
			Color(0.98, 0.42, 0.36))
		_fx.spawn_float(resolved.get("at", me.pos), "✕",
			Color(0.98, 0.55, 0.48))
		return
	if _hud.dewa_active():
		_hud.set_dewa(false)
		_camera_rig.set_preset("karakter")
	var building = resolved.get("building", null)
	var target_kind := ""
	if building != null:
		target_kind = String(building.kind)
	elif action.begins_with("bangun-"):
		target_kind = action.trim_prefix("bangun-")
	var at: Vector2 = resolved["at"]
	if action.begins_with("bangun-") \
			or action in ["tanah-naik", "tanah-turun"]:
		at = resolved["spot"]
	var label := WorkAction.label_for(action,
		String(resolved.get("label", "")), target_kind)
	var shake_node: Node3D = null
	if action == "hancurkan" and building != null \
			and target_kind != "pohon":
		shake_node = _dynamic_nodes.get(building.building_id, null)
		if shake_node == null:
			shake_node = _builder.structure_root(building.building_id)
	if action == "bantu":
		# G1: tahan langkah sasaran hanya selama animasi, tanpa
		# utang busy_until_tick yang bisa menghanguskan jatah.
		var person = resolved.get("person", null)
		if person != null:
			_engine.hold_person_for_help(person.person_id)
	var fall_dir: Vector2 = (at - me.pos)
	fall_dir = fall_dir.normalized() if fall_dir.length() > 0.05 \
		else facing
	_work.begin({"action": action, "actor_id": me.person_id,
		"person_id": person_id,
		"building_id": int(resolved["building_id"])
			if building != null else building_id,
		"village": village, "facing": facing, "at": at,
		"target_kind": target_kind, "label": label,
		"fall_dir": fall_dir,
		"approved_wage": String(resolved.get("wage_kind", ""))
			if action == "bantu" else "",
		"approved_person_id": int(resolved.get("person_id", -1)),
		"approved_building_id": int(resolved.get("building_id", -1))},
		_builder, _world_data, shake_node)
	_player.start_work(WorkAction.tool_for(action, target_kind), at)
	_hud.set_work_progress(label + " · gerak untuk batal", 0.0)


func _cancel_work(message: String) -> void:
	if _work == null or not _work.active:
		return
	_engine.release_person_hold()
	_work.cleanup(true)
	_player.stop_work()
	_hud.set_work_progress("", 0.0)
	if message != "":
		_hud.set_message(message, 1)


func _update_work(delta: float) -> void:
	if _work == null or not _work.active:
		return
	if _shot_work_hold:
		# Screenshot bukti: tahan di tengah animasi, render
		# perangkat lunak lambat tidak menghabiskan durasi.
		_work.advance(0.0)
		_hud.set_work_progress(String(_work.cfg["label"])
			+ " · gerak untuk batal", _work.progress())
		return
	var moving: bool = _hud.joystick_vector.length() > 0.35 \
		or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_A) \
		or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_D)
	var me = _sim.player()
	if moving or me == null or not me.alive or me.health <= 0.0 \
			or me.person_id != int(_work.cfg.get("actor_id", -1)):
		_cancel_work("Batal, tidak ada biaya.")
		return
	var result: String = _work.advance(delta)
	_hud.set_work_progress(String(_work.cfg["label"])
		+ " · gerak untuk batal", _work.progress())
	if result != "finished":
		return
	_engine.release_person_hold()
	var cfg: Dictionary = _work.cfg.duplicate()
	_player.stop_work()
	_hud.set_work_progress("", 0.0)
	# Upah pasti yang hilang selama animasi membatalkan kerja
	# tanpa biaya aksi. Waktu alami yang berlalu tetap jalan.
	var approved = String(cfg.get("approved_wage", ""))
	if String(cfg["action"]) == "bantu" and approved in ["pangan", "kayu"]:
		var now = _engine.resolver.resolve("bantu",
			int(cfg.get("approved_person_id", -1)),
			int(cfg.get("approved_building_id", -1)),
			cfg["facing"], true)
		if String(now.get("wage_kind", "")) != approved:
			_work.cleanup(true)
			var cancel_msg = "Batal, upah %s yang dijanjikan sudah hilang. Tidak ada biaya." % approved
			_engine.last_result = {"ok": false, "text": cancel_msg,
				"action": "bantu", "reason": "upah berubah",
				"cost_minutes": 0, "food_delta": 0, "wood_delta": 0}
			_hud.set_message(cancel_msg, 2)
			return
	# Commit memakai sasaran dan arah hadap saat aksi dimulai.
	# Resolver di do_action memvalidasi ulang: sasaran pergi
	# atau berubah batal nol biaya, pohon dipulihkan.
	_commit_action(String(cfg["action"]), int(cfg["person_id"]),
		int(cfg["building_id"]), String(cfg["village"]),
		cfg["facing"])
	_work.cleanup(not bool(_engine.last_result.get("ok", false)))


func _commit_action(action: String, person_id: int = -1,
		building_id: int = -1, village: String = "",
		facing_override: Vector2 = Vector2.ZERO) -> void:
	var me = _sim.player()
	me.pos = Vector2(_player.global_position.x, _player.global_position.z)
	var msg = _engine.do_action(action, person_id, building_id,
		facing_override if facing_override != Vector2.ZERO
		else _facing(), village)
	var result = _engine.last_result
	_hud.set_message(msg, 2)
	if not bool(result.get("ok", false)):
		var reject_at: Vector2 = result.get("at", me.pos)
		_fx.spawn_ring(reject_at, Color(0.98, 0.42, 0.36))
		_fx.spawn_float(reject_at, "✕", Color(0.98, 0.55, 0.48))
	if bool(result.get("ok", false)):
		var at: Vector2 = result.get("at", me.pos)
		var from_pos: Vector2 = result.get("from", me.pos)
		_fx.spawn_ring(at, Color(0.45, 0.95, 0.85))
		var target_node = _npc_nodes.get(
			int(result.get("person_id", -1)), null)
		if target_node != null and not is_instance_valid(target_node):
			target_node = null
		var target_text = String(result.get("target_float_text", ""))
		if target_text != "":
			_fx.spawn_float(at, target_text,
				Color(1.0, 0.92, 0.72), target_node)
		elif action not in ["beli-pangan", "jual-pangan"]:
			# Angka barter sudah di pesan. Teks di atas meja tertutup tenda.
			_fx.spawn_float(at, String(result.get("float_text", "")),
				Color(1.0, 0.92, 0.72))
		if action == "makan":
			_player.play_meal()
		if action in ["beli-pangan", "jual-pangan"]:
			var buying := action == "beli-pangan"
			_fx.spawn_exchange(from_pos, at, buying)
			WorldSync.sync_stalls(_world, _sim)
			_ambient.play_knock()
		if action in ["beri-makanan", "beri-kayu", "rayu"]:
			_fx.spawn_transfer(from_pos, at, false,
				"kayu" if action == "beri-kayu" else "pangan",
				target_node)
			if target_node != null:
				target_node.play_gesture("raih", 0.9)
		if action == "bantu" and int(result.get("food_delta", 0)) > 0:
			_fx.spawn_transfer(at, from_pos, false, "pangan")
		if action == "bantu" and int(result.get("wood_delta", 0)) > 0:
			_fx.spawn_transfer(at, from_pos, false, "kayu")
		if action in ["ambil-makanan", "ambil-kayu", "minta-bekal"]:
			_fx.spawn_transfer(at, from_pos, false,
				"kayu" if action == "ambil-kayu" else "pangan",
				null, target_node)
			if target_node != null:
				target_node.play_gesture("dekap", 0.9)
		_advance_onboarding(action)
	if action in ["tanah-naik", "tanah-turun"] \
			and bool(result.get("ok", false)):
		_builder.refresh_terrain()
	_sync_dynamic_structures()
	SaveManager.save(_sim)


func _advance_onboarding(action: String) -> void:
	if _sim.onboarding_stage >= 99:
		return
	if action not in ["bicara", "bantu", "makan", "tidur"]:
		return
	_sim.onboarding_done[action] = true
	# Tidur pertama tidak mematikan milestone lain yang belum
	# selesai. Tahap selalu menunjuk yang pertama belum beres.
	var order = ["bicara", "bantu", "makan", "tidur"]
	for i in order.size():
		if not bool(_sim.onboarding_done.get(order[i], false)):
			_sim.onboarding_stage = i
			return
	_sim.onboarding_stage = 99


static func dynamic_collider_spec(kind: String) -> Array:
	return DynamicView.collider_spec(kind)


func _sync_dynamic_structures() -> void:
	WorldSync.structures(self, _sim, _builder, _dynamic_nodes, _world_data)


func _on_debug_action(action: String) -> void:
	_cancel_work("")
	var note := ""
	match action:
		"loncat":
			for i in 60:
				_engine.tick()
			note = "Waktu maju satu jam."
		"tension":
			note = _engine.debug_force_tension()
		"kill":
			note = _engine.debug_kill_player()
		"revive":
			note = _engine.debug_revive_player()
	var err := SaveManager.save(_sim)
	if action == "save":
		note = "Tersimpan." if err == OK else "Gagal menyimpan."
	_hud.set_debug_note(note.trim_prefix("Debug: "))
	_update_status(_sim.player())
	_update_debug_text()


func _clear_tap() -> void:
	_tap_pointer = -1
	_tap_target = {}


func _can_tap(pos: Vector2) -> bool:
	if _modal_open() or _hud.action_held() or _hud.joystick_active():
		return false
	for rect in _hud.excluded_rects():
		if (rect as Rect2).has_point(pos):
			return false
	return true


## Satu jari dari awal sampai akhir. Seret yang kembali ke titik
## semula dan cubit dua jari tetap dihitung sebagai gestur kamera.
func _unhandled_input(event: InputEvent) -> void:
	var id := MOUSE_POINTER
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		id = event.index
	if event is InputEventScreenDrag or event is InputEventMouseMotion:
		if _sheet_open == "Bangun" and id == _tap_pointer \
				and _can_tap(event.position):
			# Seret di dunia menggeser ghost, bukan kamera.
			_engine.sandbox.spot_override = WorldPick.ground_at(self, event.position)
			_engine.sandbox.has_spot_override = true
			_refresh_lock_context(_sim.player())
			_hud._refresh_open_sheet()
			return
		if id == _tap_pointer and event.position.distance_to(_tap_pos) >= 28.0:
			_clear_tap()
		return
	if not (event is InputEventScreenTouch or (event is InputEventMouseButton
			and event.button_index == MOUSE_BUTTON_LEFT)):
		return
	var pos: Vector2 = event.position
	if event.canceled or not _can_tap(pos):
		_clear_tap()
	elif event.pressed:
		if _tap_pointer != -1 or _camera_rig._touches.size() > 1:
			_clear_tap()
			return
		_tap_target = WorldPick.at(self, pos)
		_tap_pointer = id
		_tap_pos = pos
		_tap_time = Time.get_ticks_msec()
	elif id == _tap_pointer:
		var target := _tap_target
		_clear_tap()
		if _sheet_open == "Bangun" and _can_tap(pos):
			_engine.sandbox.spot_override = WorldPick.ground_at(self, pos)
			_engine.sandbox.has_spot_override = true
			_refresh_lock_context(_sim.player())
			_hud._refresh_open_sheet()
		elif not target.is_empty() and Time.get_ticks_msec() - _tap_time < 300 \
				and pos.distance_to(_tap_pos) < 28.0:
			_tap_select(pos, target)


## Saat lepas, cocokkan ulang ID semula, jangan mencari ulang
## figur yang kebetulan melintas di bawah jari.
func _tap_select(pos: Vector2, target: Dictionary = {}) -> void:
	if not _can_tap(pos):
		return
	if target.is_empty():
		target = WorldPick.at(self, pos)
	if target.has("person_id"):
		var person = _sim.person_by_id(target.person_id)
		if person == null or not person.alive or person.person_id == _sim.player_person_id:
			return
		_lock_person(person)
	elif target.has("building_id"):
		var building = _sim.building_by_id(target.building_id)
		if building == null or building.condition <= 0.0:
			return
		_lock_building(building)
	elif target.has("creature") and _sim.creature_alive:
		_lock_place("makhluk")
	else:
		return
	_hud.set_context_kind(_lock_kind, _lock_label)
	_hud.open_target()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT,
			NOTIFICATION_APPLICATION_PAUSED]:
		_clear_tap()
		_stick_target = {}
		if _camera_rig != null:
			_camera_rig.cancel_gesture()
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _sim != null:
		SaveManager.save(_sim)
