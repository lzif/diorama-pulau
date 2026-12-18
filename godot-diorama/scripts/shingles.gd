extends RefCounted
## Atap sirap bersusun. Kurva pelana, sambungan selang-seling, lis
## ujung dan nok memakai profil yang sama, dari sumur sampai bengkel.

const WALNUT := Color("58382f")
const HONEY := Color("ca8952")


static func _point(side: float, t: float, size: Vector3, y: float) -> Vector3:
	return Vector3(side * t * size.x * 0.5, y + size.y * pow(1.0-t, 1.32), 0)


static func roof(m, y: float, size: Vector3, paint: Color, wall: Color,
		rows := 5, columns := 7, trim := HONEY) -> void:
	var half := size.z * 0.5
	var gable := Vector3.BACK * (half - 0.34)
	var w := size.z / columns
	var scale := clampf(size.x / 4.4, 0.55, 1.3)
	for side: float in [-1.0, 1.0]:
		var across := Vector3.BACK * side
		for row in rows:
			var a := _point(side, float(row) / rows, size, y)
			var b := _point(side, float(row + 1) / rows, size, y)
			var t := a.direction_to(b)
			var up := across.cross(t)
			var rim := across * half
			# Panel penutup loteng dan plafon teduh di bawah sirap.
			var foot := Vector3(a.x, y, 0)
			var bottom := Vector3(b.x, y, 0)
			var points := PackedVector3Array([foot, bottom, b, a] if row < rows-1 else [foot,b,a])
			if side < 0:
				points.reverse()
			for j in points.size():
				points[j] += gable
			m.cut(points, gable*2, wall)
			m.cut([a-rim, a+rim, b+rim, b-rim], Vector3.UP*0.105*scale, WALNUT)
			# Tiap sirap maju sedikit melewati baris di bawahnya.
			for col in columns + row % 2:
				var z := (col - 0.5 * (row % 2))*w - half
				var lo := across * (maxf(z, -half) + 0.004)
				var hi := across * (minf(z+w, half) - 0.004)
				var toe := b + up * (0.108*scale) + t*(0.075*scale)
				var tip := a + up * (0.036*scale) - t*(0.015*scale)
				var r := 0.063 * scale
				var dye := paint.lightened(0.024 * ((col*7+row*3)%5)).darkened(
					0.017 * ((col*3+row)%4))
				m.cut([tip+lo, tip+hi, toe+hi-t*r, toe+hi-across*r,
					toe+lo+across*r, toe+lo-t*r], up*(0.085*scale), dye, false)
			for end: float in [-1.0,1.0]:
				var offset := end*(rim+across*0.02) + up*(0.014*scale)
				m.beam(a+offset-t*0.04, b+offset+t*0.04, 0.265*scale, 0.125*scale, trim)
		m.beam(Vector3(side*size.x*0.5,y-0.055,-half),
			Vector3(side*size.x*0.5,y-0.055,half), 0.2*scale, 0.17*scale, WALNUT)
	for i in columns:
		m.post(Vector3(0, y+size.y+0.04, w*(i+0.5)-half), 0.167*scale,
			w+0.02, paint.darkened(0.2-0.04*(i%2)), 8, Basis(Vector3.RIGHT, PI*0.5))
	for z in [-half-0.035, half+0.035]:
		m.post(Vector3(0,y+size.y+0.04,z), 0.18*scale, 0.19*scale,
			trim, 8, Basis(Vector3.RIGHT, PI*0.5))
