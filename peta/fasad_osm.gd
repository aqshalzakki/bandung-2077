extends RefCounted
## Profil fasad OSM, dibuat dari tapak peta dan ornamen yang dibatch.

const WARNA := ["d4c7a8", "aebfc7", "c6af8f", "758e8b", "af8790", "bbad9d"]

static func bulatkan(poly: PackedVector2Array, radius: float) -> PackedVector2Array:
	if radius <= 0.0:
		return poly
	var arah := -1.0 if Geometry2D.is_polygon_clockwise(poly) else 1.0
	var hasil := PackedVector2Array()
	for i in poly.size():
		var p := poly[i]
		var a := poly[posmod(i - 1, poly.size())]
		var b := poly[(i + 1) % poly.size()]
		var besar := minf(radius, minf(p.distance_to(a), p.distance_to(b)) * 0.26)
		if (p - a).cross(b - p) * arah <= 0.02 or besar < 0.12:
			hasil.append(p)
			continue
		var awal := p.move_toward(a, besar)
		var akhir := p.move_toward(b, besar)
		for j in 5:
			var t := j / 4.0
			hasil.append(awal.lerp(p, t).lerp(p.lerp(akhir, t), t))
	return hasil

static func ornamen(detail, f: Transform3D, lebar: float, tinggi: float, gaya: int) -> void:
	if lebar < 1.05:
		return
	var warna: String = WARNA[gaya]
	var lis := [0.19, 0.26, 0.12, 0.27, 0.16, 0.33]
	detail.kotak(f, "dinding", Vector3(0, tinggi + 0.09, -0.055),
		Vector3(lebar, lis[gaya], 0.15), warna)
	if lebar < 2.2:
		return
	match gaya:
		0, 2, 5:
			for ujung in [-0.44, 0.44]:
				detail.kotak(f, "dinding", Vector3(lebar * ujung, (tinggi + 3.4) * 0.5, 0.04),
					Vector3(0.16 if gaya != 5 else 0.36, tinggi - 3.38, 0.14), warna)
		1, 3, 4:
			var y := 4.2
			while y < tinggi - 0.25:
				detail.kotak(f, "dinding", Vector3(0, y, 0.05), Vector3(lebar, 0.16, 0.20), warna)
				y += 2.7 if gaya == 1 else 3.1

static func atap(detail, titik: Vector2, tinggi: float, ukuran: float, gaya: int) -> void:
	var transform := Transform3D(Basis.IDENTITY, Vector3(titik.x, tinggi, titik.y))
	match gaya:
		0, 2:
			detail.kotak(transform, "genteng", Vector3(0, ukuran * 0.17, 0),
				Vector3(ukuran, ukuran * 0.36, ukuran * 0.92), "b46b43" if gaya == 0 else "963f32")
		1, 3:
			for i in 2:
				var w := ukuran * (1.0 - i * 0.27)
				detail.kotak(transform, "dinding", Vector3(0, 0.19 + i * 0.38, 0),
					Vector3(w, 0.38, w * 0.69), WARNA[gaya])
		4, 5:
			detail.kotak(transform, "dinding", Vector3(0, 0.45, 0), Vector3(ukuran, 0.9, ukuran * 0.66), WARNA[gaya])
			detail.kotak(transform, "dinding", Vector3(0, 0.99, 0), Vector3(ukuran * 0.71, 0.20, ukuran * 0.5), "505565")

static func lebar_toko(muka: float, seed: int) -> Array[float]:
	var sisa := muka - 0.19
	var hasil: Array[float] = []
	while sisa >= 3.0:
		var w := minf(sisa, 3.4 + posmod(seed + hasil.size() * 41, 48) * 0.11)
		if sisa - w - 0.32 < 3.0:
			w = minf(9.0, sisa)
		hasil.append(w)
		sisa -= w + 0.32
	return hasil
