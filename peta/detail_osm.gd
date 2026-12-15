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
var sel_perabot := {}
var jumlah_toko := 0

func mulai() -> void:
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
			var p: Vector3 = tengah + kanan * tanda_sisi * (setengah + 0.65)
			var sel := Vector2i(floori(p.x / 11.0), floori(p.z / 11.0))
			if sel_perabot.has(sel) or not aman(p):
				continue
			sel_perabot[sel] = true
			lampu_jalan(p, -kanan * tanda_sisi)
			var bola_pos := p - u * 1.1
			if setengah >= 3.5 and p.z >= 330.0 and p.z <= 495.0 and p.x >= -460.0 and p.x <= 80.0 and aman(bola_pos):
				kotak(Transform3D.IDENTITY, "dinding", bola_pos + Vector3.UP * 0.16, Vector3(0.42, 0.32, 0.42), "383d46")
				kotak(Transform3D.IDENTITY, "daun", bola_pos + Vector3.UP * 0.56, Vector3(0.56, 0.56, 0.56), "8e8a82")
				kotak(Transform3D.IDENTITY, "dinding", bola_pos + Vector3.UP * 0.33, Vector3(0.46, 0.04, 0.46), "b89554")
			var bangku := p + u * 2.0
			if aman(bangku):
				kotak(Transform3D(Basis.from_euler(rot), bangku), "dinding", Vector3(0, 0.54, 0), Vector3(0.48, 0.09, 1.6), KAYU)
				kotak(Transform3D(Basis.from_euler(rot), bangku), "dinding", Vector3(0.22 * tanda_sisi, 0.78, 0), Vector3(0.09, 0.43, 1.6), KAYU)
				for kaki in [-0.58, 0.58]:
					kotak(Transform3D.IDENTITY, "dinding", bangku + u * kaki + Vector3.UP * 0.29, Vector3(0.26, 0.46, 0.26), BESI)
			var pohon: Vector3 = p - u * 2.5 + kanan * tanda_sisi * 0.6
			if aman(pohon):
				tanam(pohon)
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
			if not ruang_plaza.has_point(titik) and Geometry2D.is_point_in_polygon(titik, poly) and aman(posisi):
				tanam(posisi)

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
