extends Node3D
## Aksi fisik berdurasi: nebang, bangun, hancurkan, gali tanah,
## bantu kerja. Sim baru berkomitmen sesudah animasi selesai,
## jadi batal tidak memberi hasil dan tidak memotong biaya.
## Modul ini hanya waktu dan visual; hasil, biaya, dan saksi
## tetap urusan resolver dan do_action di sim.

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
		Geo.cyl(_proxy_pivot, Vector3(0, 0.58, 0), 0.17, 1.16,
			Color(0.40, 0.29, 0.19), Vector3.ZERO, 7)
		Geo.cone(_proxy_pivot, Vector3(0, 2.25, 0), 1.05, 2.6,
			Color(0.25, 0.55, 0.30), 9)
		Geo.sphere(_proxy_pivot, Vector3(0.35, 1.85, -0.25), 0.55,
			Color(0.42, 0.72, 0.36))
		Geo.cyl(_proxy_pivot, Vector3(0, 0.10, 0), 0.24, 0.20,
			Color(0.62, 0.46, 0.30), Vector3.ZERO, 9)
	elif action.begins_with("bangun-"):
		var record_kind := "pohon-tanam" if kind == "pohon" else \
			"rumah-pemain" if kind == "rumah" else kind
		_proxy = DynamicView.build_node(record_kind,
			25.0 if kind == "pohon" else 100.0)
		_proxy.position = Vector3(at.x, _ground_y(at), at.y)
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
		# Tiang perancah di empat sudut titik bangun.
		_proxy_pivot = Node3D.new()
		_proxy_pivot.position = _proxy.position
		add_child(_proxy_pivot)
		var r := 1.7 if kind in ["rumah", "gudang", "menara"] else 0.95
		for sx in [-r, r]:
			for sz in [-r, r]:
				Geo.cyl(_proxy_pivot, Vector3(sx, 1.1, sz), 0.05, 2.2,
					Color(0.62, 0.46, 0.30), Vector3.ZERO, 6)
		Geo.box(_proxy_pivot, Vector3(0, 2.15, -r),
			Vector3(r * 2.0, 0.08, 0.08), Color(0.62, 0.46, 0.30))
		Geo.box(_proxy_pivot, Vector3(0, 2.15, r),
			Vector3(r * 2.0, 0.08, 0.08), Color(0.62, 0.46, 0.30))
	elif action in ["tanah-naik", "tanah-turun"]:
		_proxy = Node3D.new()
		_proxy.position = Vector3(at.x, _ground_y(at), at.y)
		add_child(_proxy)
		Geo.cone(_proxy, Vector3(0, 0.28, 0), 1.15, 0.56,
			Color(0.48, 0.36, 0.24), 10)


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
	while _hits_done < hits:
		_hits_done += 1
		hit.emit(cfg["at"])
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
			# Goyang makin keras tiap hantaman kapak.
			var amp := 0.015 + p * 0.055
			_proxy_pivot.rotation.x = sin(elapsed * 22.0) * amp
			_proxy_pivot.rotation.z = cos(elapsed * 17.0) * amp * 0.7
		else:
			# Tumbang: percepat jatuh, berhenti di tanah.
			var t := (p - 0.72) / 0.28
			_proxy_pivot.rotation.x = pow(t, 1.7) * 1.42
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
