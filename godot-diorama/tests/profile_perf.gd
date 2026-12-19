extends SceneTree
## Profiling terukur skenario tetap: kamera karakter di desa A,
## 20 frame pemanasan lalu 60 frame sampel Performance monitor.
## Jalankan dengan rendering asli (xvfb), bukan --headless,
## supaya draw call dan primitif nyata.

var _frames := 0
var _samples := 0
var _sum := {}
var _max_frame_ms := 0.0
var _scene: Node

const Ui = preload("res://tests/ui_tools.gd")
const WARMUP := 20
const SAMPLES := 60
const MONITORS := {
	"fps": Performance.TIME_FPS,
	"process_ms": Performance.TIME_PROCESS,
	"physics_ms": Performance.TIME_PHYSICS_PROCESS,
	"nodes": Performance.OBJECT_NODE_COUNT,
	"objects": Performance.OBJECT_COUNT,
	"draw_calls": Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME,
	"primitives": Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME,
	"objects_drawn": Performance.RENDER_TOTAL_OBJECTS_IN_FRAME,
}


func _initialize() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	_scene = scene
	for key in MONITORS:
		_sum[key] = 0.0


func _process(delta: float) -> bool:
	if _samples >= SAMPLES:
		return false
	_frames += 1
	if _frames == 2:
		# Kamera karakter menghadap desa, skenario sama tiap run.
		_scene._player.position = Vector3(-19.5, 4.2, -0.5)
		_scene._camera_rig.yaw = 2.65
		_scene._camera_rig.zoom_t = 1.0
		_scene._camera_rig.set_preset("karakter")
	if _frames <= WARMUP:
		return false
	_samples += 1
	_max_frame_ms = maxf(_max_frame_ms, delta * 1000.0)
	for key in MONITORS:
		var v = Performance.get_monitor(MONITORS[key])
		if key.ends_with("_ms"):
			v *= 1000.0
		_sum[key] += v
	if _samples >= SAMPLES:
		print("PROFILE renderer=", RenderingServer.get_current_rendering_method())
		for key in MONITORS:
			print("PROFILE %s=%.2f" % [key, _sum[key] / _samples])
		print("PROFILE max_frame_ms=%.2f" % _max_frame_ms)
		_finish.call_deferred()
	return false


func _finish() -> void:
	await Ui.release_scene(_scene)
	quit()
