@tool
extends "res://bentuk.gd"
## Etalase toko: kaca dengan cahaya ruang dalam (emisi, tanpa lampu), kusen,
## isi pajangan, papan nama, dan kanopi kecil. Asal node di tengah bawah, muka
## ke z+, menempel di muka gedung (z 0). LOD: kusen, isi, dan tulisan hilang
## lewat visibility range; panel cahaya dan papan tetap terlihat dari jauh.

const JAUH := 32.0

@export var lebar := 2.8
@export var nama := "TOKO"
@export var cahaya := "d99a55"
@export var kanopi := "7a2f2f"
## 0 pakaian, 1 roti, 2 elektronik, 3 buku (dipakai bila hidup = false).
@export_range(0, 3) var jenis := 0
@export_group("Hidup")
## Mode hidup: ruang toko lewat interior mapping, kaca memantul, barang 3D.
@export var hidup := false
## 0 warung, 1 toko buku, 2 apotek, 3 roti, 4 kamar, 5 butik (manekin).
@export_enum("Warung", "Toko buku", "Apotek", "Roti", "Kamar", "Butik") var ruang := 0
@export var orang_lewat := false
@export_range(0.0, 1.0) var acak := 0.5

static var mat_ruang: ShaderMaterial
static var mat_kaca: ShaderMaterial

func _ready():
	if hidup:
		bangun_hidup()
		return
	box(0, 0.3, 0.08, lebar, 0.6, 0.16, "2a2d33")
	box(0, 1.65, 0.02, lebar - 0.2, 2.0, 0.04, cahaya, 0.32)
	box(0, 3.1, 0.1, lebar, 0.45, 0.12, "141821")
	box(0, 3.45, 0.45, lebar + 0.1, 0.06, 0.9, kanopi).rotation.x = 0.18
	jauh(words(0, 3.1, 0.17, nama, 0.2, IVORY))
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

func bangun_hidup():
	if mat_ruang == null:
		mat_ruang = ShaderMaterial.new()
		mat_ruang.shader = preload("res://material/interior.gdshader")
		mat_ruang.set_shader_parameter("dari_multimesh", false)
		mat_ruang.set_shader_parameter("tinggi_ambang", 0.65)
		mat_kaca = ShaderMaterial.new()
		mat_kaca.shader = preload("res://material/kaca.gdshader")
	solid(0, 1.3, 0.21, lebar, 2.6, 0.42)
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
	box(0, 3.1, 0.25, lebar, 0.45, 0.42, "141821")
	box(0, 3.45, 0.75, lebar + 0.1, 0.06, 0.9, kanopi).rotation.x = 0.18
	jauh(words(0, 3.1, 0.465, nama, 0.2, IVORY))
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
		2:  # apotek: botol, kotak obat, papan salib hijau
			for i in 5:
				jauh(pill(-lebar * 0.32 + i * 0.2, 0.74, z, 0.045, 0.24 + (i % 2) * 0.06, ["2f8a5a", "efefe8", "8a5a2f", "efefe8", "3a6ea8"][i]))
			for i in 3:
				jauh(box(lebar * 0.15 + i * 0.22, 0.72, z, 0.18, 0.24, 0.12, ["e8f0ec", "d9ecf2", "f2e8d9"][i]))
			box(lebar * 0.3, 2.2, z, 0.08, 0.3, 0.02, "39ff8a", 2.5)
			box(lebar * 0.3, 2.2, z, 0.3, 0.08, 0.02, "39ff8a", 2.5)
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
