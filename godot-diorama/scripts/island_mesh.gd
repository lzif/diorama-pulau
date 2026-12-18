extends "res://scripts/timber.gd"
## Bentuk bebas, gelang asimetris dan batang bertumpu pada penampung
## bidang berindeks yang sama dengan kayu pahat bangunan.

func tri(a: Vector3, b: Vector3, c: Vector3, paint: Color) -> void:
	if not (b - a).cross(c - a).is_zero_approx():
		face([a, b, c], paint)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, paint: Color) -> void:
	# Pisahkan bidang bila empat titik tidak sebidang (alur daun dan medan).
	var normal := (b - a).cross(c - a)
	if normal.is_zero_approx() or absf(normal.dot(d - a)) > 0.00001:
		tri(a, b, c, paint)
		tri(a, c, d, paint)
	else:
		face([a, b, c, d], paint)


## Hubungkan dua gelang berurutan. Arah simpul tiap gelang dari +X ke +Z.
func join(lo: PackedVector3Array, hi: PackedVector3Array, paint: Color) -> void:
	for i in lo.size():
		var j := (i + 1) % lo.size()
		quad(lo[i], hi[i], hi[j], lo[j], paint)


func cap(ring: PackedVector3Array, paint: Color) -> void:
	for i in range(2, ring.size()):
		tri(ring[0], ring[i], ring[i - 1], paint)


func ring(p: Vector3, rx: float, rz: float, sides: int,
		yaw := 0.0) -> PackedVector3Array:
	var points := PackedVector3Array()
	for i in sides:
		var a := TAU * i / sides + yaw
		points.append(p + Vector3(cos(a) * rx, 0, sin(a) * rz))
	return points


## Ranting, tangkai, tali dan tiang miring dengan penampang menirus.
func rod(a: Vector3, b: Vector3, r: float, tip: float, paint: Color,
		sides := 6) -> void:
	var xf := Basis(Quaternion(Vector3.UP, (b - a).normalized()))
	turn(a, [Vector2(r, 0), Vector2(tip, a.distance_to(b))], paint, sides, xf)
