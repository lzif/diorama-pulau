extends Node
## Ambient lokal hasil sintesis kode, tanpa aset eksternal:
## ombak pantai, dengung mesin bengkel/pompa, kicau siang.
## Volume mengikuti konteks pemain. Mute mematikan semua
## audio, petunjuk visual (asap, roda gigi) tetap jalan.

const RATE := 22050
var muted := false
var _sea: AudioStreamPlayer
var _machine: AudioStreamPlayer
var _birds: AudioStreamPlayer
var _knock: AudioStreamPlayer
var _sea_target := -60.0
var _machine_target := -60.0
var _birds_target := -60.0


func _ready() -> void:
	_sea = _make_player("sea")
	_machine = _make_player("machine")
	_birds = _make_player("birds")
	_knock = AudioStreamPlayer.new()
	_knock.stream = make_knock()
	_knock.volume_db = -14.0
	add_child(_knock)
	var cfg := ConfigFile.new()
	if cfg.load("user://diorama-settings.cfg") == OK:
		muted = bool(cfg.get_value("audio", "muted", false))
	_apply_mute()


func _make_player(kind: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = make_loop(kind)
	player.volume_db = -60.0
	add_child(player)
	player.play()
	return player


## Ketuk kayu pendek saat mangkuk jatah sampai atau barter. Bus mute
## yang sama mematikan bunyi ini juga.
func play_knock() -> void:
	if _knock != null:
		_knock.play()


static func make_knock() -> AudioStreamWAV:
	var frames := int(RATE * 0.18)
	var data := PackedByteArray()
	data.resize(frames * 2)
	for i in frames:
		var t := float(i) / RATE
		var env := exp(-t * 28.0)
		var v := sin(TAU * 185.0 * t) * 0.55 * env \
			+ sin(TAU * 420.0 * t) * 0.22 * env
		data.encode_s16(i * 2,
			int(clampf(v, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	return stream


func set_muted(value: bool) -> void:
	muted = value
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "muted", muted)
	cfg.save("user://diorama-settings.cfg")
	_apply_mute()


func _apply_mute() -> void:
	AudioServer.set_bus_mute(0, muted)


## Konteks dari main tiap frame: jarak ke pantai (radius dari
## pusat), mesin terdekat jalan atau tidak, menit sim.
func set_context(radius: float, machine_running: bool,
		machine_dist: float, minute: float) -> void:
	# Ombak makin keras dekat garis pantai radius sekitar 54.
	var coast := clampf((radius - 30.0) / 24.0, 0.0, 1.0)
	_sea_target = lerpf(-34.0, -13.0, coast)
	# Mesin terdengar beda jalan vs berhenti: berhenti = senyap,
	# jalan = dengung yang melemah dengan jarak.
	_machine_target = -60.0
	if machine_running:
		var near := clampf(1.0 - machine_dist / 34.0, 0.0, 1.0)
		_machine_target = lerpf(-60.0, -16.0, near * near)
	# Kicau hanya siang, hilang malam.
	var day := 1.0 if minute > 360.0 and minute < 1080.0 else 0.0
	_birds_target = -24.0 if day > 0.0 else -60.0


func _process(delta: float) -> void:
	var w := clampf(delta * 2.2, 0.0, 1.0)
	_sea.volume_db = lerpf(_sea.volume_db, _sea_target, w)
	_machine.volume_db = lerpf(_machine.volume_db, _machine_target, w)
	_birds.volume_db = lerpf(_birds.volume_db, _birds_target, w)


## Loop PCM 16-bit hasil sintesis, ujung disambung mulus dengan
## crossfade pendek supaya tidak ada klik di titik loop.
static func make_loop(kind: String) -> AudioStreamWAV:
	var seconds := 6.0 if kind == "birds" else 4.0
	var frames := int(RATE * seconds)
	var samples := PackedFloat32Array()
	samples.resize(frames)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	match kind:
		"sea":
			var brown := 0.0
			for i in frames:
				var t := float(i) / RATE
				brown = brown * 0.985 + rng.randf_range(-1.0, 1.0) * 0.06
				var swell := 0.55 + 0.45 * sin(TAU * t / seconds * 2.0)
				samples[i] = clampf(brown * 2.6 * swell, -0.9, 0.9)
		"machine":
			for i in frames:
				var t := float(i) / RATE
				var saw := fmod(t * 55.0, 1.0) * 2.0 - 1.0
				var chuff := pow(maxf(sin(TAU * 2.0 * t), 0.0), 3.0)
				samples[i] = clampf(saw * 0.16
					+ sin(TAU * 110.0 * t) * 0.10
					+ rng.randf_range(-1.0, 1.0) * 0.10 * chuff,
					-0.9, 0.9)
		"birds":
			for chirp in 14:
				var start := int(rng.randf() * (frames - RATE / 2))
				var base := rng.randf_range(2400.0, 3800.0)
				var length := int(RATE * rng.randf_range(0.08, 0.18))
				for j in length:
					var idx := start + j
					if idx >= frames:
						break
					var t := float(j) / RATE
					var env := sin(PI * float(j) / float(length))
					var freq := base + sin(t * 40.0) * 500.0
					samples[idx] += sin(TAU * freq * t) * 0.16 * env
	# Crossfade ujung ke awal.
	var fade := RATE / 8
	for i in fade:
		var w := float(i) / float(fade)
		samples[i] = samples[i] * w + samples[frames - fade + i] * (1.0 - w)
	var data := PackedByteArray()
	data.resize(frames * 2)
	for i in frames:
		var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	# Sisakan satu sampel untuk interpolasi di ujung loop. Pada Android
	# pembaca PCM bisa meminta tetangga kanan frame terakhir. Durasi
	# putaran tetap frames dan tetangganya adalah awal putaran berikut.
	data.append_array(data.slice(0, 2))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = frames
	return stream


## Hitung konteks dari state sim dan posisi pemain.
func update_from_sim(sim: RefCounted, ppos: Vector2) -> void:
	var machine_dist := 999.0
	var machine_running := false
	for kind in ["bengkel", "sumur"]:
		for village in ["A", "B"]:
			var b = sim.world.find_kind(kind, village)
			if b == null:
				continue
			var d: float = ppos.distance_to(b.pos)
			var running: bool = bool(
				sim.workshop_by_village.get(village, false)) \
				if kind == "bengkel" else bool(
				sim.pump_by_village.get(village, false))
			if running and b.condition > 0.0 and d < machine_dist:
				machine_dist = d
				machine_running = true
	set_context(ppos.length(), machine_running, machine_dist,
		sim.minute_of_day)
