extends SceneTree
## Uji setelah penggabungan mesh. Materi bergerak atau menyala harus
## tetap mengikuti simulasi, fade kamera dan pembongkaran bangunan.
const Builder = preload("res://scripts/world_builder.gd")
const SimState = preload("res://scripts/sim/sim_state.gd")
const WorldSync = preload("res://scripts/world_sync.gd")
const Decor = preload("res://scripts/world_decor.gd")

var _passes := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(valid: bool, label: String) -> void:
	if valid:
		_passes += 1
		print("PASS ", label)
	else:
		_failures += 1
		print("FAIL ", label)


func _run() -> void:
	var builder := Builder.new()
	root.add_child(builder)
	var world := builder.build()
	var state = SimState.create(world.occupied, 704)
	_check_batches(builder)
	_check_machines(world, state)
	_check_stock(world, state)
	builder.free()
	print("ARCHITECTURE %d PASS %d FAIL" % [_passes, _failures])
	quit(1 if _failures else 0)


func _check_batches(builder: Builder) -> void:
	var limits := {"rumah": 3, "kuil": 4, "bengkel": 5, "lampu": 2, "pasar": 3, "sumur": 2}
	var peaks := {}
	var houses := 0
	var valid := true
	for entry in builder.roofs:
		var name: String = builder.occupied[entry.building_id - 1].name
		for kind: String in limits:
			if not name.begins_with(kind):
				continue
			valid = valid and entry.nodes.size() > 0 and entry.nodes.size() <= limits[kind]
			for mesh: MeshInstance3D in entry.nodes:
				valid = valid and is_instance_valid(mesh) and entry.root.is_ancestor_of(mesh)
				valid = valid and mesh.mesh.get_surface_count() == 1
			if kind == "rumah":
				houses += 1
				var peak := 0.0
				for mesh: MeshInstance3D in entry.nodes:
					peak = maxf(peak, mesh.get_aabb().end.y)
				peaks[snappedf(peak, 0.1)] = true
	_check(valid, "Satu permukaan per mesh dan jumlah mesh sesuai anggaran tiap model")
	_check(houses == 16 and peaks.size() >= 4, "Enam belas rumah dengan variasi tinggi nok")
	_check(builder.crystals.size() == 2 and builder.rune_mats.size() == 2
		and builder.crystals[0] != builder.crystals[1], "Tiap kuil punya kristal bergerak sendiri")


func _check_machines(world: Dictionary, state) -> void:
	_check(world.gears.size() == 2, "Kedua desa punya roda bergerak")
	for active in ["A", "B"]:
		var valid := true
		for gear in world.gears:
			state.workshop_by_village[gear.village] = gear.village == active
			gear.node.rotation.z = 0.0
		WorldSync.sync_machines(world, state, 0.25)
		for gear in world.gears:
			var running: bool = gear.village == active
			valid = valid and gear.fire.visible == running and gear.light.visible == running
			valid = valid and (absf(gear.node.rotation.z) > 0.01) == running
		for smoke in world.smokes:
			if smoke.kind == "bengkel":
				valid = valid and smoke.node.emitting == (smoke.village == active)
		_check(valid, "Hanya bengkel %s yang memutar roda dan menyalakan api, cahaya, asap" % active)


func _check_stock(world: Dictionary, state) -> void:
	var valid: bool = world.stalls.size() == 4
	for trays in 4:
		state.field_by_village["A"] = [0.0, 10.0, 60.0, 90.0][trays]
		WorldSync.sync_stalls(world, state)
		for stall in world.stalls:
			if stall.village == "A":
				valid = valid and stall.node.visible == (trays > 0)
				valid = valid and stall.node.mesh == Decor.stall_fruit_mesh(trays)
	_check(valid, "Empat kelas stok memakai ulang mesh isi baki")
