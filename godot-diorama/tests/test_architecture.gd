extends SceneTree
## Uji setelah penggabungan mesh. Materi bergerak atau menyala harus
## tetap mengikuti simulasi, fade kamera dan pembongkaran bangunan.
const Builder = preload("res://scripts/world_builder.gd")
const SimState = preload("res://scripts/sim/sim_state.gd")
const WorldSync = preload("res://scripts/world_sync.gd")
const Decor = preload("res://scripts/world_decor.gd")
const Daylight = preload("res://scripts/daylight.gd")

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
	_check_pennants(builder)
	_check_homes(world, state)
	_check_prune(state)
	_check_polish(builder, world)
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
	var thresholds := [[1.0,0],[1.01,1],[21.99,1],[22.0,2],[70.0,2],[70.01,3]]
	var exact := true
	for pair in thresholds:
		exact = exact and WorldSync.stock_trays(pair[0]) == pair[1]
	_check(exact, "Ambang baki persis 1, 22, dan 70")
	# Seratus pergantian kelas tidak membuat node baru dan mesh
	# kembali ke resource cache yang sama.
	var stall = world.stalls[0]
	var node_id: int = stall.node.get_instance_id()
	var child_count: int = stall.root.get_child_count()
	var cached := Decor.stall_fruit_mesh(2)
	for i in 100:
		state.field_by_village[stall.village] = [0.0,10.0,60.0,90.0][i % 4]
		WorldSync.sync_stalls(world, state)
	state.field_by_village[stall.village] = 60.0
	WorldSync.sync_stalls(world, state)
	_check(stall.node.get_instance_id() == node_id
		and stall.root.get_child_count() == child_count
		and stall.node.mesh == cached,
		"Seratus pergantian stok tanpa node baru")
	# Lapak roboh tidak muncul lagi walau stok naik.
	stall.root.visible = false
	state.field_by_village[stall.village] = 0.0
	WorldSync.sync_stalls(world, state)
	state.field_by_village[stall.village] = 90.0
	WorldSync.sync_stalls(world, state)
	_check(not stall.node.visible, "Lapak roboh tetap hilang saat stok naik")
	stall.root.visible = true
	state.field_by_village[stall.village] = 0.0
	WorldSync.sync_stalls(world, state)
	state.field_by_village[stall.village] = 90.0
	WorldSync.sync_stalls(world, state)


func _check_pennants(builder: Builder) -> void:
	# Panji dihitung dari geometri di atas nok, bukan dari metadata.
	var centers := [0.0,-0.85,0.85]
	var valid := true
	for trays in range(1,4):
		var arrays := Decor.stall_fruit_mesh(trays).surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var found := {}
		var cream_front := false
		var cream_back := false
		var top_fruit := false
		for i in verts.size():
			var v := verts[i]
			if v.y > 3.02:
				for t in trays:
					if absf(v.x - centers[t]) < 0.34:
						found[t] = true
			if colors[i].is_equal_approx(Color("ffe5b4")) and v.y > 2.65:
				cream_front = cream_front or v.z > 0.18
				cream_back = cream_back or v.z < -0.18
			top_fruit = top_fruit or (v.y > 1.42 and v.y < 1.56)
		valid = valid and found.size() == trays and cream_front \
			and cream_back and top_fruit
	_check(valid, "Satu panji kain per baki, cap krem dua sisi, buah dua tinggi")
	var fade_ok := true
	for entry in builder.roofs:
		var name: String = builder.occupied[entry.building_id - 1].name
		if not name.begins_with("pasar"):
			continue
		var root_y: float = entry.root.global_position.y
		fade_ok = fade_ok and entry.center.y + entry.half.y - root_y > 3.17
		fade_ok = fade_ok and absf(
			entry.center.y - entry.half.y - root_y + 0.1) < 0.001
	_check(fade_ok, "Batas fade lapak mencapai puncak panji, dasar tetap")


func _check_homes(world: Dictionary, state) -> void:
	_check(world.homes.size() == 16, "Enam belas rumah statis terikat ID")
	var house_smoke_off := true
	for smoke in world.smokes:
		if smoke.kind == "rumah":
			house_smoke_off = house_smoke_off and not smoke.node.emitting
	_check(house_smoke_off, "Emitter asap rumah mulai mati")
	# Pompa A hidup, B padam: uniform dan asap mengikuti desa.
	state.pump_by_village["A"] = true
	state.pump_by_village["B"] = false
	WorldSync.sync_machines(world, state, 0.0)
	var pump_ok: bool = world.wells.size() == 2
	for well in world.wells:
		var on: bool = well.village == "A"
		pump_ok = pump_ok and well.pump_on == on
		pump_ok = pump_ok and float(well.shimmer.get_shader_parameter(
			"pump_on")) == (1.0 if on else 0.0)
		pump_ok = pump_ok and well.root.get_meta("shimmer") == well.shimmer
	for smoke in world.smokes:
		if smoke.kind == "pompa":
			pump_ok = pump_ok and smoke.node.emitting == (smoke.village == "A")
	_check(pump_ok, "Riak dan asap pompa hanya menyala di desa aktif")
	state.pump_by_village["A"] = false
	WorldSync.sync_machines(world, state, 0.0)
	# Malam: penghuni jauh belum menghangatkan jendela, penghuni
	# yang sampai rumah menghangatkan, rumah kosong tetap redup.
	state.minute_of_day = 1290.0
	var occupied_home = null
	var empty_home = null
	for home in world.homes:
		var has_resident := false
		for person in state.persons:
			if person.alive and person.home_building_id == home.building_id:
				has_resident = true
		if has_resident and occupied_home == null:
			occupied_home = home
		if not has_resident and empty_home == null:
			empty_home = home
	var residents: Array = []
	for person in state.persons:
		if person.home_building_id == occupied_home.building_id:
			residents.append(person)
			person.pos += Vector2(100,100)
	WorldSync.sync_homes(world, state)
	var away_factor := float(occupied_home.window_factor)
	var empty_factor := float(empty_home.window_factor)
	var building = state.building_by_id(occupied_home.building_id)
	residents[0].pos = building.pos
	WorldSync.sync_homes(world, state)
	_check(away_factor < 0.2 and empty_factor < away_factor
		and occupied_home.warm and float(occupied_home.window_factor) == 1.0,
		"Jendela hangat saat penghuni pulang, kosong tetap redup")
	# Rumah roboh mati walau penghuninya dekat.
	building.condition = 0.0
	WorldSync.sync_homes(world, state)
	_check(float(occupied_home.window_factor) == 0.0
		and not occupied_home.warm, "Jendela rumah roboh mati")
	building.condition = 100.0
	# Asap pagi bergilir, mencakup 07.00, kosong tidak mengepul,
	# dan semua mati di luar jendela pagi.
	state.minute_of_day = 420.0
	WorldSync.sync_homes(world, state)
	var morning_on := 0
	var empty_on := false
	for home in world.homes:
		if home.smoke != null and home.smoke.emitting:
			morning_on += 1
			empty_on = empty_on or not home.occupied
	var first_set := []
	for home in world.homes:
		if home.smoke != null and home.smoke.emitting:
			first_set.append(home.building_id)
	state.minute_of_day = 345.0
	WorldSync.sync_homes(world, state)
	var second_set := []
	for home in world.homes:
		if home.smoke != null and home.smoke.emitting:
			second_set.append(home.building_id)
	state.minute_of_day = 600.0
	WorldSync.sync_homes(world, state)
	var noon_on := 0
	for home in world.homes:
		if home.smoke != null and home.smoke.emitting:
			noon_on += 1
	_check(morning_on >= 1 and not empty_on and noon_on == 0
		and first_set != second_set,
		"Asap pagi bergilir rumah berpenghuni dan mencakup 07.00")


func _check_prune(state) -> void:
	var nodes := {}
	var kept = Node3D.new()
	root.add_child(kept)
	var stale = Node3D.new()
	root.add_child(stale)
	var corpse_id := -1
	for person in state.persons:
		if person.person_id != state.player_person_id:
			corpse_id = person.person_id
			person.alive = false
			break
	nodes[corpse_id] = kept
	nodes[999001] = stale
	nodes[999002] = null
	var removed := WorldSync.prune_npcs(state, nodes)
	_check(removed.size() == 2 and 999001 in removed and nodes.size() == 1 and nodes.has(corpse_id)
		and stale.is_queued_for_deletion() and not kept.is_queued_for_deletion(),
		"prune_npcs membuang node hilang, mayat di sim dipertahankan")
	kept.free()


func _check_polish(builder: Builder, world: Dictionary) -> void:
	# Cincin AO ada di mesh bangunan, lapak, sumur, dan lampu.
	var ao_kinds := {"rumah":false,"pasar":false,"sumur":false,"lampu":false}
	for entry in builder.roofs:
		var name: String = builder.occupied[entry.building_id - 1].name
		for kind in ao_kinds:
			if not name.begins_with(kind) or ao_kinds[kind]:
				continue
			for mesh_node: MeshInstance3D in entry.nodes:
				var arrays := mesh_node.mesh.surface_get_arrays(0)
				var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				if arrays[Mesh.ARRAY_COLOR] == null:
					continue
				var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
				for i in mini(verts.size(), colors.size()):
					var ao := Color("46362a")
					var dc := Vector3(colors[i].r-ao.r, colors[i].g-ao.g,
						colors[i].b-ao.b).length()
					if verts[i].y < 0.22 and dc < 0.09:
						ao_kinds[kind] = true
	var ao_ok := true
	for kind in ao_kinds:
		ao_ok = ao_ok and ao_kinds[kind]
	_check(ao_ok, "Cincin AO grounding di bangunan, lapak, sumur, lampu")
	var smoke_ok := false
	for smoke in world.smokes:
		if smoke.kind != "rumah":
			continue
		var alpha := 0.0
		for c in smoke.node.color_ramp.colors:
			alpha = maxf(alpha, c.a)
		smoke_ok = smoke.node.amount >= 10 and alpha >= 0.5 \
			and smoke.node.scale_amount_max > 0.8
		break
	_check(smoke_ok, "Asap rumah lebih besar dan pekat")
	# Daylight: kaca biru siang, hangat malam, faktor rumah,
	# bias bayangan turun, jarak dewa dibatasi, emissive tanpa bayangan.
	var daylight = Daylight.new()
	var holder := Node3D.new()
	root.add_child(holder)
	daylight.setup(holder)
	daylight.apply(Daylight.PRESETS["pagi"].duplicate(), world, 0.0, 0.0)
	var lamp_mat: StandardMaterial3D = world.lamp_mats[0]
	var blue_ok: bool = lamp_mat.albedo_color.b > lamp_mat.albedo_color.r \
		and lamp_mat.emission_energy_multiplier < 0.1
	blue_ok = blue_ok and daylight.sun.shadow_normal_bias < 0.5
	blue_ok = blue_ok and daylight.sun.directional_shadow_max_distance <= 160.0
	daylight.apply(Daylight.PRESETS["pagi"].duplicate(), world, 1.0, 0.0)
	blue_ok = blue_ok and daylight.sun.directional_shadow_max_distance <= 34.0
	var warm_mat: StandardMaterial3D = world.homes[0].window_mat
	warm_mat.set_meta("home_factor", 1.0)
	daylight.apply(Daylight.PRESETS["malam"].duplicate(), world, 1.0, 0.0)
	blue_ok = blue_ok and warm_mat.albedo_color.r > warm_mat.albedo_color.b \
		and warm_mat.emission_energy_multiplier > 1.4
	_check(blue_ok, "Kaca biru siang, jendela hangat malam, bayangan dibatasi")
	var emissive_ok: bool = not world.emissive_nodes.is_empty()
	for node: MeshInstance3D in world.emissive_nodes:
		emissive_ok = emissive_ok and node.cast_shadow == \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Fade kamera menyalakan lagi cast_shadow, penjaga daylight
	# mematikannya lagi pada proses prioritas akhir.
	var probe: MeshInstance3D = world.emissive_nodes[0]
	probe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	daylight._shadow_guard._process(0.0)
	emissive_ok = emissive_ok and probe.cast_shadow == \
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_check(emissive_ok, "Node emissive kecil tidak cast shadow")
