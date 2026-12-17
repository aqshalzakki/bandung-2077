extends "res://bentuk.gd"
## Detail OSM dalam batch yang sama dengan props Gang Braga.
const DETAIL := preload("res://komponen/DetailGang.tscn")
const SHADER_GENANGAN := preload("res://material/genangan_cahaya.gdshader")
const SHADER_SOROT := preload("res://material/sorot_kabut.gdshader")
const SHADER_KAKI := preload("res://material/bayang_kaki.gdshader")
const PRESET := preload("res://peta/preset_osm.gd")
const INTI := Rect2(-18, -34, 60, 67)
const TOKO := ["KOPI", "OPTIK", "ROTI", "APOTEK", "RADIO", "BATIK", "BUKU", "WARUNG", "SERVIS", "GALERI"]
const CAT := ["52304e", "25485b", "583f35", "35453e", "6b2f2f", "2f3f6b", "6b5a2a", "3d2f55"]
const NEON_VAR := ["42fff0", "ff365c", "ff3d8b", "f2c230", "b45cff", "39ff8a"]
const PINTU := ["273941", "4a2a2a", "2a4a3a", "3a3050", "5a4a2a", "202830"]
const RANGKA := ["384657", "4a3a3a", "2f4a3f", "50483a", "3a3a55"]
const PIPA := ["6c7176", "7a5a3c", "4a5a4a", "5a6a80"]
const NAMA_USAHA := ["KOPI SELA", "OPTIK LOKA", "ROTI RONA", "APOTEK ARA", "RADIO JEDA", "BATIK ARUN", "BUKU TEMU", "WARUNG PENDAR", "SERVIS KALA", "GALERI RUPA"]
const KAYU := "785444"
const BESI := "384657"
const WARNA_MOBIL := ["8a2f2f", "2f4a7a", "d8d8d0", "2b2f36", "c9a23a", "3a6a4a", "6a6f78", "7a3a6a"]
const WARNA_MOTOR := ["b44c82", "c97e34", "4a78a8", "6a9a4a", "9a3a3a", "7a7f88"]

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
var sel_parkir := {}
var bodi_parkir: StaticBody3D
var jumlah_toko := 0
var cahaya_palsu: Array[Vector4] = []  # xyz bohlam, w jangkauan; warna di cahaya_warna
var cahaya_warna := PackedColorArray()
var sorot_lampu: Array[Transform3D] = []
var kaki: Array[Transform3D] = []
static var mat_kaki: ShaderMaterial
static var mat_genangan: ShaderMaterial
static var mat_sorot: ShaderMaterial
static var mesh_sorot: CylinderMesh
static var mesh_kotak: BoxMesh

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
	pendar(ujung - Vector3.UP * 0.2, 7.5, Color(PRESET.LAMPU_JALAN[0]))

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
	pendar(ujung - Vector3.UP * 0.3, 7.0, Color("ffd9a8"))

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
	var neon: String = NEON_VAR[(seed * 7 + int(seed / 6.0)) % NEON_VAR.size()]
	var pintu := lebar * (0.30 if seed % 3 == 0 else -0.30)
	var kaca := -pintu * 0.55
	var tinggi_papan := 2.95
	var rangka: String = RANGKA[(seed * 5 + 1) % RANGKA.size()]
	var ruang: int = [11, 8, 3, 2, 9, 5, 1, 0, 9, 10][variasi]
	detail.piece(f, "interior", Vector3(kaca, 1.54, 0.08),
		Vector3(lebar * 0.57, 1.87, 0.05), "ffd19c", Vector3.ZERO,
		Color(ruang, float(seed % 97) / 97.0, 1, 2.0 if variasi == 0 else 0.0))
	kotak(f, "dinding", Vector3(pintu, 1.16, 0.085), Vector3(lebar * 0.23, 2.30, 0.15), PINTU[(seed * 3) % PINTU.size()])
	kotak(f, "jendela", Vector3(pintu, 1.52, 0.17), Vector3(lebar * 0.16, 1.1, 0.025), "86644d")
	kotak(f, "dinding", Vector3(pintu + lebar * 0.08, 1.05, 0.18), Vector3(0.05, 0.11, 0.08), "d8be90")
	kotak(f, "dinding", Vector3(kaca, 0.38, 0.12), Vector3(lebar * 0.61, 0.43, 0.22), rangka)
	kotak(f, "dinding", Vector3(kaca, 1.56, 0.12), Vector3(0.055, 1.90, 0.10), rangka)
	kotak(f, "dinding", Vector3(0, tinggi_papan, 0.12), Vector3(lebar, 0.66 if seed % 4 == 2 else 0.46, 0.22), "222638")
	kotak(f, "led", Vector3(0, 2.67, 0.25), Vector3(lebar, 0.045, 0.04), neon)
	var tonjolan := 0.83
	for sisi in [-0.46, 0.0, 0.46]:
		if not aman(f * Vector3(lebar * sisi, 3.29, tonjolan)):
			tonjolan = 0.26
	if seed % 5 == 1:  # tenda kain belang
		var belang := lebar / 7.0
		for i in 7:
			detail.piece(f, "dinding", Vector3((i - 3.0) * belang, 3.29, tonjolan * 0.5), Vector3(belang, 0.1, tonjolan),
				["d8d2c4", CAT[seed % 8]][i % 2], Vector3(0.15, 0, 0))
	elif seed % 5 == 3:  # kanopi seng berkarat
		detail.piece(f, "seng", Vector3(0, 3.31, tonjolan * 0.5), Vector3(lebar + 0.1, 0.05, tonjolan + 0.1), "b0aaa2", Vector3(0.2, 0, 0))
	else:
		detail.piece(f, "dinding", Vector3(0, 3.29, tonjolan * 0.5), Vector3(lebar + 0.05, 0.1, tonjolan), CAT[seed % 8], Vector3(0.15, 0, 0))
	if seed % 7 == 3:  # toko tutup: rolling door
		kotak(f, "dinding", Vector3(kaca, 1.54, 0.15), Vector3(lebar * 0.57, 1.87, 0.04), "59636d")
		for garis in 9:
			kotak(f, "dinding", Vector3(kaca, 0.68 + garis * 0.2, 0.175), Vector3(lebar * 0.57, 0.03, 0.02), "3b434b")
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
	benda_depan(f, -pintu * 0.9, seed)
	var label := words(0, 0, 0, judul.to_upper(), minf(0.24, lebar / (0.65 * judul.length())), IVORY, FONT_DECO)
	label.transform = f.translated_local(Vector3(0, tinggi_papan, 0.247))
	label.visibility_range_end = 32.0
	label.visibility_range_end_margin = 4.0
	var sorot := f * Vector3(0, 1.85, 1.35)
	calon_toko.append(sorot)
	warna_toko[sorot] = Color(PRESET.LAMPU_TOKO[0]).lerp(Color(neon), 0.48)
	pendar(f * Vector3(0, 2.4, 1.1), 3.0, Color(PRESET.LAMPU_TOKO[0]).lerp(Color(neon), 0.6), false)
	jumlah_toko += 1

# Standar gang di lantai atas dan kaki fasad (AC lama, pipa, stiker) plus variasi tiap fasad:
# balkon dengan jemuran dan pot sejajar jendela shader, papan neon vertikal, bendera.
# Seed tetap per fasad, semuanya MultiMesh `DetailGang` yang sama.
func dinding_atas(f: Transform3D, lebar: float, tinggi: float, seed: int, gaya := 0) -> void:
	if lebar < 2.2 or tinggi < 6.6:
		return
	var r: RandomNumberGenerator = detail.rng
	r.seed = 2077 + seed * 131
	var sisa := lebar * 0.5 - 0.75
	var ada_balkon := lebar >= 3.4 and r.randf() < 0.4
	if ada_balkon:
		balkon(f, lebar, tinggi, gaya, r)
	for y in [6.0, 9.0]:
		if y + 0.6 < tinggi and (y == 6.0 or r.randf() < 0.5) and not (ada_balkon and r.randf() < 0.5):
			detail.air_con(f, r.randf_range(-sisa, sisa), y)
	if r.randf() < 0.55:
		var x := (lebar * 0.5 - 0.1) * (1.0 if r.randf() < 0.5 else -1.0)
		detail.link(f, "tabung", Vector3(x, 0.0, 0.05), Vector3(x, tinggi, 0.05), 0.08, PIPA[r.randi() % PIPA.size()])
	for n in r.randi_range(1, 3):
		var d: float = r.randf_range(0.08, 0.14)
		detail.piece(f, "poster", Vector3(r.randf_range(-sisa, sisa), r.randf_range(3.8, minf(tinggi - 0.4, 5.2)), 0.012),
			Vector3(d, d, 1), detail.AKSEN[r.randi() % detail.AKSEN.size()], Vector3.ZERO, Color(3, r.randf(), r.randf(), 0))
	if not ada_balkon and tinggi >= 9.0 and lebar >= 4.5 and r.randf() < 0.22:
		var lt := minf(2.6, lebar * 0.45)
		tangga_darurat(f, r.randf_range(-lebar * 0.5 + lt * 0.5 + 0.2, lebar * 0.5 - lt * 0.5 - 0.2), lt, tinggi)
	if tinggi >= 7.4 and lebar >= 3.0 and r.randf() < 0.16:
		papan_vertikal(f, lebar, tinggi, r)
	if r.randf() < 0.22:
		bendera(f, lebar, tinggi, r)

# Balkon tepat di bawah sel jendela shader: pusat jendela di (m + 0.5) * pitch pada koordinat sepanjang dinding.
func balkon(f: Transform3D, lebar: float, tinggi: float, gaya: int, r: RandomNumberGenerator) -> void:
	var px := 2.35 + 0.37 * gaya
	var py := 2.75 + 0.26 * gaya
	var h0 := -f.basis.x.dot(f.origin)
	var batas := lebar * 0.5 - px * 0.45
	var m0 := ceili((h0 - batas) / px - 0.5)
	var m1 := floori((h0 + batas) / px - 0.5)
	if m1 < m0:
		return
	for n in r.randi_range(1, 3):
		var k := r.randi_range(1, maxi(1, int((tinggi - 3.2) / py)))
		var y := 0.9 + k * py + 0.2 * py
		if y + 1.3 > tinggi:
			continue
		var x := h0 - (r.randi_range(m0, m1) + 0.5) * px
		var w := px * 0.64
		var rel: String = RANGKA[r.randi() % RANGKA.size()]
		detail.piece(f, "dinding", Vector3(x, y, 0.32), Vector3(w, 0.09, 0.64), ["8d8f90", "a09a88", "7a6a60", "6a7a80"][r.randi() % 4])
		detail.piece(f, "dinding", Vector3(x, y + 0.95, 0.63), Vector3(w, 0.045, 0.03), rel)
		detail.piece(f, "dinding", Vector3(x, y + 0.45, 0.63), Vector3(w, 0.03, 0.03), rel)
		for sisi in [-1.0, 1.0]:
			detail.piece(f, "dinding", Vector3(x + sisi * w * 0.5, y + 0.5, 0.33), Vector3(0.035, 1.0, 0.035), rel)
		for pot in 2:
			var s: float = r.randf_range(0.22, 0.32)
			var px_pot := x + (pot - 0.5) * w * 0.7
			detail.piece(f, "pot", Vector3(px_pot, y + 0.045 + s * 0.5, 0.5), Vector3(s, s, s), ["8a4a2c", "6b6f73", "3c5a7a"][r.randi() % 3])
			detail.piece(f, "daun", Vector3(px_pot, y + 0.1 + s + 0.14, 0.5), Vector3(0.42, 0.34, 0.4) * s / 0.3, ["2f6b3a", "3d7d2f", "2a5a44"][r.randi() % 3])
		if r.randf() < 0.55:
			var yt := y + 1.55
			detail.link(f, "tabung", Vector3(x - w * 0.5, yt, 0.55), Vector3(x + w * 0.5, yt, 0.55), 0.016, "9a9a9a")
			for kain in r.randi_range(2, 4):
				detail.piece(f, "dinding", Vector3(x + (kain - 1.5) * w * 0.27, yt - 0.26, 0.55),
					Vector3(0.28, r.randf_range(0.34, 0.55), 0.015), detail.AKSEN[r.randi() % detail.AKSEN.size()], Vector3(0, 0, r.randf_range(-0.05, 0.05)))

func papan_vertikal(f: Transform3D, lebar: float, tinggi: float, r: RandomNumberGenerator) -> void:
	var x := (lebar * 0.5 - 0.45) * (1.0 if r.randf() < 0.5 else -1.0)
	var y := minf(tinggi - 1.6, r.randf_range(4.6, 6.4))
	var warna: String = detail.AKSEN[r.randi() % detail.AKSEN.size()]
	for lengan in [-0.8, 0.8]:
		detail.link(f, "tabung", Vector3(x, y + lengan, 0.02), Vector3(x, y + lengan, 0.42), 0.04, BESI)
	detail.piece(f, "dinding", Vector3(x, y, 0.45), Vector3(0.52, 2.2, 0.1), "141922")
	for sisi in [-1.0, 1.0]:
		detail.piece(f, "led", Vector3(x + sisi * 0.23, y, 0.51), Vector3(0.05, 2.14, 0.035), warna)
	for ujung in [-1.0, 1.0]:
		detail.piece(f, "led", Vector3(x, y + ujung * 1.07, 0.51), Vector3(0.46, 0.05, 0.035), warna)
	var kata: String = ["BAR", "KOPI", "HOTEL", "MIE", "SPA", "BIONIK", "KARAOKE", "VAPE"][r.randi() % 8]
	var tegak := ""
	for huruf in kata:
		tegak += huruf + "\n"
	var label := words(0, 0, 0, tegak.strip_edges(), 0.3 if kata.length() < 5 else 0.25, warna, FONT_NEON)
	label.transform = f.translated_local(Vector3(x, y, 0.505))
	label.visibility_range_end = 28.0
	label.visibility_range_end_margin = 4.0

func bendera(f: Transform3D, lebar: float, tinggi: float, r: RandomNumberGenerator) -> void:
	for n in r.randi_range(1, 3):
		var x := r.randf_range(-lebar * 0.5 + 0.6, lebar * 0.5 - 0.6)
		var y := r.randf_range(4.4, minf(tinggi - 0.6, 8.0))
		detail.link(f, "tabung", Vector3(x, y, 0.03), Vector3(x, y + 0.2, 0.95), 0.03, "6c7176")
		detail.piece(f, "dinding", Vector3(x, y - 0.12, 0.55), Vector3(0.012, 0.5, 0.78),
			detail.AKSEN[r.randi() % detail.AKSEN.size()], Vector3(-0.1, 0, 0))

# Sisi gedung tanpa toko: mural di kaki dinding dan tanaman rambat.
func sisi_polos(f: Transform3D, lebar: float, tinggi: float, seed: int) -> void:
	if lebar < 2.0:
		return
	var r: RandomNumberGenerator = detail.rng
	r.seed = 4177 + seed * 131
	if lebar >= 3.2 and r.randf() < 0.5:
		var w := minf(lebar * 0.7, 4.8)
		var x := r.randf_range(-(lebar - w) * 0.5, (lebar - w) * 0.5)
		detail.piece(f, "poster", Vector3(x, 1.85, 0.014), Vector3(w, 2.0, 1),
			detail.AKSEN[r.randi() % detail.AKSEN.size()], Vector3.ZERO, Color(r.randi_range(0, 2), r.randf(), r.randf() * 0.6, 0))
	if r.randf() < 0.35:  # tambalan seng di kaki dinding
		var w := minf(r.randf_range(2.0, 4.0), lebar - 0.4)
		detail.piece(f, "seng", Vector3(r.randf_range(-(lebar - w) * 0.5, (lebar - w) * 0.5), 1.1, 0.04), Vector3(w, 2.2, 0.04), "a8a49c")
	if tinggi >= 9.0 and lebar >= 5.0 and r.randf() < 0.4:
		iklan_raksasa(f, lebar, tinggi, r)
	elif tinggi >= 8.0 and lebar >= 4.0 and r.randf() < 0.4:
		var lt := minf(2.6, lebar * 0.45)
		tangga_darurat(f, r.randf_range(-lebar * 0.5 + lt * 0.5 + 0.2, lebar * 0.5 - lt * 0.5 - 0.2), lt, tinggi)
	if r.randf() < 0.45:
		var x := r.randf_range(-lebar * 0.5 + 0.5, lebar * 0.5 - 0.5)
		var h := r.randf_range(2.5, minf(tinggi * 0.75, 7.0))
		var y := 0.15
		while y < h:
			var s := r.randf_range(0.32, 0.55)
			detail.piece(f, "daun", Vector3(x + r.randf_range(-0.3, 0.3), y, 0.05 + r.randf() * 0.1), Vector3(s, s * 1.1, s * 0.6),
				["2f6b3a", "3d7d2f", "2a5a44", "4a8a3a"][r.randi() % 4])
			y += s * 0.55

# Tangki air, antena, atau parabola di atap datar; atap genteng (gaya 0 dan 2) tidak diberi.
func perabot_atap(titik: Vector2, tinggi: float, ukuran: float, seed: int, gaya: int) -> void:
	if gaya in [0, 2]:
		return
	var r: RandomNumberGenerator = detail.rng
	r.seed = 9001 + seed * 131
	var f := Transform3D(Basis.IDENTITY, Vector3(titik.x, tinggi, titik.y))
	var geser := ukuran * 0.28
	if ukuran >= 2.6 and r.randf() < 0.35:  # gubuk seng di atap (gudang/kamar tambahan)
		var o := Vector3(-geser, 1.0 if gaya in [4, 5] else 0.2, geser)
		detail.piece(f, "seng", o + Vector3(0, 0.95, 0), Vector3(2.0, 1.9, 1.6), "a39d94")
		detail.piece(f, "seng", o + Vector3(0, 1.98, 0), Vector3(2.3, 0.06, 1.95), "8f877c", Vector3(0.12, 0, 0))
		detail.piece(f, "dinding", o + Vector3(0.5, 0.85, 0.81), Vector3(0.7, 1.7, 0.04), "2b3036")
	match r.randi() % 4:
		0:
			var o := Vector3(r.randf_range(-geser, geser), 0.0, r.randf_range(-geser, geser))
			var y := 0.98 if gaya in [1, 3] else 1.9
			for kaki in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				detail.link(f, "tabung", o + Vector3(kaki.x * 0.42, y - 0.6, kaki.y * 0.42), o + Vector3(kaki.x * 0.42, y + 0.1, kaki.y * 0.42), 0.06, "4a525a")
			detail.piece(f, "tabung", o + Vector3(0, y + 0.7, 0), Vector3(1.3, 1.2, 1.3), "6f7f8a")
			detail.piece(f, "tabung", o + Vector3(0, y + 1.34, 0), Vector3(0.7, 0.14, 0.7), "3d464e")
		1:
			var o := Vector3(r.randf_range(-geser, geser), 1.0 if gaya in [4, 5] else 0.2, r.randf_range(-geser, geser))
			detail.link(f, "tabung", o, o + Vector3(0, 3.4, 0), 0.05, "7b8088")
			for tinggi_batang in [2.2, 2.9]:
				detail.link(f, "tabung", o + Vector3(-0.5, tinggi_batang, 0), o + Vector3(0.5, tinggi_batang, 0), 0.03, "7b8088")
			detail.piece(f, "led", o + Vector3(0, 3.45, 0), Vector3(0.09, 0.09, 0.09), "ff3030")
		2:
			var o := Vector3(r.randf_range(-geser, geser), 1.0 if gaya in [4, 5] else 0.2, r.randf_range(-geser, geser))
			detail.link(f, "tabung", o, o + Vector3(0, 0.9, 0), 0.07, "50565d")
			detail.piece(f, "bola", o + Vector3(0, 1.1, 0), Vector3(0.95, 0.26, 0.95), "cdd1d4", Vector3(0.7, r.randf() * TAU, 0))
		3:
			for n in 2:
				var o := Vector3(r.randf_range(-geser, geser), 1.0 if gaya in [4, 5] else 0.2, r.randf_range(-geser, geser))
				detail.piece(f, "dinding", o + Vector3(0, 0.3, 0), Vector3(0.9, 0.6, 0.8), ["9a9ca6", "7f8c8f"][n])
				detail.piece(f, "tabung", o + Vector3(0.15, 0.62, 0), Vector3(0.5, 0.06, 0.5), "2a2f36")

# Mobil dan motor parkir di tepi aspal (jalan lebar: hanya motor, supaya lajur lalu lintas OSM tetap lega).
func parkir(a: Vector3, b: Vector3, setengah: float) -> void:
	var panjang := a.distance_to(b)
	if panjang < 14.0 or setengah < 1.8:
		return
	var u := a.direction_to(b)
	var kanan := Vector3(-u.z, 0.0, u.x)
	var yaw := atan2(u.x, u.z)
	var mobil_ok := setengah >= 5.3 or (setengah >= 2.6 and setengah < 3.0)
	var motor_ok := setengah >= 3.4 or setengah < 3.0
	for jarak in range(6, floori(panjang) - 5, 8):
		var tengah := a + u * float(jarak)
		var sel := Vector2i(floori(tengah.x / 8.0), floori(tengah.z / 8.0))
		if sel_parkir.has(sel):
			continue
		var h := absi(hash(sel))
		if h % 100 >= 40:
			continue
		var sisi := 1.0 if (h >> 7) % 2 == 0 else -1.0
		var mobil := mobil_ok and (h >> 9) % 3 != 0
		if not mobil and not motor_ok:
			continue
		var pos := tengah + kanan * sisi * (setengah - (1.05 if mobil else 0.7))
		if INTI.grow(1.0).has_point(Vector2(pos.x, pos.z)) or not bebas_jalan_lain(pos, 2.6 if mobil else 1.2, a, b, setengah):
			continue
		sel_parkir[sel] = true
		var f := Transform3D(Basis(Vector3.UP, yaw + (PI if sisi < 0.0 else 0.0)), pos)
		if mobil:
			mobil_parkir(f, h)
			solid_parkir(f, Vector3(1.8, 1.4, 4.0), 0.75)
		else:
			motor_parkir(f, h)
			solid_parkir(f, Vector3(0.7, 1.1, 1.8), 0.55)

# Tidak ada ruas lain yang melintang di bawah kendaraan; ruas sejajar (lanjutan jalan yang sama) diabaikan.
func bebas_jalan_lain(p: Vector3, radius: float, a: Vector3, b: Vector3, setengah: float) -> bool:
	var p2 := Vector2(p.x, p.z)
	var arah := Vector2(b.x - a.x, b.z - a.z).normalized()
	for i in ruas.size():
		var r := ruas[i]
		var sa := Vector2(r.x, r.y)
		var sb := Vector2(r.z, r.w)
		# Lanjutan jalan yang sama (sejajar dan selebar itu) diabaikan; footway sejajar di tepi aspal tidak.
		if absf(arah.dot((sb - sa).normalized())) > 0.9 and lebar_ruas[i] >= setengah * 0.8:
			continue
		if p2.distance_to(Geometry2D.get_closest_point_to_segment(p2, sa, sb)) < lebar_ruas[i] + radius:
			return false
	return true

func solid_parkir(f: Transform3D, ukuran: Vector3, y: float) -> void:
	if bodi_parkir == null:
		bodi_parkir = StaticBody3D.new()
		bodi_parkir.name = "BodiParkir"
		add_child(bodi_parkir)
	var bentuk := CollisionShape3D.new()
	var kotak_fisik := BoxShape3D.new()
	kotak_fisik.size = ukuran
	bentuk.shape = kotak_fisik
	bentuk.transform = f * Transform3D(Basis.IDENTITY, Vector3(0.0, y, 0.0))
	bodi_parkir.add_child(bentuk)

func mobil_parkir(f: Transform3D, h: int) -> void:
	var warna: String = WARNA_MOBIL[(h >> 3) % WARNA_MOBIL.size()]
	var panjang := 3.7 + float((h >> 11) % 4) * 0.2
	detail.piece(f, "benda", Vector3(0, 0.62, 0), Vector3(1.75, 0.62, panjang), warna)
	detail.piece(f, "jendela", Vector3(0, 1.17, -0.15), Vector3(1.56, 0.5, panjang * 0.52), "1d2c3a")
	detail.piece(f, "benda", Vector3(0, 1.45, -0.15), Vector3(1.5, 0.08, panjang * 0.48), Color(warna).darkened(0.15))
	for x in [-0.86, 0.86]:
		for z in [-panjang * 0.33, panjang * 0.33]:
			detail.piece(f, "tabung", Vector3(x, 0.34, z), Vector3(0.68, 0.24, 0.68), "15181d", Vector3(0, 0, PI * 0.5))
	for x in [-0.6, 0.6]:
		detail.piece(f, "led", Vector3(x, 0.72, panjang * 0.5 + 0.005), Vector3(0.34, 0.12, 0.02), "fff0cc")
		detail.piece(f, "led", Vector3(x, 0.72, -panjang * 0.5 - 0.005), Vector3(0.34, 0.1, 0.02), "ff2a2a")

func motor_parkir(f: Transform3D, h: int) -> void:
	var warna: String = WARNA_MOTOR[(h >> 3) % WARNA_MOTOR.size()]
	detail.piece(f, "benda", Vector3(0, 0.55, 0.0), Vector3(0.3, 0.32, 0.95), warna)
	detail.piece(f, "benda", Vector3(0, 0.78, -0.22), Vector3(0.28, 0.1, 0.55), "1b1e24")
	detail.link(f, "tabung", Vector3(0, 0.3, 0.62), Vector3(0, 0.98, 0.5), 0.05, "50565d")
	detail.piece(f, "dinding", Vector3(0, 1.0, 0.5), Vector3(0.58, 0.04, 0.05), "1b1e24")
	for z in [-0.58, 0.6]:
		detail.piece(f, "tabung", Vector3(0, 0.3, z), Vector3(0.6, 0.1, 0.6), "15181d", Vector3(0, 0, PI * 0.5))
	detail.piece(f, "led", Vector3(0, 0.9, 0.58), Vector3(0.16, 0.12, 0.04), "fff0cc")
	detail.piece(f, "led", Vector3(0, 0.62, -0.7), Vector3(0.18, 0.08, 0.03), "ff2a2a")

func benda_depan(f: Transform3D, x: float, seed: int) -> void:
	if seed % 3 != 0 or not aman_ruang(f * Vector3(x, 0.0, 0.5), 0.7):
		return
	detail.rng.seed = 2077 + seed * 131
	[detail.bin, detail.crates, detail.pots][seed % 7 % 3].call(f, x)
	daftar_benda(f * Vector3(x, 0.0, 0.5), 0.7)

func selesai() -> void:
	detail.build()
	detail.parts.clear()
	bangun_cahaya_palsu()
	bangun_bayang_kaki()

# Lampu palsu: bohlam di `p`, jangkauan `r` meter. Lampu tiang juga memberi kerucut kabut.
func pendar(p: Vector3, r: float, warna: Color, kerucut := true) -> void:
	cahaya_palsu.append(Vector4(p.x, p.y, p.z, r))
	cahaya_warna.append(warna)
	if kerucut:
		sorot_lampu.append(Transform3D(Basis.IDENTITY, p - Vector3.UP * 2.1))

# Satu MultiMesh volume cahaya + satu MultiMesh kerucut kabut per chunk (2 draw call).
func bangun_cahaya_palsu() -> void:
	if cahaya_palsu.is_empty():
		return
	if mat_genangan == null:
		mat_genangan = ShaderMaterial.new()
		mat_genangan.shader = SHADER_GENANGAN
		mesh_kotak = BoxMesh.new()
		mat_sorot = ShaderMaterial.new()
		mat_sorot.shader = SHADER_SOROT
		mat_sorot.set_shader_parameter("warna", Color("ffcf99"))
		mat_sorot.set_shader_parameter("kuat", 0.075)
		mesh_sorot = CylinderMesh.new()
		mesh_sorot.top_radius = 0.2
		mesh_sorot.bottom_radius = 1.9
		mesh_sorot.height = 4.2
		mesh_sorot.radial_segments = 12
		mesh_sorot.rings = 1
		mesh_sorot.cap_top = false
		mesh_sorot.cap_bottom = false
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh_kotak
	mm.instance_count = cahaya_palsu.size()
	for i in cahaya_palsu.size():
		var c := cahaya_palsu[i]
		var bawah := maxf(c.y - c.w, -0.5)
		var atas := c.y + 0.5
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(c.w * 2.0, atas - bawah, c.w * 2.0)), Vector3(c.x, (atas + bawah) * 0.5, c.z)))
		mm.set_instance_color(i, cahaya_warna[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "CahayaPalsu"
	mmi.multimesh = mm
	mmi.material_override = mat_genangan
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	if sorot_lampu.is_empty():
		return
	var ms := MultiMesh.new()
	ms.transform_format = MultiMesh.TRANSFORM_3D
	ms.mesh = mesh_sorot
	ms.instance_count = sorot_lampu.size()
	for i in sorot_lampu.size():
		ms.set_instance_transform(i, sorot_lampu[i])
	var msi := MultiMeshInstance3D.new()
	msi.name = "SorotKabut"
	msi.multimesh = ms
	msi.material_override = mat_sorot
	msi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(msi)

# Strip contact shadow di tanah depan fasad `f` (lokal +z = keluar dinding).
func kaki_dinding(f: Transform3D, lebar: float) -> void:
	kaki.append(f.scaled_local(Vector3(lebar + 0.2, 1.0, 1.0)))

func bangun_bayang_kaki() -> void:
	if kaki.is_empty():
		return
	if mat_kaki == null:
		mat_kaki = ShaderMaterial.new()
		mat_kaki.shader = SHADER_KAKI
		mat_kaki.render_priority = 10  # sesudah volume cahaya aditif, supaya gelapnya tidak tertimpa
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in kaki:
		var p0 := f * Vector3(-0.5, 0.02, 0.0)
		var p1 := f * Vector3(0.5, 0.02, 0.0)
		var p2 := f * Vector3(0.5, 0.02, 1.6)
		var p3 := f * Vector3(-0.5, 0.02, 1.6)
		for v in [[p0, Vector2(0, 0)], [p1, Vector2(1, 0)], [p2, Vector2(1, 1)], [p0, Vector2(0, 0)], [p2, Vector2(1, 1)], [p3, Vector2(0, 1)]]:
			st.set_normal(Vector3.UP)
			st.set_uv(v[1])
			st.add_vertex(v[0])
	var mi := MeshInstance3D.new()
	mi.name = "BayangKaki"
	mi.mesh = st.commit()
	mi.material_override = mat_kaki
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

# Tangga darurat besi: platform jeruji tiap lantai (3 m), pagar, siku penyangga, tangga miring bolak-balik.
func tangga_darurat(f: Transform3D, x: float, lw: float, tinggi: float) -> void:
	var y := 3.9
	var n := 0
	var besi := "3a3f45"
	while y + 1.2 < tinggi:
		detail.piece(f, "jeruji", Vector3(x, y, 0.62), Vector3(lw, 0.05, 1.15), "8a8f94")
		for t in [1.0, 0.5]:
			detail.link(f, "tabung", Vector3(x - lw * 0.5, y + t, 1.18), Vector3(x + lw * 0.5, y + t, 1.18), 0.035, besi)
		for px in [-0.5, 0.0, 0.5]:
			detail.link(f, "tabung", Vector3(x + lw * px, y, 1.18), Vector3(x + lw * px, y + 1.0, 1.18), 0.03, besi)
		for sx in [-0.5, 0.5]:
			detail.link(f, "tabung", Vector3(x + lw * sx, y + 1.0, 0.08), Vector3(x + lw * sx, y + 1.0, 1.18), 0.03, besi)
			detail.link(f, "tabung", Vector3(x + (lw * 0.5 - 0.1) * sx * 2.0, y - 0.6, 0.02), Vector3(x + (lw * 0.5 - 0.1) * sx * 2.0, y, 1.0), 0.03, besi)
		if y + 3.0 + 1.2 < tinggi:
			var arah := 1.0 if n % 2 == 0 else -1.0
			var a := Vector3(x - arah * (lw * 0.5 - 0.3), y, 0.0)
			var b := Vector3(x + arah * (lw * 0.5 - 0.3), y + 3.0, 0.0)
			for z in [0.3, 0.95]:
				detail.link(f, "tabung", a + Vector3(0, 0, z), b + Vector3(0, 0, z), 0.03, besi)
			for k in 9:
				var p := a.lerp(b, (k + 0.5) / 9.0)
				detail.piece(f, "jeruji", p + Vector3(0, 0, 0.62), Vector3(0.2, 0.035, 0.62), "8a8f94")
		y += 3.0
		n += 1

# Papan iklan raksasa bercahaya di dinding samping + pendar ke jalan (volume cahaya palsu).
func iklan_raksasa(f: Transform3D, lebar: float, tinggi: float, r: RandomNumberGenerator) -> void:
	var w := minf(lebar * 0.75, 9.0)
	var h := w * 0.56
	var y := maxf(tinggi - h * 0.5 - 1.2, 3.8 + h * 0.5)
	if y + h * 0.5 > tinggi - 0.3:
		return
	var x := r.randf_range(-(lebar - w) * 0.5, (lebar - w) * 0.5)
	var warna: String = NEON_VAR[r.randi() % NEON_VAR.size()]
	detail.piece(f, "dinding", Vector3(x, y, 0.06), Vector3(w + 0.3, h + 0.3, 0.12), "1a1d24")
	detail.piece(f, "iklan", Vector3(x, y, 0.125), Vector3(w, h, 1), warna, Vector3.ZERO, Color(r.randi_range(0, 2), r.randf(), r.randf(), 0))
	for sx in [-0.42, 0.42]:  # lampu sorot di atas papan
		detail.link(f, "tabung", Vector3(x + w * sx, y + h * 0.5 + 0.1, 0.1), Vector3(x + w * sx, y + h * 0.5 + 0.25, 0.7), 0.04, "2a2f36")
	pendar(f * Vector3(x, y - h * 0.3, 1.6), 4.5, Color(warna), false)
