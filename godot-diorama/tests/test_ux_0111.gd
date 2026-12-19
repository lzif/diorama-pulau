extends SceneTree
## Regresi screenshot HP 20 Des: pagar bersebelahan, gerak saat
## Bangun, geser ghost, primer kanan bawah, orientasi kapak.
const SimState = preload("res://scripts/sim/sim_state.gd")
const SimEngine = preload("res://scripts/sim/sim_engine.gd")
const BuildingRecord = preload("res://scripts/sim/building_record.gd")
const Hud = preload("res://scripts/hud.gd")
const HandProps = preload("res://scripts/hand_props.gd")
var passed := 0
var failed := 0

func check(label: String, ok: bool) -> void:
	if ok: passed += 1; print("PASS: ", label)
	else: failed += 1; print("FAIL: ", label)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var sim = SimState.create([], 4242)
	var engine = SimEngine.new(sim)
	var me = sim.player()
	var base := Vector2(0, 18)
	# Cari tanah lapang kering untuk pagar uji.
	for x in range(-20, 21, 2):
		for y in range(8, 30, 2):
			if sim.world.height_at(x, y) > 0.6:
				base = Vector2(x, y)
	var rec = BuildingRecord.new()
	rec.building_id = 9001
	rec.kind = "pagar"
	rec.pos = base
	rec.radius = 0.9
	rec.condition = 100.0
	sim.world.buildings.append(rec)
	check("pagar sambung ujung sah",
		engine.sandbox.build_blocker("pagar", base + Vector2(1.91, 0)) == "")
	check("pagar overlap ditolak",
		engine.sandbox.build_blocker("pagar", base + Vector2(1.5, 0)) != "")
	check("pagar sejajar bersebelahan sah",
		engine.sandbox.build_blocker("pagar", base + Vector2(0, 0.36)) == "")
	check("pagar sejajar overlap ditolak",
		engine.sandbox.build_blocker("pagar", base + Vector2(0, 0.2)) != "")
	check("snap ke slot sambungan",
		engine.sandbox.snap_spot("pagar", base + Vector2(1.6, 0.3))
			.distance_to(base + Vector2(1.91, 0)) < 0.01)
	me.pos = base + Vector2(0, 3)
	me.wood = 10
	engine.sandbox.spot_override = base + Vector2(2.2, 0.2)
	engine.sandbox.has_spot_override = true
	check("ghost override efektif snap",
		engine.sandbox.effective_spot("pagar", me, Vector2(0, -1))
			.distance_to(base + Vector2(1.91, 0)) < 0.01)
	var msg: String = engine.sandbox._build_structure("bangun-pagar", me, Vector2(0, -1))
	check("bangun pagar kedua di samping berhasil", msg.contains("membangun pagar"))
	# HUD: Bangun bukan modal, primer selalu tampil.
	root.size = Vector2i(1280, 720)
	var hud = Hud.new()
	root.add_child(hud)
	await process_frame
	hud.set_action_previews({"hancurkan": {"ok": false, "reason": "Terlalu jauh, dekati lagi"}})
	hud.set_context_kind("struktur", "Pohon")
	await process_frame
	check("panel pohon satu aksi sembunyi", not hud._modes.interact.visible)
	check("primer kanan bawah tetap tampil", hud._primary_btn.visible and hud._cluster.visible)
	hud._toggle_sheet("Bangun")
	await process_frame
	check("bangun bukan modal joystick hidup", not hud._modal() and hud._joy_base.visible)
	hud._close_sheet()
	# Kapak: mata baja harus di sisi depan (+Z lokal badan).
	var arm := Node3D.new()
	root.add_child(arm)
	var tool: Node3D = HandProps.tool(arm, "kapak")
	await process_frame
	var aabb := AABB()
	var first := true
	for node in tool.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var box: AABB = mi.global_transform * mi.get_aabb()
		aabb = box if first else aabb.merge(box)
		first = false
	check("mata kapak sisi kontak ayunan", aabb.position.z < -0.15 and aabb.end.z < 0.25)
	print("UX0111 ", passed, " PASS ", failed, " FAIL")
	quit(1 if failed > 0 else 0)
