extends Node3D
## Kamera diorama: zoom mulus dewa <-> karakter, orbit seret, cubit zoom.
## Tabrakan kamera: raycast fisika dari target ke posisi kamera yang
## diinginkan, kamera ditarik mendekat sebelum menembus terrain/bangunan,
## plus lantai minimum di atas terrain dan fade atap penghalang.

const Geo = preload("res://scripts/geo.gd")

var target_node: Node3D
var roofs: Array = []
## Heightfield data dunia untuk lantai minimum kamera.
var world_data: RefCounted = null


func _ground_y(x: float, z: float) -> float:
	return world_data.height_at(x, z) if world_data != null \
		else Geo.height_at(x, z)
var yaw := 0.75
var sensitivity := 1.0
var pitch_extra := 0.0
var zoom_t := 0.0  # 0 = dewa, 1 = karakter
var _zoom_goal := 0.0
var _camera: Camera3D
var _smooth_target := Vector3(0, 3, 0)
var _smooth_dist := 128.0
var _clearance_pitch := 0.0
var _touches: Dictionary = {}
var _pinch_dist := 0.0
var _dragging := false
## True saat analog HUD dipegang: seret satu jari lain tidak
## boleh memutar kamera liar, cubit dua jari tetap zoom.
var joystick_active := false
var ghost_drag := false
var _joystick_was_active := false
var joystick_pos := Vector2.ZERO


## Satu langkah cubit: jarak dua jari berubah, zoom mengikuti.
static func pinch_goal(goal: float, prev_dist: float,
		cur_dist: float) -> float:
	if prev_dist <= 0.0:
		return goal
	return clampf(goal + (cur_dist - prev_dist) * 0.0022, 0.0, 1.0)


static func god_distance(aspect: float) -> float:
	# Pada FOV vertikal 50°, setengah lebar layar di bidang fokus
	# adalah jarak × tan(25°) × aspek. Sisakan laut di luar radius 56.
	var base := 130.0 * clampf(1.7778 / maxf(aspect, 0.4), 1.0, 1.55)
	return maxf(base, 132.0 / maxf(aspect, 0.4))


func _ready() -> void:
	_camera = Camera3D.new()
	_camera.fov = 50.0
	_camera.near = 0.12
	_camera.far = 520.0
	add_child(_camera)
	_camera.current = true


func set_preset(mode: String) -> void:
	_zoom_goal = 1.0 if mode == "karakter" else 0.0
	if mode == "dewa":
		pitch_extra = 0.0


## Titik yang disetujui pemain berada di depan badan. Dekatkan
## kamera sebelum jeda membekukannya, termasuk dari pandangan Dewa.
func frame_build(facing: Vector2) -> void:
	set_preset("karakter")
	zoom_t = 1.0
	yaw = atan2(-facing.x, -facing.y)
	pitch_extra = 0.24
	_process(1.0)
	frame_bottom_sheet()


func frame_bottom_sheet() -> void:
	# Sisakan ruang untuk kaki pemain di atas kisi Bangun dan Kuasa.
	_camera.v_offset = -minf(1.15, _smooth_dist * .125)


## Geser bingkai proyeksi selama panel menutup bagian kanan.
## Titik kamera tetap agar dinding dan benda di depannya tidak berubah.
func frame_sheet(point: Vector3) -> void:
	if _camera.is_position_behind(point):
		return
	var vp := get_viewport().get_visible_rect().size
	var x := _camera.unproject_position(point).x
	if x < vp.x * 0.38 or x > vp.x:
		return
	# h_offset menggeser bingkai tanpa mengganti mode proyeksi.
	# set_frustum sinkron di tengah input sentuh dicurigai memicu
	# force close driver Vulkan HP saat lembar sasaran dibuka.
	if not is_finite(x) or vp.y <= 0.0:
		return
	_camera.h_offset = clampf((x - vp.x * 0.26) / vp.y * 3.0, -1.8, 1.8)
	if target_node:
		var player := target_node.global_position + Vector3.UP
		var depth := -(_camera.global_transform.affine_inverse() * player).z
		if depth > 0.0:
			var excess := _camera.unproject_position(player).x - vp.x * .49
			var margin := excess / vp.y * 2.0 * depth * tan(deg_to_rad(_camera.fov * .5))
			_camera.h_offset = minf(2.6, _camera.h_offset + maxf(0.0, margin))


func clear_frame() -> void:
	_camera.h_offset = 0.0
	_camera.v_offset = 0.0
	if _camera.projection == Camera3D.PROJECTION_FRUSTUM:
		_camera.set_perspective(_camera.fov, _camera.near, _camera.far)


func cancel_gesture() -> void:
	_touches.clear()
	_pinch_dist = 0.0
	_dragging = false
	joystick_active = false
	_joystick_was_active = false


## Jari yang mulai di dunia bisa lepas di atas Control. Bersihkan
## sebelum GUI mengonsumsi pelepasan agar cubit berikut tidak macet.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and (not event.pressed or event.canceled):
		if _touches.erase(event.index):
			_pinch_dist = 0.0
	elif event is InputEventMouseButton and not event.pressed \
			and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_dragging = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom_goal = clampf(_zoom_goal + 0.09, 0.0, 1.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom_goal = clampf(_zoom_goal - 0.09, 0.0, 1.0)
		elif mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = mb.pressed
	elif event is InputEventMouseMotion and _dragging and not ghost_drag:
		var mm := event as InputEventMouseMotion
		yaw -= mm.relative.x * 0.0052 * sensitivity
		pitch_extra = clampf(pitch_extra + mm.relative.y * 0.0035 * sensitivity, -0.42, 0.42)
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and not st.canceled:
			_touches[st.index] = st.position
			# Pasangan jari berubah, baseline cubit lama tidak berlaku.
			_pinch_dist = 0.0
		else:
			_touches.erase(st.index)
			_pinch_dist = 0.0
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if not _touches.has(sd.index):
			return
		_touches[sd.index] = sd.position
		if _touches.size() >= 2:
			var pts: Array = _touches.values()
			var d: float = (pts[0] as Vector2).distance_to(pts[1] as Vector2)
			_zoom_goal = pinch_goal(_zoom_goal, _pinch_dist, d)
			_pinch_dist = d
		elif _touches.size() == 1 and not joystick_active and not ghost_drag:
			yaw -= sd.relative.x * 0.0052 * sensitivity
			pitch_extra = clampf(pitch_extra + sd.relative.y * 0.0035 * sensitivity, -0.42, 0.42)


func _process(delta: float) -> void:
	if joystick_active != _joystick_was_active:
		# Joystick mulai atau berhenti mengubah definisi pasangan
		# cubit. Tanpa reset, jarak pasangan baru dibandingkan ke
		# baseline lama dan zoom melompat.
		_pinch_dist = 0.0
		_joystick_was_active = joystick_active
	# Cubit sambil joystick dipegang: jari joystick tidak pernah
	# sampai ke kamera karena HUD menanganinya, jadi posisinya
	# jadi jangkar dan satu jari kamera lain yang bergerak.
	if joystick_active and _touches.size() == 1:
		var other: Vector2 = _touches.values()[0]
		var d = other.distance_to(joystick_pos)
		_zoom_goal = pinch_goal(_zoom_goal, _pinch_dist, d)
		_pinch_dist = d
	elif joystick_active and _touches.is_empty():
		_pinch_dist = 0.0
	zoom_t = lerpf(zoom_t, _zoom_goal, clampf(delta * 3.2, 0.0, 1.0))
	var ease_t := zoom_t * zoom_t * (3.0 - 2.0 * zoom_t)
	# Perspektif memperbesar pantai terdekat. Bidik sedikit ke sana
	# agar garis air tetap punya ruang di kedua sisi gambar.
	var god_target := Vector3(sin(yaw) * 8.0, 2.5, cos(yaw) * 8.0)
	var char_target := god_target
	if target_node != null:
		char_target = target_node.global_position + Vector3(0, 1.35, 0)
	var wanted_target := god_target.lerp(char_target, ease_t)
	_smooth_target = _smooth_target.lerp(wanted_target, clampf(delta * 7.0, 0, 1))
	# Pandangan dewa memuat seluruh pulau di 16:9, tidak terpotong HUD.
	var vp := get_viewport().get_visible_rect().size
	var aspect := vp.x / maxf(vp.y, 1.0)
	# Beri ruang untuk ujung pagar saat digeser ke samping pada layar tegak.
	_camera.fov = clampf(40.0 / maxf(aspect, 0.4), 50.0, 86.0) if ghost_drag else 50.0
	var wanted_dist := lerpf(god_distance(aspect), 9.5, pow(ease_t, 0.85))
	var pitch := lerpf(0.92, 0.50, ease_t) + pitch_extra
	pitch = clampf(pitch, 0.16, 1.32)
	var flat := Vector3(sin(yaw), 0, cos(yaw))
	var dir := flat * cos(pitch) + Vector3.UP * sin(pitch)
	# Titik bidik Dewa bisa di bawah bukit atau di dalam bangunan.
	# Saat mengamati pulau, hal di titik itu tidak boleh menarik kamera.
	var allowed_dist := wanted_dist
	# Atap sumur menjorok melewati collider. Periksa juga garis dari
	# kaki agar kamera tidak lolos tepat di atas dinding lalu tertutup.
	var lift := 0.0
	if ease_t > 0.9:
		allowed_dist = _clear_distance(_smooth_target, dir, wanted_dist)
		var near_dist := minf(allowed_dist,
			_clear_distance(_smooth_target - Vector3.UP * 1.1, dir, 5.5))
		# Naik mengikuti jarak dinding tanpa mengubah arah stik atau
		# sudut pilihan pemain. Turun perlahan saat jalan terbuka lagi.
		if near_dist < 5.5:
			var rise := atan2(4.5, near_dist * cos(pitch))
			lift = maxf(0.0, rise - pitch) * smoothstep(5.5, 3.5, near_dist)
	# Batasi juga kenaikan. Raycast di bawah tetap membatasi jarak di setiap sudut antara.
	var lift_speed := 3.0 if lift > _clearance_pitch else 2.5
	_clearance_pitch = move_toward(_clearance_pitch, lift, delta * lift_speed)
	if _clearance_pitch > 0.0:
		pitch = minf(pitch + _clearance_pitch, 1.5)
		dir = flat * cos(pitch) + Vector3.UP * sin(pitch)
		if ease_t > 0.9:
			allowed_dist = _clear_distance(_smooth_target, dir, wanted_dist)
	allowed_dist = maxf(allowed_dist, 1.15)
	# Damping hanya saat menjauh.
	_smooth_dist = lerpf(_smooth_dist, allowed_dist, clampf(delta * 5.0, 0, 1))
	# Jangan pernah melewati jarak aman hasil raycast walau damping
	# belum sampai, itu yang bikin kamera sempat di dalam mesh.
	_smooth_dist = minf(_smooth_dist, allowed_dist)
	var cam_pos := _smooth_target + dir * _smooth_dist
	cam_pos = _lift_above_terrain(_smooth_target, cam_pos)
	_camera.global_position = cam_pos
	_camera.look_at(_smooth_target, Vector3.UP)
	# Fade hanya saat kamera benar-benar terdesak dekat karakter.
	# Kalau kamera masih jauh, tabrakan sudah menariknya sebelum
	# bangunan dan karakter tetap terlihat tanpa fade.
	var allow_fade := _smooth_dist < 4.2
	_update_roof_fade(_smooth_target, cam_pos, delta, allow_fade)


func _clear_distance(origin: Vector3, dir: Vector3, length: float) -> float:
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * length, 2)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return length
	return maxf(0.0, origin.distance_to(hit.position) - 0.55)


## Angkat kamera sampai seluruh segmen target ke kamera berada di atas
## terrain, bukan cuma titik kameranya. Tanpa ini kamera di lereng
## curam bisa berakhir di dalam tanah dan layar penuh satu warna.
func _lift_above_terrain(from: Vector3, cam_pos: Vector3) -> Vector3:
	var pos := cam_pos
	for attempt in 4:
		var worst := 0.0
		var steps := 14
		for i in range(2, steps + 1):
			var t := float(i) / float(steps)
			var p := from.lerp(pos, t)
			var floor_y := maxf(_ground_y(p.x, p.z), 0.0) + 0.55
			worst = maxf(worst, floor_y - p.y)
		if worst <= 0.0:
			break
		pos.y += worst + 0.08
	var floor_y := maxf(_ground_y(pos.x, pos.z), 0.0) + 1.15
	pos.y = maxf(pos.y, floor_y)
	return pos


## Fade seluruh bangunan yang menghalangi segmen target ke kamera,
## bukan cuma atapnya. Pakai transparency per GeometryInstance3D
## supaya material bersama tidak ikut transparan di bangunan lain,
## dan material atap tidak perlu mode alpha permanen yang bikin
## sorting tembus pandang dan z-fighting.
func _update_roof_fade(from: Vector3, to: Vector3, delta: float,
		allow_fade: bool) -> void:
	for entry in roofs:
		var center: Vector3 = entry["center"]
		var half: Vector3 = entry["half"]
		var blocking := allow_fade and _segment_hits_aabb(from, to, center - half, center + half)
		var nodes: Array = entry.get("nodes", [])
		if nodes.is_empty() and entry.has("node"):
			nodes = [entry["node"]]
		for node in nodes:
			var mi := node as MeshInstance3D
			if mi == null or not is_instance_valid(mi):
				continue
			var target := 0.65 if blocking else 0.0
			mi.transparency = lerpf(mi.transparency, target,
				clampf(delta * 10.0, 0, 1))
			if mi.transparency < 0.01:
				mi.transparency = 0.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
				if mi.transparency > 0.4 \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _segment_hits_aabb(from: Vector3, to: Vector3,
		box_min: Vector3, box_max: Vector3) -> bool:
	var dir := to - from
	var t_min := 0.0
	var t_max := 1.0
	for axis in 3:
		var o: float = from[axis]
		var d: float = dir[axis]
		if absf(d) < 0.00001:
			if o < box_min[axis] or o > box_max[axis]:
				return false
		else:
			var t1 := (box_min[axis] - o) / d
			var t2 := (box_max[axis] - o) / d
			if t1 > t2:
				var tmp := t1
				t1 = t2
				t2 = tmp
			t_min = maxf(t_min, t1)
			t_max = minf(t_max, t2)
			if t_min > t_max:
				return false
	# Hanya fade kalau penghalang benar-benar di antara target dan kamera,
	# bukan tepat di target atau di belakang kamera.
	return t_max > 0.04 and t_min < 0.96
