@tool
extends "res://bentuk.gd"
## Etalase toko: kaca dengan cahaya ruang dalam (emisi, tanpa lampu), kusen,
## isi pajangan, papan nama, dan kanopi kecil. Asal node di tengah bawah, muka
## ke z+, menempel di muka gedung (z 0). LOD: kusen, isi, dan tulisan hilang
## lewat visibility range; panel cahaya dan papan tetap terlihat dari jauh.

const JAUH := 32.0
const DETAIL = preload("res://komponen/DetailGang.tscn")

@export var lebar := 2.8
@export var nama := "TOKO"
@export var cahaya := "d99a55"
@export var kanopi := "7a2f2f"
## 0 pakaian, 1 roti, 2 elektronik, 3 buku (dipakai bila hidup = false).
@export_range(0, 3) var jenis := 0
@export_group("Hidup")
## Mode hidup: ruang toko lewat interior mapping, kaca memantul, barang 3D.
@export var hidup := false
@export_enum("Warung", "Toko buku", "Apotek", "Roti", "Kamar", "Butik", "Penukaran", "Loket", "Implan", "Chip", "Galeri", "Kedai kopi", "Bank") var ruang := 0
@export var orang_lewat := false
@export_range(0.0, 1.0) var acak := 0.5
@export var neon := ""
@export var neon_berkedip := false
@export_multiline var papan_loket := ""
## Pintu pajangan dengan ambang terpisah pada deretan toko blok contoh.
@export var pintu_kaca := false

static var mat_ruang: ShaderMaterial
static var mat_kaca: ShaderMaterial
static var cache_kanopi := {}

func material_kanopi(hex: String) -> StandardMaterial3D:
	if not cache_kanopi.has(hex):
		var m := paint(hex).duplicate() as StandardMaterial3D
		m.albedo_color = Color(hex).darkened(0.14)
		m.roughness = 0.34
		m.metallic = 0.16
		m.metallic_specular = 0.78
		m.clearcoat_enabled = true
		m.clearcoat = 0.75
		m.clearcoat_roughness = 0.12
		cache_kanopi[hex] = m
	return cache_kanopi[hex]

func _ready():
	if hidup:
		bangun_hidup()
		return
	box(0, 0.3, 0.08, lebar, 0.6, 0.16, "2a2d33")
	box(0, 1.65, 0.02, lebar - 0.2, 2.0, 0.04, cahaya, 0.32)
	bangun_papan_nama(0.1, 0.12, false)
	var k := box(0, 3.45, 0.45, lebar + 0.1, 0.06, 0.9, kanopi)
	k.rotation.x = 0.18
	k.material_override = material_kanopi(kanopi)
	jauh(box(0, 2.72, 0.07, lebar, 0.08, 0.08, "1c1f26"))
	for s in [-1, 1]:
		jauh(box(s * (lebar / 2 - 0.05), 1.65, 0.07, 0.1, 2.1, 0.08, "1c1f26"))
		jauh(box(s * lebar / 6, 1.65, 0.07, 0.05, 2.0, 0.04, "1c1f26"))
	var langkah := (lebar - 0.6) / 3
	for i in 3:
		var x := -lebar / 2 + 0.45 + langkah * (i + 0.5)
		match jenis:
			0:  # manekin
				jauh(pill(x, 1.45, 0.05, 0.13, 1.2, ["2b2f3a", "5a2333", "1f4a52"][i]))
				jauh(pill(x, 2.15, 0.05, 0.09, 0.18, "c9b8a6"))
			1:  # rak kue bertingkat
				jauh(box(x, 0.95, 0.05, langkah * 0.8, 0.06, 0.08, "c9a46a"))
				for n in 3:
					jauh(box(x - 0.16 + n * 0.16, 1.03, 0.06, 0.12, 0.1, 0.08, ["e3b25a", "b5653a", "f0d9a8"][(i + n) % 3]))
			2:  # layar dan kotak
				jauh(box(x, 1.6, 0.05, langkah * 0.7, 0.45, 0.04, "101418"))
				jauh(box(x, 1.6, 0.075, langkah * 0.6, 0.36, 0.01, ["42fff0", "ff39bb", "9fd8ff"][i], 1.6))
			3:  # tumpukan buku
				for n in 3:
					jauh(box(x, 0.75 + n * 0.11, 0.05, langkah * 0.7, 0.1, 0.08, ["8a3b2b", "2f4f7a", "c49a22", "2f6b3a"][(i + n) % 4]))

func jauh(node: GeometryInstance3D) -> GeometryInstance3D:
	node.visibility_range_end = JAUH
	node.visibility_range_end_margin = 2.0
	return node

func bangun_papan_nama(z_papan: float, tebal_papan: float, mode_hidup: bool) -> void:
	box(0, 3.1, z_papan, lebar, 0.45, tebal_papan, "141821")
	for sy in [-0.215, 0.22]:
		var lis := box(0, 3.1 + sy, z_papan + 0.01, lebar + 0.03, 0.028, tebal_papan + 0.02, "4a4338", 0.0, 0.006)
		lis.visibility_range_end = 42.0
		lis.visibility_range_end_margin = 3.0
	var heritage := (ruang in [1, 2, 3, 5, 6, 10, 12]) if mode_hidup else (jenis != 2)
	var font_toko: Font = FONT_HERITAGE if (mode_hidup and ruang in [1, 2, 5, 10, 12]) else FONT_PAPAN
	if mode_hidup and ruang in [8, 9]:
		font_toko = FONT_NEON
	var warna_huruf := "f5dfb8" if heritage else (neon if (not neon.is_empty() and mode_hidup and ruang in [8, 9]) else IVORY)
	var energi_huruf := 0.55 if heritage else 0.85
	var em_nama := minf(0.21, (lebar - 0.36) / maxf(1.0, nama.length() * 0.54))
	var z_teks := z_papan + tebal_papan * 0.5 + 0.014
	var teks_3d := huruf_timbul(0, 3.1, z_teks, nama, em_nama, warna_huruf, font_toko, 0.036, energi_huruf)
	teks_3d.visibility_range_end = 42.0
	teks_3d.visibility_range_end_margin = 3.0

func bangun_hidup():
	if mat_ruang == null:
		mat_ruang = ShaderMaterial.new()
		mat_ruang.shader = preload("res://material/interior.gdshader")
		mat_ruang.set_shader_parameter("dari_multimesh", false)
		mat_ruang.set_shader_parameter("tinggi_ambang", 0.65)
		mat_kaca = ShaderMaterial.new()
		mat_kaca.shader = preload("res://material/kaca.gdshader")
	solid(0, 1.3, 0.21, lebar, 2.6, 0.42)
	if pintu_kaca:
		bangun_pintu_kaca()
	else:
		box(0, 0.3, 0.2, lebar, 0.6, 0.4, "2a2d33")
	var dalam := MeshInstance3D.new()
	dalam.mesh = BoxMesh.new()
	dalam.material_override = mat_ruang
	dalam.scale = Vector3(lebar - 0.2, 2.0, 0.04)
	dalam.position = Vector3(0, 1.65, 0.02)
	dalam.set_instance_shader_parameter("info_ruang", Vector4(ruang, acak, 1.0, 1.0 if orang_lewat else 0.0))
	dalam.set_instance_shader_parameter("warna_cahaya", Color(cahaya).lightened(0.25))
	add_child(dalam)
	var kaca := MeshInstance3D.new()
	kaca.mesh = BoxMesh.new()
	kaca.material_override = mat_kaca
	kaca.scale = Vector3(lebar - 0.2, 2.0, 0.012)
	kaca.position = Vector3(0, 1.65, 0.42)
	kaca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(kaca)
	if not neon.is_empty():
		kaca.set_instance_shader_parameter("warna_neon", Color(neon))
		var strip := box(0, 2.85, 0.458, lebar - 0.16, 0.033, 0.018, neon, 2.8, 0.005)
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if neon_berkedip:
			var kedip := ShaderMaterial.new()
			kedip.shader = preload("res://material/neon_kedip.gdshader")
			kedip.set_shader_parameter("warna", Color(neon))
			kedip.set_shader_parameter("energi", 2.8)
			kedip.set_shader_parameter("fase", acak * 6.0)
			strip.material_override = kedip
	bangun_papan_nama(0.25, 0.42, true)
	var k := box(0, 3.45, 0.75, lebar + 0.1, 0.06, 0.9, kanopi)
	k.rotation.x = 0.18
	k.material_override = material_kanopi(kanopi)
	for s in [-1, 1]:
		box(s * (lebar / 2 - 0.05), 1.65, 0.38, 0.1, 2.1, 0.1, "1c1f26")
	jauh(box(0, 2.66, 0.4, lebar, 0.07, 0.07, "1c1f26"))
	jauh(box(0, 1.65, 0.42, 0.04, 2.0, 0.03, "1c1f26"))
	var z := 0.24
	match ruang:
		0:  # warung: toples kerupuk, karung beras, renceng jajanan
			for i in 3:
				jauh(pill(-lebar * 0.3 + i * 0.28, 0.75, z, 0.09, 0.3, ["c9e0e8", "e8d9b0", "d9e8c9"][i]))
				jauh(pill(-lebar * 0.3 + i * 0.28, 0.92, z, 0.07, 0.06, ["d94a2b", "2b7ad9", "e0b02b"][i]))
			jauh(box(lebar * 0.25, 0.85, z, 0.45, 0.5, 0.3, "cdbb8f"))
			for i in 7:
				jauh(box(-lebar * 0.35 + i * (lebar * 0.7 / 6), 2.3 - (i % 2) * 0.12, z + 0.05, 0.11, 0.3, 0.01, ["e8433a", "f2c230", "2fb36a", "3a7be8", "e86ab2"][i % 5]))
		1:  # toko buku: tumpukan buku dan buku terbuka di penyangga
			for i in 3:
				for n in 4 - i:
					jauh(box(-lebar * 0.3 + i * 0.35, 0.66 + n * 0.09, z, 0.26, 0.08, 0.2, ["8a3b2b", "2f4f7a", "c49a22", "2f6b3a", "6b2f6b"][(i + n) % 5]))
			jauh(box(lebar * 0.2, 0.85, z, 0.06, 0.5, 0.06, "3b2a1f"))
			for sx in [-1, 1]:
				jauh(box(lebar * 0.2 + sx * 0.14, 1.08, z, 0.26, 0.02, 0.2, "efe6d2")).rotation.z = sx * 0.25
		2:
			rak_obat()
		3:  # roti: rak bertingkat berisi roti dan satu kue
			for tingkat in 2:
				var y := 0.62 + tingkat * 0.42
				jauh(box(-lebar * 0.12, y, z, lebar * 0.55, 0.03, 0.3, "b08a5a"))
				for i in 4:
					jauh(pill(-lebar * 0.3 + i * lebar * 0.13, y + 0.06, z, 0.06, 0.24, ["c98a3a", "e0b26a", "a8652f", "d9a04a"][(i + tingkat) % 4])).rotation.z = PI / 2
			jauh(pill(lebar * 0.3, 0.72, z, 0.16, 0.32, "f2e2d0")).scale.y = 0.45
			jauh(pill(lebar * 0.3, 0.8, z, 0.03, 0.06, "d9304a"))
		4:  # kamar pajangan: sofa dan lampu duduk
			jauh(box(-0.2, 0.75, z, 0.9, 0.3, 0.32, "6e4a5a"))
			jauh(box(-0.2, 0.98, z - 0.1, 0.9, 0.3, 0.1, "6e4a5a"))
			jauh(tube(Vector3(0.5, 0.6, z), Vector3(0.5, 1.3, z), 0.015, "2a2a2a"))
			pill(0.5, 1.35, z, 0.12, 0.24, "ffe2a8", 1.5)
		5:  # butik: dua manekin
			manekin(-lebar * 0.22, z, ["7a2f3f", "2f4a6e", "e0c060"][int(acak * 3) % 3], true)
			manekin(lebar * 0.22, z, ["2a2a2a", "6e8a5a", "c9c2b8"][int(acak * 7) % 3], false)
		6, 7, 12:
			loket()
		8, 9:
			pajangan_elektronik()
		10:
			galeri()
		11:
			kedai_kopi()

func rak_obat() -> void:
	var d = DETAIL.instantiate()
	add_child(d)
	var f := Transform3D.IDENTITY
	var palet := ["e8f0ec", "b7d9ed", "f2dfb4", "5caa89"]
	var lebar_rak := lebar * 0.76
	for tingkat in 3:
		var y := 0.78 + tingkat * 0.37
		d.piece(f, "dinding", Vector3(0, y, 0.21), Vector3(lebar_rak, 0.035, 0.33), "8aaba3")
		var jarak := lebar_rak / 10.0
		for i in 10:
			var x := (i - 4.5) * jarak
			var warna: String = palet[(i + tingkat * 3) % palet.size()]
			if i % 3 == 0:
				d.piece(f, "tabung", Vector3(x, y + 0.10, 0.24), Vector3(0.085, 0.17, 0.085), warna)
				d.piece(f, "tabung", Vector3(x, y + 0.19, 0.24), Vector3(0.065, 0.034, 0.065), "355d51")
			else:
				var h := 0.13 + 0.04 * ((i + tingkat) % 3)
				d.piece(f, "dinding", Vector3(x, y + 0.02 + h * 0.5, 0.24), Vector3(jarak * 0.76, h, 0.11), warna)
				d.piece(f, "dinding", Vector3(x, y + 0.06, 0.298), Vector3(jarak * 0.7, 0.024, 0.004), "468878")
	for s in [-1, 1]:
		d.piece(f, "dinding", Vector3(s * lebar_rak / 2, 1.29, 0.23), Vector3(0.05, 1.09, 0.31), "52766d")
	d.build()
	for batch in d.get_children():
		jauh(batch)
	jauh(box(0, 2.26, 0.22, 0.08, 0.32, 0.02, "54ff9a", 2.1))
	jauh(box(0, 2.26, 0.22, 0.32, 0.08, 0.02, "54ff9a", 2.1))

func loket() -> void:
	var tukar := ruang == 6
	var bank := ruang == 12
	var bingkai := "47655f" if tukar else ("374f67" if bank else "63504e")
	var aksen := neon if not neon.is_empty() else GOLD
	jauh(box(0, 0.91, 0.23, lebar * 0.79, 0.54, 0.29, bingkai))
	jauh(box(0, 1.2, 0.24, lebar * 0.85, 0.08, 0.31, "a9aaa0"))
	jauh(box(0, 0.82, 0.382, lebar * 0.73, 0.025, 0.018, aksen, 0.6))
	for x in [-lebar * 0.4, lebar * 0.4]:
		jauh(box(x, 1.83, 0.29, 0.045, 1.24, 0.06, bingkai))
	jauh(box(0, 2.43, 0.28, lebar * 0.83, 0.05, 0.06, bingkai))
	jauh(box(-lebar * 0.21, 1.22, 0.38, 0.27, 0.025, 0.11, "282d32"))
	var w := minf(lebar * 0.53, 1.48)
	var bx := lebar * 0.18
	jauh(box(bx, 1.94, 0.29, w, 0.69, 0.07, "17252a"))
	jauh(box(bx, 2.26, 0.335, w - 0.08, 0.018, 0.01, aksen, 2.0))
	jauh(box(-lebar * 0.23, 1.45, 0.28, 0.36, 0.27, 0.08, "24282f"))
	jauh(box(-lebar * 0.23, 1.45, 0.327, 0.28, 0.18, 0.012, aksen, 0.6))
	jauh(box(-lebar * 0.23, 1.3, 0.24, 0.055, 0.22, 0.05, "171a25"))
	var isi := papan_loket
	if isi.is_empty():
		isi = "KURS     BELI    JUAL\nUSD     15.820  16.050\nEUR     17.210  17.490" if tukar else "LOKET 01\nLAYANAN"
	var label := words(bx, 1.96, 0.343, isi, minf(0.097, w * 0.076), "e6f3d9", FONT_MONO)
	jauh(label)
	if bank:
		jauh(words(0, 0.99, 0.385, "SETOR  /  TARIK", 0.13, "c2d4ff", FONT_MONO))
	elif tukar:
		jauh(words(0, 0.99, 0.385, "VALUTA ASING", 0.13, "bff5de", FONT_MONO))
	else:
		var layanan := isi.get_slice("\n", 0)
		if layanan.begins_with("LOKET"):
			layanan = "TIKET MASUK"
		jauh(words(0, 0.99, 0.385, layanan, 0.13, "ffcf9c", FONT_MONO))

func kedai_kopi() -> void:
	var d = DETAIL.instantiate()
	add_child(d)
	var f := Transform3D.IDENTITY
	d.piece(f, "dinding", Vector3(0, 0.87, 0.22), Vector3(lebar * 0.83, 0.47, 0.31), "532d20")
	d.piece(f, "dinding", Vector3(0, 1.125, 0.24), Vector3(lebar * 0.87, 0.055, 0.32), "9a6340")
	for i in 9:
		var x := (i - 4) * lebar * 0.083
		d.piece(f, "dinding", Vector3(x, 0.87, 0.38), Vector3(0.025, 0.44, 0.012), "8a4b2a")
	var mesin := -lebar * 0.25
	d.piece(f, "dinding", Vector3(mesin, 1.34, 0.22), Vector3(0.57, 0.39, 0.29), "bdafa0")
	d.piece(f, "dinding", Vector3(mesin, 1.32, 0.374), Vector3(0.48, 0.19, 0.014), "252125")
	d.piece(f, "led", Vector3(mesin, 1.44, 0.378), Vector3(0.40, 0.015, 0.014), "ffd495")
	for i in 3:
		var x := lebar * 0.04 + i * 0.25
		d.piece(f, "tabung", Vector3(x, 1.25, 0.23), Vector3(0.12, 0.19, 0.12), "d4b18c")
		d.piece(f, "tabung", Vector3(x, 1.35, 0.23), Vector3(0.14, 0.03, 0.14), "64432c")
	for x in [mesin - 0.13, mesin + 0.11]:
		d.piece(f, "tabung", Vector3(x, 1.20, 0.39), Vector3(0.075, 0.10, 0.075), "e1bca3")
	var radio_x := lebar * 0.33
	d.piece(f, "dinding", Vector3(radio_x, 1.25, 0.26), Vector3(0.30, 0.19, 0.17), "385056")
	d.piece(f, "dinding", Vector3(radio_x - 0.06, 1.25, 0.349), Vector3(0.13, 0.12, 0.014), "22222a")
	d.piece(f, "led", Vector3(radio_x + 0.06, 1.28, 0.35), Vector3(0.052, 0.015, 0.009), "ffd07a")
	d.link(f, "tabung", Vector3(radio_x + 0.10, 1.34, 0.23), Vector3(radio_x + 0.19, 1.54, 0.22), 0.02, "aab1aa")
	d.build()
	for batch in d.get_children():
		jauh(batch)
	jauh(box(lebar * 0.18, 2.04, 0.25, lebar * 0.47, 0.53, 0.05, "27372f"))
	var kapur := words(lebar * 0.18, 2.04, 0.284, "KOPI TUBRUK\nSUSU AREN  /  JAHE", 0.087, "ffe5b7", FONT_POSTER)
	kapur.shaded = true
	jauh(kapur)

func pajangan_elektronik() -> void:
	var implan := ruang == 8
	var aksen := neon if not neon.is_empty() else MINT
	jauh(box(0, 0.98, 0.24, lebar * 0.82, 0.53, 0.32, "292d3c"))
	for i in 3:
		var x := (i - 1) * lebar * 0.26
		jauh(box(x, 1.27, 0.25, lebar * 0.2, 0.045, 0.28, "46505d"))
		if implan:
			jauh(tube(Vector3(x - 0.10, 1.36, 0.23), Vector3(x + 0.06, 1.60, 0.23), 0.035, "c2bcc6"))
			jauh(pill(x + 0.075, 1.62, 0.23, 0.06, 0.15, aksen, 0.6))
		else:
			var papan := box(x, 1.42, 0.25, 0.23, 0.22, 0.035, "496e5a")
			papan.rotation.x = -0.27
			jauh(papan)
			jauh(box(x, 1.45, 0.28, 0.11, 0.09, 0.016, "151b27"))
			jauh(box(x, 1.37, 0.28, 0.16, 0.016, 0.011, aksen, 1.6))
	var judul := papan_loket if not papan_loket.is_empty() else ("SERVIS SARAF" if implan else "MODUL REKONDISI")
	jauh(words(0, 2.16, 0.27, judul, 0.12, aksen))

func bangun_pintu_kaca() -> void:
	var sisi := 1.0 if acak < 0.5 else -1.0
	var w := minf(0.96, lebar * 0.37)
	var x := sisi * (lebar * 0.5 - w * 0.5 - 0.11)
	var penampang := [
		[Vector3(-sisi * w * 0.5, 0.3, 0.2), Vector3(lebar - w, 0.6, 0.4), "2a2d33"],
		[Vector3(x, 0.18, 0.415), Vector3(w, 0.21, 0.05), "302b30"],
		[Vector3(x, 0.45, 0.415), Vector3(w, 0.33, 0.05), "49535c"],
		[Vector3(x, 2.39, 0.433), Vector3(w, 0.055, 0.055), "463a37"],
		[Vector3(x - sisi * w * 0.32, 1.14, 0.46), Vector3(0.035, 0.22, 0.06), "ba9572"],
	]
	for tepi: float in [-1.0, 1.0]:
		penampang.append([Vector3(x + tepi * w * 0.5, 1.25, 0.433), Vector3(0.058, 2.29, 0.055), "463a37"])
	var d = DETAIL.instantiate()
	add_child(d)
	for profil in penampang:
		d.piece(Transform3D.IDENTITY, "dinding", profil[0], profil[1], profil[2])
	d.build()
	jauh(d.get_child(0) as GeometryInstance3D)

func galeri() -> void:
	if papan_loket == "PATUNG":
		var xk := -lebar * 0.22
		var xn := lebar * 0.22
		var b1 := pill(xk - 0.03, 1.72, 0.25, 0.08, 0.72, "9a6d3f")
		b1.rotation.z = 0.16
		var b2 := pill(xk + 0.05, 1.88, 0.26, 0.11, 0.36, "c49a5c")
		b2.rotation.z = -0.35
		b2.scale.z = 0.55
		var m1 := pill(xn, 1.54, 0.25, 0.11, 0.62, "e6dfd3")
		m1.scale.z = 0.7
		var m2 := box(xn + 0.02, 1.94, 0.26, 0.16, 0.22, 0.14, "d5ccb8", 0.0, 0.05)
		m2.rotation = Vector3(0.15, 0.4, -0.2)
		for node in [
			box(xk, 0.96, 0.24, 0.34, 0.72, 0.24, "3d4149", 0.0, 0.02),
			box(xk, 1.35, 0.24, 0.38, 0.06, 0.26, "d6d0c4", 0.0, 0.01),
			b1,
			b2,
			box(xn, 0.89, 0.24, 0.34, 0.58, 0.24, "3d4149", 0.0, 0.02),
			box(xn, 1.21, 0.24, 0.38, 0.06, 0.26, "d6d0c4", 0.0, 0.01),
			m1,
			m2,
		]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			jauh(node)
		return
	for i in 2:
		var x := (i * 2 - 1) * lebar * 0.23
		var y := 1.65 + i * 0.27
		var w := lebar * 0.35
		jauh(box(x, y, 0.21, w, 0.89, 0.10, "8a643e"))
		jauh(box(x, y, 0.27, w - 0.09, 0.8, 0.02, ["354b68", "672a44"][i], 0.2))
		jauh(pill(x + 0.09, y + 0.13, 0.29, 0.13, 0.26, ["d59e66", "b884a5"][i], 0.3)).scale.z = 0.06
		for garis in 3:
			jauh(box(x, y - 0.29 + garis * 0.09, 0.293, w - 0.15, 0.056, 0.009, ["728e9a", "ab6064", "d29c74"][garis], 0.19))

## Manekin berbentuk manusia sederhana: alas, tiang, kaki, panggul, badan, bahu,
## lengan, leher, kepala. rok = gaun; tanpa rok = kemeja dan celana.
func manekin(x: float, z: float, baju: String, rok: bool):
	var kulit := "d8cfc4"
	jauh(pill(x, 0.62, z, 0.16, 0.32, "222428")).scale.y = 0.1
	jauh(tube(Vector3(x, 0.62, z), Vector3(x, 0.95, z), 0.012, "777777"))
	for s in [-1, 1]:
		jauh(tube(Vector3(x + s * 0.06, 0.92, z), Vector3(x + s * 0.065, 1.42, z), 0.04, kulit if rok else "2b3040"))
		jauh(tube(Vector3(x + s * 0.17, 1.86, z), Vector3(x + s * 0.23, 1.47, z + 0.04), 0.033, kulit if rok else baju))
	if rok:
		jauh(pill(x, 1.36, z, 0.19, 0.46, baju)).scale.z = 0.7
	jauh(pill(x, 1.45, z, 0.13, 0.26, baju if rok else "2b3040")).scale.z = 0.7
	jauh(pill(x, 1.68, z, 0.14, 0.48, baju)).scale.z = 0.62
	jauh(box(x, 1.86, z, 0.36, 0.08, 0.15, baju, 0, 0.035))
	jauh(tube(Vector3(x, 1.88, z), Vector3(x, 2.0, z), 0.03, kulit))
	jauh(pill(x, 2.1, z, 0.1, 0.24, kulit))
