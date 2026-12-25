extends SceneTree
## Alur dua titik melalui sentuhan HUD, animasi, collider dan simpanan.
const Ui = preload("res://tests/ui_tools.gd")
const State = preload("res://scripts/sim/sim_state.gd")
const Building = preload("res://scripts/sim/building_record.gd")
var failures := 0
var passes := 0


func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
	print("PASS: " if ok else "FAIL: ", label)


func _initialize() -> void:
	_run.call_deferred()


func _settle() -> void:
	await process_frame
	await process_frame
	await process_frame


func _screen(game, p: Vector2) -> Vector2:
	return game._camera_rig._camera.unproject_position(
		Vector3(p.x, game._world_data.height_at(p.x, p.y), p.y))


func _run() -> void:
	root.size = Vector2i(390, 844)
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game._process(0.0)
	game._player.set_physics_process(false)
	var sim = game._sim
	var sb = game._engine.sandbox
	var hud = game._hud
	var sheet = hud._actions
	var me = sim.player()
	me.wood = 12
	me.fatigue = 0
	me.pos = Vector2(0, 13.4)
	game._player.global_position = Vector3(0, sim.world.height_at(0, 13.4), 13.4)
	var rig = game._camera_rig
	rig.set_process(false)
	rig.set_preset("karakter")
	hud._toggle_sheet("Bangun")
	rig.yaw = 0.0
	rig.pitch_extra = 0.35
	rig._process(1)
	await _settle()
	var count: int = sim.world.buildings.size()
	var a := Vector2(-1.65, 9.9)
	var b := Vector2(1.65, 11.7)
	var start := _screen(game, a)
	var end := _screen(game, b)
	Ui.tap(Ui.cell(hud, "bangun-pagar"))
	await _settle()
	Ui.tap(sheet.points_btn)
	await _settle()
	_check(sb.two_points and sheet.confirm_btn.disabled, "dua titik menunggu awal")
	Ui.touch(root, start, true)
	Ui.touch(root, start, false)
	_check(sheet.confirm_btn.disabled and sb.anchor.distance_to(a) < 0.02,
		"satu ketuk mengunci awal, belum bisa dipasang")
	Ui.touch(root, end, true)
	Ui.touch(root, end, false)
	_check(not sheet.confirm_btn.disabled and sb.fence_span.distance_to(b - a) < 0.03,
		"ketukan kedua membuat diagonal")
	Ui.tap(sheet.cancel_btn)
	await _settle()
	_check(not sb.two_points and sb.fence_span == Vector2.ZERO and me.wood == 12
		and sim.world.buildings.size() == count, "batal sebelum kerja gratis")
	Ui.tap(Ui.cell(hud, "bangun-pagar"))
	await _settle()
	Ui.tap(sheet.points_btn)
	Ui.touch(root, start, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 4
	drag.position = _screen(game, Vector2(4.5, 11.7))
	drag.relative = drag.position - start
	root.push_input(drag, true)
	_check(sheet.confirm_btn.disabled and "5,7" in sheet._build_detail.text,
		"terlalu panjang ditolak saat seret")
	drag.position = end
	drag.relative = end - start
	root.push_input(drag, true)
	game._update_marker_and_ghost()
	var span: Vector2 = sb.fence_span
	var mid: Vector2 = sb.anchor + span * 0.5
	var ghost: Node3D = game._fx._ghost_fence
	_check(ghost.is_visible_in_tree() and is_equal_approx(ghost.basis.x.z / ghost.basis.x.x,
		span.y / span.x) and span.distance_to(b - a) < 0.03, "rel bergerak sebelum jari lepas")
	Ui.touch(root, end, false)
	_check(not sheet.confirm_btn.disabled and "4 kayu" in sheet._build_cost.text
		and "60 mnt" in sheet._build_cost.text and "3,76 m" in sheet._build_title.text,
		"panjang, biaya dan durasi sesuai sebelum Pasang")
	Ui.tap(sheet.confirm_btn)
	_check(game._work.active and game._work.cfg.fence_span == span and me.wood == 12,
		"arah dikunci selama kerja")
	if not game._work.active:
		await Ui.release_scene(game)
		quit(1)
		return
	game._update_work(4)
	var rec = sim.world.buildings.back()
	_check(sim.world.buildings.size() == count + 1 and rec.pos.is_equal_approx(mid)
		and rec.fence_span == span and me.wood == 8, "satu record dan satu debit sesudah kerja")
	var node = game._dynamic_nodes[rec.building_id]
	var body := node.get_child(1) as StaticBody3D
	var width: float = body.get_child(0).shape.size.x
	var tip := body.to_global(Vector3(width * 0.5, 0, 0))
	_check(Vector2(tip.x, tip.z).distance_to(b) < 0.02 and body.rotation.z < 0
		and is_equal_approx(node.rotation.y, -span.angle()), "collider mengikuti arah dan lereng")
	var restored = State.restore(sim.to_dict(0), game._world.occupied)
	_check(restored.building_by_id(rec.building_id).span().is_equal_approx(span)
		and Building.from_dict({"kind": "pagar"}).span() == Vector2(1.9, 0)
		and Building.from_dict({"kind": "pagar", "fence_vertical": true}).span() == Vector2(0, 1.9),
		"save dua titik dan kedua format lama")
	sb.reset_fence(true)
	sb.place_point(b + Vector2(0.2, 0.1))
	sb.place_point(b + Vector2(0.5, -1.6))
	_check(sb.anchor.distance_to(b) < 0.02 and sb.build_blocker("pagar",
		sb.effective_spot("pagar", me, Vector2.UP)) == "", "tempel ujung dan belok")
	sb.reset_fence(true)
	sb.place_point(b)
	sb.place_point(a)
	_check(sb.build_blocker("pagar", mid) != "", "lipat balik ditolak")
	sb.reset_fence(true)
	sb.place_point(mid + Vector2(-0.6, 1))
	sb.place_point(mid + Vector2(0.6, -1))
	_check(sb.build_blocker("pagar", mid) == "terlalu dekat pagar", "pagar silang ditolak")
	_check(sb.build_blocker("pohon", b) != "", "ujung jauh menolak bangunan baru")
	sb.reset_fence(true)
	sb.place_point(b)
	sb.place_point(b + Vector2(0.5, -1.6))
	var locked: Vector2 = sb.effective_spot("pagar", me, Vector2.UP)
	game._on_game_action("bangun-pagar")
	_check(game._work.active, "sambungan mulai dibangun")
	sb.reset_fence()
	var resident = sim.persons[1]
	resident.pos = locked
	var before: int = sim.tick_count
	game._update_work(4)
	_check(not game._engine.last_result.ok and me.wood == 8 and sim.tick_count == before
		and sim.world.buildings.size() == count + 1, "warga masuk saat kerja membatalkan biaya dan waktu")
	await Ui.release_scene(game)
	print("DIAGONAL: %d PASS %d FAIL" % [passes, failures])
	quit(1 if failures else 0)
