extends SceneTree

const State = preload("res://scripts/sim/sim_state.gd")
const EngineSim = preload("res://scripts/sim/sim_engine.gd")
const Templates = preload("res://scripts/sim/build_templates.gd")
const Building = preload("res://scripts/sim/building_record.gd")
var passes := 0
var failures := 0


func check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
	print("PASS: " if ok else "FAIL: ", label)


func _init() -> void:
	# Jangan menyentuh pustaka pemain jika tes dijalankan dari profil biasa.
	if FileAccess.file_exists(Templates.PATH):
		print("FAIL: jalankan dengan XDG_DATA_HOME kosong")
		quit(1)
		return
	var lib := Templates.new()
	var sim = State.create([])
	var engine = EngineSim.new(sim)
	var sb = engine.sandbox
	var me = sim.player()
	me.pos = Vector2(0, 13.4)
	me.wood = 12
	me.fatigue = 0
	sb.reset_fence(true)
	sb.place_point(Vector2(-2, 10.9))
	sb.place_point(Vector2(-0.25, 9.45))
	sb.extend_fence()
	sb.place_point(Vector2(1.55, 10))
	var shape := Templates.capture(sb, "pagar")
	engine.do_action("bangun-pagar")
	var rails = sim.world.buildings
	check(lib.pick(rails[1]) == "" and lib.pick(rails[0]) == "" and lib.points.size() == 3 and lib.points[1].is_equal_approx(sb.stakes[1]),
		"pilih pagar dari ujung belakang tanpa riwayat")
	var selected = lib.selected.duplicate(true)
	check(lib.pick(rails[1]) != "" and lib.selected == selected, "ruas ganda tidak mengubah pilihan")
	var home := Building.new()
	home.kind = "rumah-pemain"
	home.turns = 3
	check(lib.add("Belokan", shape) == "" and lib.pick(home) == ""
		and lib.add("Balkon", lib.selected) == "", "simpan pagar dan rumah")
	check(lib.add(" balkon ", shape) != "" and lib.add(" ", shape) != "", "nama ganda dan kosong ditolak")
	lib = Templates.new()
	lib.reload()
	check(lib.entries.size() == 2 and lib.entries[1].spans == shape.spans, "muat ulang bentuk")
	Templates.preview(sb, lib.entries[0], Vector2.ZERO)
	check(sb.turns == 3 and sb.copying and not sb.two_points, "arah rumah tetap")
	Templates.preview(sb, lib.entries[1], Vector2(-2, 12.3))
	sb.rotate_copy()
	check(sb.run_count() == 2 and sb.fence_span.is_equal_approx(rails[1].span().orthogonal()),
		"putar kedua ruas tanpa merusak template")
	Templates.preview(sb, lib.entries[1], Vector2(-2, 12.3))
	var preview = engine.resolver.resolve("bangun-pagar")
	check(preview.ok and preview.cost_resources.kayu == 6 and preview.cost_minutes == 90,
		"biaya baru dihitung sebelum pasang")
	var person = sim.persons[1]
	var old = person.pos
	person.pos = sb.anchor + sb.fence_span * 0.6
	var before = [me.wood, me.fatigue, sim.tick_count, rails.size()]
	engine.do_action("bangun-pagar")
	check(not engine.last_result.ok and [me.wood, me.fatigue, sim.tick_count, rails.size()] == before,
		"ruas kedua terhalang setelah preview, nol debit")
	person.pos = old
	engine.do_action("bangun-pagar")
	check(engine.last_result.ok and me.wood == 0 and sim.tick_count == 180 and rails.size() == 4,
		"template dipasang utuh")
	check(lib.remove(1) == "", "hapus template")
	lib.reload()
	check(lib.entries.size() == 1 and lib.entries[0].name == "Balkon", "hapus persisten")
	var saved = sim.to_dict(0)
	var bad := lib.entries.duplicate(true)
	for spans in [[], [[0, 0]], [[10, 1]], [[1, "abc"]], [[1, 0], [-1, 0]], [[1, 1], null]]:
		bad.append({"kind": "pagar", "turns": 0, "spans": spans, "name": "Rusak"})
	bad.append_array([null, {}, {"kind": "pohon", "turns": 0, "spans": [], "name": "X"}])
	var file := FileAccess.open(Templates.PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(bad))
	file.close()
	lib.reload()
	check(lib.entries.size() == 1 and lib.warning != "", "pisahkan entri rusak")
	file = FileAccess.open(Templates.PATH, FileAccess.WRITE)
	file.store_string("{")
	file.close()
	lib.reload()
	check(lib.entries.is_empty() and lib.warning != "" and State.restore(saved, []).world.buildings.size() == 4,
		"JSON terpotong tidak memengaruhi save")
	check(State.restore({"schema_version": 1, "day": 4, "minute": 485}, []).day == 4,
		"save lama terbaca tanpa pustaka")
	DirAccess.remove_absolute(Templates.PATH)
	print("TEMPLATE: %d PASS %d FAIL" % [passes, failures])
	quit(1 if failures else 0)
