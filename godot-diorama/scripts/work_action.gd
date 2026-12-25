extends Node3D
## Aksi fisik berdurasi: nebang, bangun, hancurkan, gali tanah,
## bantu kerja. Sim baru berkomitmen sesudah animasi selesai,
## jadi batal tidak memberi hasil dan tidak memotong biaya.
## Modul ini hanya waktu dan visual; hasil, biaya, dan saksi
## tetap urusan resolver dan do_action di sim.

const Flora = preload("res://scripts/flora.gd")
const Timber = preload("res://scripts/timber.gd")
const Geo = preload("res://scripts/geo.gd")
const DynamicView = preload("res://scripts/dynamic_view.gd")

signal hit(at: Vector2)

var active := false
var cfg: Dictionary = {}
var elapsed := 0.0
var duration := 1.0
var _hits_done := 0
var _proxy: Node3D = null
var _proxy_pivot: Node3D = null
var _shake_node: Node3D = null
var _shake_base_rot := Vector3.ZERO
var _shake_base_pos := Vector3.ZERO
var _builder: Node3D = null
var _world_data: RefCounted = null
var _tree_hidden := false
var _hidden_node: Node3D = null


static func is_physical(action: String) -> bool:
	return action == "hancurkan" or action == "bantu" \
		or action.begins_with("bangun-") \
		or action in ["tanah-naik", "tanah-turun"]


static func duration_for(action: String, target_kind: String) -> float:
	if action == "hancurkan":
		return 3.4 if target_kind in ["pohon", "pohon-tanam"] else 2.6
	if action.begins_with("bangun-"):
		var kind := action.trim_prefix("bangun-")
		if kind in ["rumah", "gudang", "menara", "mesin", "tambang"]:
			return 3.6
		if kind in ["alat", "tembok"]:
			return 2.8
		return 2.2
	return 2.4


static func tool_for(action: String, target_kind: String) -> String:
	if target_kind in ["pohon", "pohon-tanam"] \
			and action == "hancurkan":
		return "kapak"
	if action in ["tanah-naik", "tanah-turun", "bangun-pohon"]:
		return "sekop"
	return "palu"


static func label_for(action: String, preview_label: String,
		target_kind: String) -> String:
	if action == "hancurkan" and target_kind in ["pohon", "pohon-tanam"]:
		return "Nebang pohon"
	if action == "hancurkan":
		return "Menghancurkan " + target_kind.replace("-", " ")
	if action == "bangun-pohon":
		return "Menanam pohon"
	if action.begins_with("bangun-"):
		return "Membangun " + action.trim_prefix("bangun-")
	if action in ["tanah-naik", "tanah-turun"]:
		return "Menggali tanah"
	if action == "bantu":
		return "Bantu kerja"
	return preview_label


func progress() -> float:
	return clampf(elapsed / duration, 0.0, 1.0) if active else 0.0


## cfg: action, person_id, building_id, village, facing,
## at (Vector2), target_kind, label. builder dan world_data
## untuk proxy pohon dan tanah; shake_node opsional untuk
## struktur yang digoyang selama dihancurkan.
func begin(cfg_v: Dictionary, builder: Node3D,
		world_data: RefCounted, shake_node: Node3D = null) -> void:
	cleanup(true)
	cfg = cfg_v.duplicate()
	active = true
	elapsed = 0.0
	_hits_done = 0
	duration = duration_for(String(cfg["action"]),
		String(cfg.get("target_kind", "")))
	_builder = builder
	_world_data = world_data
	_shake_node = shake_node
	if String(cfg["action"]) == "hancurkan" \
			and String(cfg.get("target_kind", "")) == "pohon-tanam" \
			and _shake_node != null:
		# Pohon tanam dinamis disembunyi, proxy yang tumbang.
		_hidden_node = _shake_node
		_hidden_node.visible = false
		_shake_node = null
	if _shake_node != null:
		_shake_base_rot = _shake_node.rotation
		_shake_base_pos = _shake_node.position
	# Rangkaian tetap ditampilkan utuh oleh pratinjau selama bekerja.
	if cfg.action not in ["bangun-area", "bangun-jalan", "bangun-jembatan"] and not cfg.get("two_points", false):
		_build_proxy()
	_update_visual(0.0)


func _ground_y(pos: Vector2) -> float:
	return _world_data.height_at(pos.x, pos.y) \
		if _world_data != null else Geo.height_at(pos.x, pos.y)


func _build_proxy() -> void:
	var action := String(cfg["action"])
	var at: Vector2 = cfg["at"]
	var kind := String(cfg.get("target_kind", ""))
	if action == "hancurkan" and kind in ["pohon", "pohon-tanam"]:
		# Pohon asli multimesh disembunyi, proxy yang goyang
		# dan tumbang. Batal memulihkan pohon asli persis.
		if _builder != null and kind == "pohon":
			_builder.hide_tree_at(at)
			_tree_hidden = true
		_proxy = Node3D.new()
		_proxy.position = Vector3(at.x, _ground_y(at), at.y)
		var fall_dir: Vector2 = cfg.get("fall_dir", Vector2(0, 1))
		_proxy.rotation.y = atan2(fall_dir.x, fall_dir.y)
		add_child(_proxy)
		_proxy_pivot = Node3D.new()
		_proxy.add_child(_proxy_pivot)
		Flora.attach_falling_tree(_proxy_pivot, _builder, at, kind, _hidden_node)
	elif action.begins_with("bangun-"):
		var record_kind := "pohon-tanam" if kind == "pohon" else \
			"rumah-pemain" if kind == "rumah" else kind
		_proxy = DynamicView.build_node(record_kind,
			25.0 if kind == "pohon" else 100.0, cfg.get("fence_span", Vector2.ZERO))
		if kind == "pagar" and cfg.get("fence_vertical", false):
			_proxy.rotation.y = PI / 2
		elif cfg.has("turns"):
			_proxy.rotation.y = cfg.turns * PI / 2
		_proxy.position = Vector3(at.x, _ground_y(at), at.y)
		if kind == "pagar" and cfg.get("fence_span", Vector2.ZERO) != Vector2.ZERO:
			DynamicView.fit_fence(_proxy, _world_data, at, cfg.fence_span)
		# Proxy konstruksi tidak boleh menabrak pemain.
		var stack: Array = [_proxy]
		while not stack.is_empty():
			var node = stack.pop_back()
			if node is CollisionShape3D:
				(node as CollisionShape3D).disabled = true
			if node is StaticBody3D:
				(node as StaticBody3D).collision_layer = 0
				(node as StaticBody3D).collision_mask = 0
			for child in node.get_children():
				stack.append(child)
		add_child(_proxy)
		if kind == "pohon":
			return
		# Tiang perancah di empat sudut titik bangun.
		_proxy_pivot = Node3D.new()
		_proxy_pivot.position = _proxy.position
		add_child(_proxy_pivot)
		_proxy_pivot.rotation.y = _proxy.rotation.y
		if kind == "pagar":
			_proxy_pivot.scale.x = maxf(1.0, cfg.get("fence_span", Vector2.ZERO).length() / 1.9)
		_scaffold(kind)
	elif action in ["tanah-naik", "tanah-turun"]:
		_proxy = Node3D.new()
		_proxy.position = Vector3(at.x, _ground_y(at), at.y)
		add_child(_proxy)
		_soil()


func _scaffold(kind: String) -> void:
	var r := 1.95 if kind in ["rumah", "gudang", "menara"] else 1.13
	var timber := Timber.new()
	for x in [-r, r]:
		for z in [-r, r]:
			timber.post(Vector3(x, 1.093, z), 0.076, 2.429, Color("a66334"))
			for y in [0.482, 2.058]:
				timber.post(Vector3(x, y, z), 0.093, 0.119, Color("e9b862"))
		timber.beam(Vector3(x, 0.466, -r), Vector3(x, 2.064, r),
			0.088, 0.079, Color("71432a"))
	for z in [-r, r]:
		timber.board(Vector3(0, 2.079, z), Vector3(r * 2.224, 0.114, 0.177),
			Color("be8245"), Basis.IDENTITY, 0.021)
		timber.board(Vector3(0, 1.977, z), Vector3(0.231, 0.323, 0.195),
			Color("278783"), Basis.IDENTITY, 0.036)
	timber.mount(_proxy_pivot)


func _soil() -> void:
	var m := Timber.new()
	m.turn(Vector3.ZERO, [Vector2(1.15, -0.033), Vector2(1.06, 0.127),
		Vector2(0.856, 0.244), Vector2(0.332, 0.477)], Color("855033"), 10)
	for i in 8:
		var a := i * 2.399
		var p := Vector3(cos(a), 0, sin(a))
		m.turn(p * (0.379 + (i % 3) * 0.261),
			[Vector2(0.275, -0.042), Vector2(0.242, 0.204), Vector2(0.135, 0.41 - (i % 3) * 0.084)],
			Color("b77b47"), 6)
	m.mount(_proxy)


## Maju waktu aksi. Return "finished" sekali saat durasi
## habis, "" selain itu. Pemanggil yang berkomitmen ke sim.
func advance(delta: float) -> String:
	if not active:
		return ""
	elapsed += delta
	# Hantaman alat tiap siklus ayunan 0,65 detik di fase 0,62.
	var hits := 0
	if elapsed >= 0.403:
		hits = int(floor((elapsed - 0.403) / 0.65)) + 1
	# Delta raksasa tidak boleh meledakkan puluhan FX dalam satu frame.
	var emitted := 0
	while _hits_done < hits and emitted < 3:
		_hits_done += 1
		emitted += 1
		hit.emit(cfg["at"])
	if _hits_done < hits:
		_hits_done = hits
	_update_visual(progress())
	if elapsed >= duration:
		active = false
		_update_visual(1.0)
		return "finished"
	return ""


func _update_visual(p: float) -> void:
	var action := String(cfg.get("action", ""))
	var kind := String(cfg.get("target_kind", ""))
	if _proxy_pivot != null and action == "hancurkan" \
			and kind in ["pohon", "pohon-tanam"]:
		if p < 0.72:
			# Goyang memuncak tepat saat kapak mengenai batang.
			var amp := 0.015 + p * 0.055
			var shock := fposmod(elapsed - 0.403, 0.65)
			_proxy_pivot.rotation.x = amp * cos(shock * 22.0) * exp(-shock * 5.0)
			_proxy_pivot.rotation.z = cos(elapsed * 17.0) * amp * 0.7
		else:
			# Tumbang: percepat jatuh, berhenti di tanah.
			var t := (p - 0.72) / 0.28
			var tilt := pow(minf(1.0, t / 0.815), 1.89) * 1.446
			_proxy_pivot.rotation.x = tilt - 0.116 * sin(smoothstep(0.815, 1.0, t) * PI)
			_proxy_pivot.rotation.z = lerpf(
				_proxy_pivot.rotation.z, 0.0, 0.3)
			_proxy_pivot.position.y = -0.08 * t
	elif _proxy != null and action.begins_with("bangun-"):
		# Struktur naik bertahap di dalam perancah.
		var grow := 0.12 + 0.88 * p
		_proxy.scale = Vector3(1.0, grow, 1.0) \
			if kind != "pohon" else Vector3.ONE * grow
		if _proxy_pivot != null:
			_proxy_pivot.visible = p < 0.985
	elif _proxy != null and action in ["tanah-naik", "tanah-turun"]:
		var s := 0.35 + 0.65 * p
		_proxy.scale = Vector3(s, s, s)
	if _shake_node != null and is_instance_valid(_shake_node):
		var amp2 := 0.006 + p * 0.02
		_shake_node.rotation.z = _shake_base_rot.z \
			+ sin(elapsed * 26.0) * amp2
		_shake_node.position.y = _shake_base_pos.y \
			+ absf(sin(elapsed * 13.0)) * 0.02 * p


## Bersihkan visual. restore_tree true saat batal atau commit
## gagal: pohon asli kembali, nol hasil, nol biaya.
func cleanup(restore_tree: bool) -> void:
	if _proxy != null and is_instance_valid(_proxy):
		_proxy.queue_free()
	if _proxy_pivot != null and is_instance_valid(_proxy_pivot) \
			and _proxy_pivot.get_parent() == self:
		_proxy_pivot.queue_free()
	_proxy = null
	_proxy_pivot = null
	if _shake_node != null and is_instance_valid(_shake_node):
		_shake_node.rotation = _shake_base_rot
		_shake_node.position = _shake_base_pos
	_shake_node = null
	if restore_tree and _hidden_node != null \
			and is_instance_valid(_hidden_node):
		_hidden_node.visible = true
	_hidden_node = null
	if restore_tree and _tree_hidden and _builder != null:
		_builder.restore_tree_at(cfg["at"])
	_tree_hidden = false
	active = false
