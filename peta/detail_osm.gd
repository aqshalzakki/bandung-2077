extends "res://bentuk.gd"
## Detail OSM dalam batch yang sama dengan props Gang Braga.
const DETAIL := preload("res://komponen/DetailGang.tscn")
const PRESET := preload("res://peta/preset_osm.gd")
const INTI := Rect2(-18, -34, 60, 67)
const TOKO := ["KOPI", "OPTIK", "ROTI", "APOTEK", "RADIO", "BATIK", "BUKU", "WARUNG", "SERVIS", "GALERI"]
const CAT := ["52304e", "25485b", "583f35", "35453e"]
const NAMA_USAHA := ["KOPI SELA", "OPTIK LOKA", "ROTI RONA", "APOTEK ARA", "RADIO JEDA", "BATIK ARUN", "BUKU TEMU", "WARUNG PENDAR", "SERVIS KALA", "GALERI RUPA"]
const KAYU := "785444"
const BESI := "384657"

var detail
var calon_jalan := PackedVector3Array()
var calon_toko := PackedVector3Array()
var warna_toko := {}
var ruas: Array[Vector4] = []
var lebar_ruas := PackedFloat32Array()
var tapak_gedung: Array[PackedVector2Array] = []
var zona_larangan: Array[Vector3] = []
var benda_terpasang: Array[Vector3] = []
var sel_perabot := {}
var jumlah_toko := 0

func mulai() -> void:
	benda_terpasang.clear()
	detail = DETAIL.instantiate()
	add_child(detail)

func catat_jalan(a: Vector3, b: Vector3, setengah: float) -> void:
	ruas.append(Vector4(a.x, a.z, b.x, b.z))
	lebar_ruas.append(setengah)

func aman(p: Vector3) -> bool:
	var titik := Vector2(p.x, p.z)
	if INTI.grow(0.5).has_point(titik):
		return false
	for i in ruas.size():
		var r := ruas[i]
		var dekat := Geometry2D.get_closest_point_to_segment(titik, Vector2(r.x, r.y), Vector2(r.z, r.w))
		if titik.distance_squared_to(dekat) < pow(lebar_ruas[i] + 0.18, 2):
			return false
	for tapak in tapak_gedung:
		if Geometry2D.is_point_in_polygon(titik, tapak):
			return false
	return true

func aman_ruang(p: Vector3, radius: float) -> bool:
	if not aman(p):
		return false
	var r_tepi := radius * 0.85
	for d in [Vector3(r_tepi, 0.0, 0.0), Vector3(-r_tepi, 0.0, 0.0), Vector3(0.0, 0.0, r_tepi), Vector3(0.0, 0.0, -r_tepi)]:
		if not aman(p + d):
			return false
	var p2 := Vector2(p.x, p.z)
	for zona in zona_larangan:
		if p2.distance_squared_to(Vector2(zona.x, zona.y)) < pow(radius + zona.z, 2):
			return false
	for benda in benda_terpasang:
		if p2.distance_squared_to(Vector2(benda.x, benda.y)) < pow(radius + benda.z, 2):
			return false
	return true

func daftar_benda(p: Vector3, radius: float) -> void:
	benda_terpasang.append(Vector3(p.x, p.z, radius))

func tepi_jalan(a: Vector3, b: Vector3, setengah: float) -> void:
	var panjang := a.distance_to(b)
	if panjang < 2.0:
		return
	var u := a.direction_to(b)
	var kanan := Vector3(-u.z, 0, u.x)
	var rot := Vector3(0, atan2(u.x, u.z), 0)
	var jumlah := maxi(1, roundi(panjang / PRESET.JARAK_TIANG))
	for i in jumlah:
		var tengah := a.lerp(b, (i + 0.5) / jumlah)
		var sisi := 1.0 if posmod(floori(tengah.x / 18.0) + floori(tengah.z / 18.0), 2) == 0 else -1.0
		for tanda_sisi in [sisi, -sisi]:
			var s_sign := float(tanda_sisi)
			var p: Vector3 = tengah + kanan * s_sign * (setengah + 0.65)
			var sel := Vector2i(floori(p.x / 11.0), floori(p.z / 11.0))
			if sel_perabot.has(sel) or not aman_ruang(p, 0.75):
				continue
			sel_perabot[sel] = true
			var heritage := setengah >= 3.0 or (p.z >= 25.0 and p.z <= 520.0 and p.x >= -460.0 and p.x <= 180.0)
			if heritage:
				lampu_klasik_bandung(p, -kanan * s_sign)
			else:
				lampu_jalan(p, -kanan * s_sign)
			daftar_benda(p, 0.75)

			if setengah >= 3.5 and p.z >= 330.0 and p.z <= 505.0 and p.x >= -460.0 and p.x <= 80.0:
				for geser_u in [-1.4, 6.2]:
					var bola_pos := p + u * float(geser_u)
					if aman_ruang(bola_pos, 0.65):
						bola_batu_asia_afrika(bola_pos)
						daftar_benda(bola_pos, 0.65)

			var di_braga_osm := p.x >= 10.0 and p.x <= 125.0 and p.z >= 32.0 and p.z <= 285.0
			if di_braga_osm:
				var bol_pos := p - u * 1.3
				if aman_ruang(bol_pos, 0.50):
					bollard_klasik(bol_pos)
					daftar_benda(bol_pos, 0.50)
				var spot: Vector3 = p - u * 3.4 + kanan * s_sign * 0.45
				if aman_ruang(spot, 1.20):
					if posmod(floori(p.z / 12.0), 2) == 0:
						lapak_lukisan(spot, -kanan * s_sign, u)
					else:
						meja_kafe(spot, rot.y)
					daftar_benda(spot, 1.20)

			var bangku := p + u * 2.3
			if aman_ruang(bangku, 1.15):
				var f_bangku := Transform3D(Basis.from_euler(rot), bangku)
				kotak(f_bangku, "dinding", Vector3(0.0, 0.54, 0.0), Vector3(0.48, 0.09, 1.6), KAYU)
				kotak(f_bangku, "dinding", Vector3(-0.22 * s_sign, 0.78, 0.0), Vector3(0.09, 0.43, 1.6), KAYU)
				for kaki in [-0.58, 0.58]:
					kotak(f_bangku, "dinding", Vector3(0.0, 0.29, kaki), Vector3(0.26, 0.46, 0.26), BESI)
				daftar_benda(bangku, 1.15)

			if setengah >= 3.0:
				var perabot_pos := p + u * 4.5
				if aman_ruang(perabot_pos, 0.90):
					var pola := posmod(sel.x + sel.y, 3)
					if pola == 0:
						tempat_sampah_pilah(perabot_pos, rot.y)
						daftar_benda(perabot_pos, 0.90)
					elif pola == 1:
						planter_bunga(perabot_pos, rot.y)
						daftar_benda(perabot_pos, 0.90)

			var pohon: Vector3 = p + u * 6.6 + kanan * s_sign * 0.55
			if aman_ruang(pohon, 1.50):
				tanam(pohon)
				daftar_benda(pohon, 1.50)
			elif not di_braga_osm:
				var pohon_cad := p - u * 3.4 + kanan * s_sign * 0.55
				if aman_ruang(pohon_cad, 1.50):
					tanam(pohon_cad)
					daftar_benda(pohon_cad, 1.50)

			if setengah >= 2.3 and panjang >= 9.0 and (i % 2 == 0):
				kabel(tengah + Vector3.UP * 5.0, kanan, setengah + 0.65)
			break

func lampu_jalan(p: Vector3, arah: Vector3) -> void:
	# Siluet LampuJalan dari batch DetailGang. Bohlam tetap menyala saat jauh.
	var ujung := p + arah * 1.04 + Vector3.UP * 4.42
	detail.link(Transform3D.IDENTITY, "tabung", p, p + Vector3.UP * 4.6, 0.12, BESI)
	detail.link(Transform3D.IDENTITY, "tabung", p + Vector3.UP * 4.55, ujung + Vector3.UP * 0.13, 0.095, BESI)
	kotak(Transform3D.IDENTITY, "dinding", ujung + Vector3.UP * 0.12, Vector3(0.48, 0.16, 0.43), "202935")
	kotak(Transform3D.IDENTITY, "led", ujung, Vector3(0.37, 0.05, 0.35), "ffe2aa")
	calon_jalan.append(ujung - Vector3.UP * 0.2)

func lampu_klasik_bandung(p: Vector3, arah: Vector3) -> void:
	# Lampu PJU besi cor klasik khas Jalan Braga, Asia Afrika, dan Alun-Alun.
	kotak(Transform3D.IDENTITY, "dinding", p + Vector3.UP * 0.27, Vector3(0.36, 0.55, 0.36), "1c222b")
	kotak(Transform3D.IDENTITY, "dinding", p + Vector3.UP * 0.58, Vector3(0.26, 0.12, 0.26), "242b36")
	detail.link(Transform3D.IDENTITY, "tabung", p + Vector3.UP * 0.55, p + Vector3.UP * 4.55, 0.11, "1c222b")
	var siku := p + arah * 0.42 + Vector3.UP * 4.35
	var ujung := p + arah * 1.05 + Vector3.UP * 4.46
	detail.link(Transform3D.IDENTITY, "tabung", p + Vector3.UP * 4.10, siku, 0.07, "1c222b")
	detail.link(Transform3D.IDENTITY, "tabung", siku, ujung, 0.065, "1c222b")
	detail.link(Transform3D.IDENTITY, "tabung", p + Vector3.UP * 4.52, p + arah * 0.55 + Vector3.UP * 4.52, 0.045, "b89554")
	kotak(Transform3D.IDENTITY, "dinding", ujung + Vector3.UP * 0.02, Vector3(0.34, 0.10, 0.34), "1c222b")
	kotak(Transform3D.IDENTITY, "led", ujung - Vector3.UP * 0.12, Vector3(0.24, 0.22, 0.24), "ffe2aa")
	kotak(Transform3D.IDENTITY, "dinding", ujung - Vector3.UP * 0.24, Vector3(0.18, 0.05, 0.18), "1c222b")
	calon_jalan.append(ujung - Vector3.UP * 0.3)

func bola_batu_asia_afrika(p: Vector3) -> void:
	kotak(Transform3D.IDENTITY, "dinding", p + Vector3.UP * 0.16, Vector3(0.42, 0.32, 0.42), "2a2e36")
	kotak(Transform3D.IDENTITY, "dinding", p + Vector3.UP * 0.33, Vector3(0.46, 0.04, 0.46), "c9a252")
	kotak(Transform3D.IDENTITY, "daun", p + Vector3.UP * 0.56, Vector3(0.56, 0.56, 0.56), "3e424a")

func bollard_klasik(p: Vector3) -> void:
	detail.link(Transform3D.IDENTITY, "tabung", p, p + Vector3.UP * 0.68, 0.11, "1c2129")
	kotak(Transform3D.IDENTITY, "dinding", p + Vector3.UP * 0.55, Vector3(0.14, 0.04, 0.14), "c8a052")
	kotak(Transform3D.IDENTITY, "daun", p + Vector3.UP * 0.72, Vector3(0.15, 0.15, 0.15), "28303b")

func lapak_lukisan(p: Vector3, hadap: Vector3, u: Vector3) -> void:
	var yaw := atan2(hadap.x, hadap.z)
	var rot := Vector3(-0.14, yaw, 0.0)
	var aksen := ["e85d4a", "36b8c4", "ebb938", "8f5cd9", "52b86a"]
	for i in 3:
		var pos := p + u * ((i - 1) * 0.68) + Vector3.UP * 0.46
		detail.piece(Transform3D.IDENTITY, "dinding", pos, Vector3(0.60, 0.80, 0.05), "4e3524", rot)
		detail.piece(Transform3D.IDENTITY, "poster", pos + hadap * 0.032, Vector3(0.52, 0.72, 1.0),
			aksen[i % aksen.size()], rot, Color(i % 3, fmod(i * 0.31, 0.5), 0.55, 0.0))

func meja_kafe(p: Vector3, yaw: float) -> void:
	var f := Transform3D(Basis(Vector3.UP, yaw), p)
	detail.link(f, "tabung", Vector3.ZERO, Vector3(0.0, 0.72, 0.0), 0.08, "1e242d")
	kotak(f, "dinding", Vector3(0.0, 0.03, 0.0), Vector3(0.36, 0.05, 0.36), "1e242d")
	detail.piece(f, "tabung", Vector3(0.0, 0.73, 0.0), Vector3(0.56, 0.05, 0.56), "6e4a35")
	kotak(f, "led", Vector3(0.0, 0.83, 0.0), Vector3(0.10, 0.12, 0.10), "ffd088")
	for sz in [-0.48, 0.48]:
		kotak(f, "dinding", Vector3(0.0, 0.44, sz), Vector3(0.34, 0.05, 0.34), "5c3d2c")
		detail.link(f, "tabung", Vector3(0.0, 0.0, sz), Vector3(0.0, 0.44, sz), 0.06, "1e242d")
		kotak(f, "dinding", Vector3(0.0, 0.66, sz * 1.32), Vector3(0.34, 0.40, 0.05), "5c3d2c")

func tempat_sampah_pilah(p: Vector3, yaw: float) -> void:
	var f := Transform3D(Basis(Vector3.UP, yaw), p)
	kotak(f, "dinding", Vector3(0.0, 0.06, 0.0), Vector3(0.30, 0.12, 0.90), "1c2129")
	var warna_pilah := ["2f8a4c", "d9a738", "b83c3c"]
	for i in 3:
		var z := (i - 1) * 0.27
		detail.link(f, "tabung", Vector3(0.0, 0.10, z), Vector3(0.0, 0.64, z), 0.21, warna_pilah[i])
		kotak(f, "dinding", Vector3(0.0, 0.66, z), Vector3(0.23, 0.05, 0.23), "1c2129")

func planter_bunga(p: Vector3, yaw: float) -> void:
	var f := Transform3D(Basis(Vector3.UP, yaw), p)
	kotak(f, "dinding", Vector3(0.0, 0.21, 0.0), Vector3(0.52, 0.42, 1.08), "383d46")
	for i in 3:
		var z := (i - 1) * 0.28
		kotak(f, "daun", Vector3(0.0, 0.54, z), Vector3(0.44, 0.36, 0.44), "2f6e49")
		kotak(f, "daun", Vector3(0.0, 0.68, z), Vector3(0.18, 0.16, 0.18), "e05a7a" if i % 2 == 0 else "f0c14b")

func tanam(p: Vector3) -> void:
	detail.link(Transform3D.IDENTITY, "tabung", p, p + Vector3.UP * 2.7, 0.19, "634539")
	for offset in [Vector3(0, 3, 0), Vector3(-0.68, 2.62, 0.2), Vector3(0.60, 2.7, -0.26)]:
		kotak(Transform3D.IDENTITY, "daun", p + offset, Vector3(1.65, 1.4, 1.55), "326049")

func hijaukan_taman(pts: Array, ruang_plaza := Rect2()) -> void:
	if pts.size() < 3:
		return
	var poly := PackedVector2Array()
	var area := Rect2(Vector2(pts[0][0], pts[0][1]), Vector2.ZERO)
	for arr in pts:
		var titik := Vector2(arr[0], arr[1])
		poly.append(titik)
		area = area.expand(titik)
	for x in range(3, floori(area.size.x), 8):
		for z in range(3, floori(area.size.y), 8):
			var titik := area.position + Vector2(x, z)
			var posisi := Vector3(titik.x, 0.035, titik.y)
			if not ruang_plaza.has_point(titik) and Geometry2D.is_point_in_polygon(titik, poly) and aman_ruang(posisi, 1.50):
				tanam(posisi)
				daftar_benda(posisi, 1.50)

func kabel(p: Vector3, kanan: Vector3, panjang: float) -> void:
	var kiri := p - kanan * panjang
	var kanan_ujung := p + kanan * panjang
	var tengah := p - Vector3.UP * 0.62
	detail.link(Transform3D.IDENTITY, "tabung", kiri, tengah, 0.032, "202431")
	detail.link(Transform3D.IDENTITY, "tabung", tengah, kanan_ujung, 0.032, "202431")
	for a in [kiri.lerp(tengah, 0.5), tengah, kanan_ujung.lerp(tengah, 0.5)]:
		kotak(Transform3D.IDENTITY, "led", a, Vector3(0.075, 0.12, 0.075), "ffce8f")

func kotak(f: Transform3D, jenis: String, p: Vector3, ukuran: Vector3, warna) -> void:
	detail.piece(f, jenis, p, ukuran, warna)

func toko(f: Transform3D, lebar: float, seed: int, nama: String, gaya := 0) -> void:
	var variasi := 0 if nama == "KOPI SELA" else seed % TOKO.size()
	var neon: String = PRESET.NEON[seed % 2]
	var pintu := lebar * (0.30 if seed % 3 == 0 else -0.30)
	var kaca := -pintu * 0.55
	var tinggi_papan := 2.95
	var ruang: int = [11, 8, 3, 2, 9, 5, 1, 0, 9, 10][variasi]
	detail.piece(f, "interior", Vector3(kaca, 1.54, 0.08),
		Vector3(lebar * 0.57, 1.87, 0.05), "ffd19c", Vector3.ZERO,
		Color(ruang, float(seed % 97) / 97.0, 1, 2.0 if variasi == 0 else 0.0))
	kotak(f, "dinding", Vector3(pintu, 1.16, 0.085), Vector3(lebar * 0.23, 2.30, 0.15), "273941")
	kotak(f, "jendela", Vector3(pintu, 1.52, 0.17), Vector3(lebar * 0.16, 1.1, 0.025), "86644d")
	kotak(f, "dinding", Vector3(pintu + lebar * 0.08, 1.05, 0.18), Vector3(0.05, 0.11, 0.08), "d8be90")
	kotak(f, "dinding", Vector3(kaca, 0.38, 0.12), Vector3(lebar * 0.61, 0.43, 0.22), BESI)
	kotak(f, "dinding", Vector3(kaca, 1.56, 0.12), Vector3(0.055, 1.90, 0.10), BESI)
	kotak(f, "dinding", Vector3(0, tinggi_papan, 0.12), Vector3(lebar, 0.46, 0.22), "222638")
	kotak(f, "led", Vector3(0, 2.67, 0.25), Vector3(lebar, 0.045, 0.04), neon)
	var tonjolan := 0.83
	for sisi in [-0.46, 0.0, 0.46]:
		if not aman(f * Vector3(lebar * sisi, 3.29, tonjolan)):
			tonjolan = 0.26
	detail.piece(f, "dinding", Vector3(0, 3.29, tonjolan * 0.5), Vector3(lebar + 0.05, 0.1, tonjolan), CAT[seed % 4], Vector3(0.15, 0, 0))
	var judul := nama.left(22) if not nama.is_empty() else "%s %02d" % [NAMA_USAHA[variasi], seed % 100]
	if gaya in [0, 2] or variasi == 0:
		var ukuran_patri := lebar * 0.55 / 5.0
		for i in 5:
			var x := kaca + (i - 2) * ukuran_patri
			var palet := ["a47946", "e5ad55", "596977", "c78352", "a6a05f"]
			kotak(f, "jendela", Vector3(x, 2.52, 0.145), Vector3(ukuran_patri * 0.88, 0.23, 0.032), palet[i])
	if variasi == 0:
		for x in [-0.23, 0.08]:
			kotak(f, "bohlam", Vector3(lebar * float(x), 2.29, 0.145), Vector3(0.15, 0.15, 0.15), "ffdaac")
	kotak(f, "dinding", Vector3(-lebar * 0.48, 1.55, 0.07), Vector3(0.13, 3.10, 0.15), "b9aa90")
	kotak(f, "dinding", Vector3(lebar * 0.48, 1.55, 0.07), Vector3(0.13, 3.10, 0.15), "b9aa90")
	var label := words(0, 0, 0, judul.to_upper(), minf(0.24, lebar / (0.65 * judul.length())), IVORY, FONT_DECO)
	label.transform = f.translated_local(Vector3(0, tinggi_papan, 0.247))
	label.visibility_range_end = 32.0
	label.visibility_range_end_margin = 4.0
	var sorot := f * Vector3(0, 1.85, 1.35)
	calon_toko.append(sorot)
	warna_toko[sorot] = Color(PRESET.LAMPU_TOKO[0]).lerp(Color(neon), 0.48)
	jumlah_toko += 1

func selesai() -> void:
	detail.build()
	detail.parts.clear()
