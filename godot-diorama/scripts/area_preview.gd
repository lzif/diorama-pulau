extends Node3D
## Bingkai di tanah dan model tanpa collider. Bangun ulang model hanya
## ketika pilihan berubah, bukan pada setiap gerakan jari.
const DynamicView = preload("res://scripts/dynamic_view.gd")
const Area = preload("res://scripts/sim/build_area.gd")
const GOLD := Color("ffc447")
const RED := Color("ff482c")
const BLUE := Color("019cd0")
var _area: Area
var _outline := MeshInstance3D.new()
var _lines := ImmediateMesh.new()
var _paint := StandardMaterial3D.new()
var _border: StandardMaterial3D
var _tint := ShaderMaterial.new()
var _models: Array[Node3D] = []
var _previous := []
var _hidden: Array[Node3D] = []
var _origin_paint: StandardMaterial3D
var _origin_edge: StandardMaterial3D


func _ready() -> void:
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.no_depth_test = true
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_paint.render_priority = 2
	_tint.shader = preload("res://scripts/build_preview.gdshader")
	_outline.mesh = _lines
	_origin_paint = _paint.duplicate()
	_origin_paint.albedo_color = GOLD
	_origin_paint.render_priority = 1
	_origin_edge = _origin_paint.duplicate()
	_origin_edge.albedo_color = Color("713414")
	_origin_edge.render_priority = 0
	_border = _paint.duplicate()
	_border.no_depth_test = false
	_outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_outline)


func _ground(world, p: Vector2) -> Vector3:
	return Vector3(p.x, world.height_at(p.x, p.y) + 0.09, p.y)


func _edge(world, a: Vector2, b: Vector2, width: float) -> void:
	var offset := (b - a).normalized().orthogonal() * width
	for point in [a - offset, a + offset, b + offset, a - offset, b + offset, b - offset]:
		_lines.surface_add_vertex(_ground(world, point))


func _side(world, a: Vector2, b: Vector2) -> void:
	# Ikuti lereng agar garis antara sudut tidak tenggelam di bukit.
	var steps := clampi(ceili(a.distance_to(b) / 0.4), 1, 128)
	for i in steps:
		_edge(world, a.lerp(b, float(i) / steps), a.lerp(b, float(i + 1) / steps), 0.032)


func _origin(world, a: Vector2, b: Vector2, width: float) -> void:
	var steps := maxi(1, roundi(a.distance_to(b) / 0.46))
	for i in steps:
		_edge(world, a.lerp(b, (i + 0.1) / steps), a.lerp(b, (i + 0.9) / steps), width)


func _ring(world, center: Vector2, radius: float) -> void:
	for i in 24:
		_edge(world, center + Vector2.from_angle(TAU * i / 24) * radius,
			center + Vector2.from_angle(TAU * (i + 1) / 24) * radius, 0.045)


func refresh(world, area: Area, valid: bool, nodes := {}) -> void:
	if area != _area or area == null or area.operation != "Pindah":
		for node in _hidden:
			if is_instance_valid(node):
				node.show()
		_hidden.clear()
	if area != _area or (area != null and area.operation == "" and not _models.is_empty()):
		for model in _models:
			model.hide()
			model.queue_free()
		_models.clear()
		_previous.clear()
		_area = area
	visible = area != null and area.first != Vector2.INF
	if not visible:
		_previous.clear()
		return
	var key := [area.first, area.last, area.operation, area.destination, area.turns, valid]
	if _previous == key:
		return
	_previous = key
	var selecting := area.operation == ""
	var deleting := area.operation == "Hapus"
	var color := GOLD if selecting else (BLUE if valid and not deleting else RED)
	_paint.albedo_color = color
	_border.albedo_color = color
	_tint.set_shader_parameter("tint", color)
	_lines.clear_surfaces()
	if selecting or deleting:
		_lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _border)
		_ring(world, area.first, 0.16)
		if area.last != Vector2.INF:
			var a := area.first
			var b := area.last
			for corner in [Vector2(a.x, b.y), Vector2(b.x, a.y)]:
				_side(world, a, corner)
				_side(world, corner, b)
			_ring(world, b, 0.16)
		_lines.surface_end()
	if area.items.is_empty():
		return
	if area.operation == "Pindah":
		for paint in [_origin_edge, _origin_paint]:
			var width := 0.1 if paint == _origin_edge else 0.055
			_lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES, paint)
			for item in area.items:
				var node: Node3D = nodes.get(item.source.building_id)
				if is_instance_valid(node) and node.visible and item.source.owner_person_id > 0:
					node.hide()
					_hidden.append(node)
				if item.kind == "pagar":
					_origin(world, item.pos - item.span * 0.5, item.pos + item.span * 0.5, width)
				else:
					var half := Area.Building.half_size(item.kind, item.turns)
					if half == Vector2.ZERO:
						continue
					var corners := [item.pos - half, item.pos + Vector2(half.x, -half.y),
						item.pos + half, item.pos + Vector2(-half.x, half.y)]
					for j in 4:
						_origin(world, corners[j - 1], corners[j], width)
			_lines.surface_end()
	_lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _paint)
	for i in area.items.size():
		var item := area.items[i]
		if selecting:
			_ring(world, item.pos, 0.46 if item.kind == "pagar" else 0.79)
			continue
		var b = area.transform_item(item)
		_ring(world, b.pos, 0.42 if b.kind == "pagar" else 0.75)
		if deleting:
			for dy in [-0.5, 0.5]:
				var arm := Vector2(0.5, dy)
				_edge(world, b.pos - arm, b.pos + arm, 0.065)
		if i == _models.size():
			var model := DynamicView.build_node(b.kind, 100.0, b.fence_span, true)
			for part in model.find_children("*", "MeshInstance3D", true, false):
				part.material_override = _tint
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_models.append(model)
			add_child(model)
		var node := _models[i]
		node.position = _ground(world, b.pos)
		if b.kind == "pagar":
			node.rotation.y = -b.fence_span.angle()
			DynamicView.fit_fence(node, world, b.pos, b.fence_span)
			node.position.y += 0.09
		else:
			node.rotation.y = b.turns * PI / 2
		node.position.y = maxf(0.35, node.position.y)
	_lines.surface_end()
