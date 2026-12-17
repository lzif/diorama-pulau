extends RefCounted
## Mode verifikasi render: --shot=dewa|karakter --out=/path.png
## --time=pagi|senja|malam
## --ctx=marker|sumur|kuil|panel|grid|grid-lainnya|nebang.
## Dipakai screenshot bukti, bukan gameplay.

const Geo = preload("res://scripts/geo.gd")
const SimPreview = preload("res://scripts/sim/sim_preview.gd")


static func setup(m) -> Array:
	var shot_mode := ""
	var shot_out := ""
	var shot_ctx := false
	var ctx := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			shot_mode = arg.trim_prefix("--shot=")
		elif arg.begins_with("--out="):
			shot_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--ctx="):
			ctx = arg.trim_prefix("--ctx=")
		elif arg.begins_with("--time="):
			var preset := arg.trim_prefix("--time=")
			if m.TIME_PRESETS.has(preset):
				m._sim.minute_of_day = {"pagi": 480.0, "senja": 1050.0,
					"malam": 1260.0}[preset]
				m._time_current = m.TIME_PRESETS[preset].duplicate()
				m._time_target = m.TIME_PRESETS[preset].duplicate()
				m._apply_time()
	if shot_mode == "":
		return [shot_mode, shot_out, shot_ctx]
	m._sim.onboarding_stage = 99
	m._hud.set_guide("")
	if shot_mode == "karakter":
		m._player.position = Vector3(Geo.VILLAGE_A.x + 1.5,
			m._world_data.height_at(Geo.VILLAGE_A.x + 1.5, Geo.VILLAGE_A.y + 6.5) + 0.4,
			Geo.VILLAGE_A.y + 6.5)
		m._camera_rig.yaw = 2.65
		m._camera_rig.zoom_t = 1.0
		m._camera_rig.set_preset("karakter")
	elif shot_mode == "dewa":
		m._camera_rig.yaw = -0.75
		m._camera_rig.zoom_t = 0.0
		m._camera_rig.set_preset("dewa")
	if ctx == "":
		return [shot_mode, shot_out, shot_ctx]
	shot_ctx = true
	var me = m._sim.player()
	m._camera_rig._smooth_dist = 9.5
	match ctx:
		"marker", "warga":
			me.pos = Geo.VILLAGE_A + Vector2(-7.0, 13.0)
			m._player.global_position = Vector3(me.pos.x,
				m._world_data.height_at(me.pos.x, me.pos.y) + 0.4, me.pos.y)
			var first = m._sim.persons[1]
			var second = m._sim.persons[2]
			first.pos = me.pos + Vector2(1.6, -1.6)
			second.pos = me.pos + Vector2(3.0, -0.6)
			for p in [first, second]:
				p.target = p.pos
				p.path.clear()
				p.busy_until_tick = m._sim.tick_count + 100000
				var node = m._npc_nodes.get(p.person_id, null)
				if node != null:
					node.global_position = Vector3(p.pos.x,
						m._world_data.height_at(p.pos.x, p.pos.y), p.pos.y)
					node._snap_from = p.pos
					node._snap_to = p.pos
					node._snap_t = 1.0
			m._lock_kind = "warga"
			m._lock_person_id = second.person_id
			m._lock_building_id = -1
			m._lock_label = "%s · %s" % [second.display_name, second.job]
			m._hud.set_context_kind(m._lock_kind, m._lock_label)
			m._camera_rig.yaw = -0.25
			m._camera_rig.zoom_t = 1.0
			m._camera_rig.set_preset("karakter")
		"sumur":
			var well = m._sim.world.find_kind("sumur", "A")
			me.pos = well.pos + Vector2(-2.7, 3.2)
			m._player.global_position = Vector3(me.pos.x,
				m._world_data.height_at(me.pos.x, me.pos.y) + 0.4, me.pos.y)
			m._lock_kind = "kerja"
			m._lock_person_id = -1
			m._lock_building_id = well.building_id
			m._lock_label = "Sumur Pompa desa A"
			m._hud.set_context_kind(m._lock_kind, m._lock_label)
			m._camera_rig.yaw = 0.75
			m._camera_rig.zoom_t = 1.0
			m._camera_rig.set_preset("karakter")
		"kuil":
			var temple = m._sim.world.find_kind("kuil", "A")
			me.pos = temple.pos + Vector2(0, temple.radius + 3.6)
			m._player.global_position = Vector3(me.pos.x,
				m._world_data.height_at(me.pos.x, me.pos.y) + 0.4, me.pos.y)
			m._lock_kind = "kuil"
			m._lock_person_id = -1
			m._lock_building_id = temple.building_id
			m._lock_label = "Kuil Kepercayaan desa A"
			m._hud.set_context_kind(m._lock_kind, m._lock_label)
			m._hud._toggle_sheet("Lainnya")
			m._camera_rig.yaw = 0.0
			m._camera_rig.zoom_t = 1.0
			m._camera_rig.set_preset("karakter")
		"panel":
			m._hud.set_context_kind("lahan", "Lahan Kosong")
			m._hud._open_panel("Kronik")
		"grid":
			m._hud.set_context_kind("lahan", "Lahan Kosong")
			m._last_previews = SimPreview.all(m._engine, -1, -1,
				Vector2(0, 1))
			m._hud.set_action_previews(m._last_previews)
			m._hud._toggle_sheet("Bangun")
		"grid-lainnya":
			var person = m._sim.persons[1]
			me.pos = person.pos + Vector2(-2.0, 1.4)
			m._player.global_position = Vector3(me.pos.x,
				m._world_data.height_at(me.pos.x, me.pos.y) + 0.4,
				me.pos.y)
			m._lock_kind = "warga"
			m._lock_person_id = person.person_id
			m._lock_building_id = -1
			m._lock_label = "%s · %s" % [person.display_name, person.job]
			m._hud.set_context_kind(m._lock_kind, m._lock_label)
			m._last_previews = SimPreview.all(m._engine,
				person.person_id, -1, Vector2(0, 1))
			m._hud.set_action_previews(m._last_previews)
			m._hud._toggle_sheet("Lainnya")
			m._camera_rig.yaw = -0.25
			m._camera_rig.zoom_t = 1.0
			m._camera_rig.set_preset("karakter")
		"nebang":
			var tree = null
			var best_d := 999.0
			for b in m._sim.world.buildings:
				if b.kind == "pohon" and b.condition > 0.0:
					var d = b.pos.distance_to(Geo.VILLAGE_A)
					if d > 9.0 and d < best_d:
						best_d = d
						tree = b
			if tree != null:
				var away = (tree.pos - Geo.VILLAGE_A).normalized()
				me.pos = tree.pos - away * 2.3
				m._player.global_position = Vector3(me.pos.x,
					m._world_data.height_at(me.pos.x, me.pos.y) + 0.4,
					me.pos.y)
				m._player._facing = atan2(away.x, away.y)
				m._lock_kind = "lahan"
				m._lock_person_id = -1
				m._lock_building_id = tree.building_id
				m._lock_label = "Pohon"
				m._hud.set_context_kind("lahan", "Lahan Kosong")
				m._camera_rig.yaw = atan2(-away.x, -away.y) + 0.55
				m._camera_rig.zoom_t = 1.0
				m._camera_rig.set_preset("karakter")
				m._on_game_action("hancurkan", -1, tree.building_id)
				if m._work.active:
					m._work.elapsed = 1.55
					m._shot_work_hold = true
					m._player._work_phase = 0.42
					m._player.work_phase_hold = true
		_:
			var labels := {"bengkel": "Bengkel Uap",
				"makhluk": "Makhluk Kuno", "lahan": "Lahan Kosong"}
			if labels.has(ctx):
				m._hud.set_context_kind(ctx, labels[ctx])
	m._camera_rig._smooth_target = m._player.global_position + Vector3(0, 1.35, 0)
	return [shot_mode, shot_out, shot_ctx]
