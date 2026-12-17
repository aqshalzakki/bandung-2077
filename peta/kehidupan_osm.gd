extends Node3D
## Pejalan kaki dan lalu lintas ringan (MultiMesh + visual tanpa fisika)
## untuk seluruh koridor jalan OpenStreetMap di luar area inti Braga.

const MODEL_NPC := preload("res://assets/characters/npc_warga.glb")
const MODEL_KENDARAAN := preload("res://assets/vehicles/kendaraan_cyber.glb")
const DETAIL := preload("res://peta/detail_osm.gd")
const KIT := preload("res://bentuk.gd")
const EFEK_GORE := preload("res://komponen/efek_gore.gd")
const BANGKAI := preload("res://komponen/bangkai_kendaraan.gd")
const KENDARAAN_SCENE := preload("res://komponen/KendaraanKendarai.tscn")
const KENDARAAN_SCRIPT := preload("res://komponen/kendaraan_kendarai.gd")
const SHADER_NPC := preload("res://material/npc_warga.gdshader")
const NOISE_DETAIL := preload("res://material/GenanganNoise.tres")
const SHADER_BAYANG := preload("res://material/bayang_bulat.gdshader")
const SHADER_BODI := preload("res://material/bodi_kendaraan.gdshader")
const SHADER_GENANGAN := preload("res://material/genangan_cahaya.gdshader")
const SHADER_SOROT := preload("res://material/sorot_kabut.gdshader")
const HURUF_PLAT := ["AB", "XY", "KT", "RZ", "MN", "BD", "LP", "QS", "UJ", "FH", "EV", "GW", "CA", "TR", "OK", "DY"]

const KORIDOR_BRAGA := Rect2(12.0, -12.0, 14.0, 46.0)
const BRAGA_UTARA := Vector3(18.0, 0.0, -10.5)
const BRAGA_SELATAN := Vector3(18.0, 0.0, 30.2)
# Data OSM membuat kait tajam di (18,35)-(23.2,29.4); diganti penghubung lurus ke jalan utama.
const BRAGA_SAMBUNG := Vector3(25.78, 0.0, 39.38)
const KAIT_OSM := Rect2(16.0, 28.0, 9.0, 8.5)
const JUMLAH_WARGA := 32
const JUMLAH_PAYUNG := 14
const JUMLAH_ANGKOT := 6
const JUMLAH_MOTOR := 10

const WARNA_JAKET := ["a85258", "417e91", "c58a49", "516660", "687db6",
	"9b5566", "648e66", "a68e72", "745f91", "8f5540", "487d5a", "b86b4b"]
const WARNA_KULIT := ["d6a98b", "b6866a", "e0b89c", "c6967a", "a8795f"]
const WARNA_PAYUNG := ["d7924c", "953d5a", "407e82", "65518a", "547ea1"]
const TINGGI_WARGA := [1.69, 1.81, 1.56, 1.75, 1.63, 1.79, 1.68, 1.55, 1.77, 1.61]
const TRAYEK_ANGKOT := [
	["01  CICAHEUM", "209883"],
	["02  DAGO", "327fa8"],
	["05  CIROYOM", "4a8f64"],
]
const WARNA_MOTOR := ["b44c82", "c97e34", "4a78a8", "6a9a4a", "9a3a3a", "7a7f88", "d0c24a"]
const JAKET_PENGENDARA := ["638570", "4c5e8a", "8f5540", "a85258", "745f91"]

var peta_osm: Node
var kurir: CharacterBody3D
var cuaca: Node
var wadah_warga: Node3D
var wadah_lalu: Node3D

var mm_jaket: MultiMesh
var mm_kepala: MultiMesh
var mm_lengan: MultiMesh
var mm_kaki: MultiMesh
var mm_payung: MultiMesh
var mat_sorot_lampu: ShaderMaterial  # kerucut kabut lampu depan (bersama)
var mat_cahaya_lampu: ShaderMaterial  # volume cahaya lampu depan di aspal (bersama)
var mm_bayang: MultiMesh  # blob shadow di bawah tiap warga
var mat_bayang: ShaderMaterial
var mesh_bayang: PlaneMesh

var seg_jalan_kaki: Array[Dictionary] = []
var ujung_seg := {}  # kunci titik ujung -> daftar indeks seg_jalan_kaki yang berujung di situ
var seg_kendaraan: Array[Dictionary] = []
var aspal: Array[Vector4] = []  # semua ruas jalan kendaraan (a.x, a.z, b.x, b.z) pada chunk aktif
var aspal_setengah := PackedFloat32Array()
var tanda_chunk_terakhir := ""
var jam := 0.0
var jeda_bajak := 0.0

var slot_warga: Array[Dictionary] = []
var kendaraan_osm: Array[Dictionary] = []
var info_mesin_cache := {"aktif": false, "pos": Vector3.ZERO, "laju": 0.0, "motor": false}

func _ready() -> void:
	add_to_group("kehidupan_osm")
	peta_osm = get_parent()
	kurir = get_node_or_null("../../../MC") as CharacterBody3D
	cuaca = get_node_or_null("../../../Cuaca")

	wadah_warga = Node3D.new()
	wadah_warga.name = "WargaOSM"
	add_child(wadah_warga)

	wadah_lalu = Node3D.new()
	wadah_lalu.name = "LaluLintasOSM"
	add_child(wadah_lalu)

	siapkan_warga()
	siapkan_kendaraan()
	visible = false

func siapkan_warga() -> void:
	var bagian := {}
	var src := MODEL_NPC.instantiate()
	for nama in ["Badan", "Kepala", "Lengan", "Kaki", "Payung"]:
		var n := src.find_child(nama, true, false) as MeshInstance3D
		if n != null and n.mesh != null:
			bagian[nama] = n.mesh
	src.free()

	# Standar pejalan Gang Braga: tenun kain, lembap hujan, rim light (bukan plastik polos).
	var cat := ShaderMaterial.new()
	cat.shader = SHADER_NPC
	cat.set_shader_parameter("peta_detail", NOISE_DETAIL)
	cat.set_shader_parameter("adalah_payung", 0.0)
	cat.set_shader_parameter("kasar", 0.76)
	var cat_payung := ShaderMaterial.new()
	cat_payung.shader = SHADER_NPC
	cat_payung.set_shader_parameter("peta_detail", NOISE_DETAIL)
	cat_payung.set_shader_parameter("adalah_payung", 1.0)
	cat_payung.set_shader_parameter("kasar", 0.22)
	siapkan_bayang()

	mm_jaket = buat_multimesh(wadah_warga, "Jaket", bagian.get("Badan"), cat_bagian(cat, 0), JUMLAH_WARGA)
	mm_kepala = buat_multimesh(wadah_warga, "Kepala", bagian.get("Kepala"), cat_bagian(cat, 1), JUMLAH_WARGA)
	mm_lengan = buat_multimesh(wadah_warga, "Lengan", bagian.get("Lengan"), cat_bagian(cat, 2), JUMLAH_WARGA * 2)
	mm_kaki = buat_multimesh(wadah_warga, "Kaki", bagian.get("Kaki"), cat_bagian(cat, 3), JUMLAH_WARGA * 2)
	mm_payung = buat_multimesh(wadah_warga, "Payung", bagian.get("Payung"), cat_payung, JUMLAH_PAYUNG)
	mm_bayang = buat_multimesh(wadah_warga, "Bayang", mesh_bayang, mat_bayang, JUMLAH_WARGA)

	for i in JUMLAH_WARGA:
		var warna := Color(WARNA_JAKET[i % WARNA_JAKET.size()])
		mm_jaket.set_instance_color(i, warna)
		mm_kepala.set_instance_color(i, Color(WARNA_KULIT[i % WARNA_KULIT.size()]))
		for sisi in 2:
			mm_lengan.set_instance_color(i * 2 + sisi, warna.darkened(0.08))
			mm_kaki.set_instance_color(i * 2 + sisi, Color("313b47").lerp(warna, 0.18))
		slot_warga.append({
			"aktif": false,
			"pernah": false,  # sudah pernah ditempatkan (isi awal boleh muncul dekat pemain)
			"jalur": PackedVector3Array(),  # titik rapat tiap 1 m di sepanjang trotoar
			"total": 0.0,
			"s": 0.0,
			"arah_jalur": 1.0,
			"laju": 1.05 + 0.04 * (i % 7),
			"pos": Vector3.ZERO,
			"yaw": 0.0,
			"kaget": 0.0,
			"tarik": Vector3.ZERO,  # selisih posisi setelah jatuh, meluruh kembali ke jalur
			"tinggi": TINGGI_WARGA[i % TINGGI_WARGA.size()],
			"seg_id": -1,
			"tunggu": 0.0,
			"tertabrak": false, "parah": false, "luka": false, "bangkit": 0.0, "durasi_jatuh": 2.4,
			"vel": Vector3.ZERO, "rot": Vector3.ZERO, "vrot": Vector3.ZERO, "waktu": 0.0, "darah_jatuh": false,
			"pose_acak": float(i) * 1.7,
			"p_pos": Vector3.ZERO, "p_vel": Vector3.ZERO, "p_rot": Vector3.ZERO, "p_vrot": Vector3.ZERO,
		})
		sembunyikan_warga(i)
	for i in JUMLAH_PAYUNG:
		mm_payung.set_instance_color(i, Color(WARNA_PAYUNG[i % WARNA_PAYUNG.size()]))
		mm_payung.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -50.0, 0.0)))

# Material NPC per bagian tubuh (rambut/wajah, kerah/ritsleting, tangan, sepatu digambar shader menurut `bagian`).
func cat_bagian(cat: ShaderMaterial, bagian_tubuh: int) -> ShaderMaterial:
	var m := cat.duplicate() as ShaderMaterial
	m.set_shader_parameter("bagian", bagian_tubuh)
	return m

func siapkan_bayang() -> void:
	if mat_bayang != null:
		return
	mat_bayang = ShaderMaterial.new()
	mat_bayang.shader = SHADER_BAYANG
	mesh_bayang = PlaneMesh.new()
	mesh_bayang.size = Vector2.ONE

# Blob shadow anak node kendaraan (ikut bergerak bersama node).
func tambah_bayang(node: Node3D, ukuran: Vector2) -> void:
	siapkan_bayang()
	var mi := MeshInstance3D.new()
	mi.name = "Bayang"
	mi.mesh = mesh_bayang
	mi.material_override = mat_bayang
	mi.scale = Vector3(ukuran.x, 1.0, ukuran.y)
	mi.position = Vector3(0.0, 0.035, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 70.0
	node.add_child(mi)

func buat_multimesh(induk: Node3D, label: String, mesh: Mesh, cat: Material, jumlah: int) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.mesh = mesh
	m.instance_count = jumlah
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = m
	node.material_override = cat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers = 2
	node.visibility_range_end = 52.0
	node.visibility_range_end_margin = 5.0
	induk.add_child(node)
	return m

func siapkan_kendaraan() -> void:
	var mesh_v := {}
	var src := MODEL_KENDARAAN.instantiate()
	for nama in ["AngkotBodi", "MotorBodi", "MotorStang", "RodaMobil", "RodaMotor"]:
		var n := src.find_child(nama, true, false) as MeshInstance3D
		if n != null and n.mesh != null:
			mesh_v[nama] = n.mesh
	src.free()

	var mesh_npc := {}
	var nsrc := MODEL_NPC.instantiate()
	for nama in ["Badan", "Kepala"]:
		var n := nsrc.find_child(nama, true, false) as MeshInstance3D
		if n != null and n.mesh != null:
			mesh_npc[nama] = n.mesh
	nsrc.free()

	var mat_lampu_depan := StandardMaterial3D.new()
	mat_lampu_depan.albedo_color = Color("fff0cc")
	mat_lampu_depan.emission_enabled = true
	mat_lampu_depan.emission = Color("fff0cc")
	mat_lampu_depan.emission_energy_multiplier = 2.4

	for i in JUMLAH_ANGKOT:
		var data := buat_angkot_visual(i, mesh_v, mesh_npc, mat_lampu_depan)
		kendaraan_osm.append(data)
	for i in JUMLAH_MOTOR:
		var data := buat_motor_visual(i, mesh_v, mesh_npc, mat_lampu_depan)
		kendaraan_osm.append(data)

func pasang_bodi(induk: Node3D, mesh: Mesh, warna: Color, aksen: Color, k_info: Dictionary) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 78.0
	mi.visibility_range_end_margin = 6.0
	if mesh != null:
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i)
			if m == null:
				continue
			var dup := m.duplicate() as StandardMaterial3D
			if dup == null:
				continue
			if m.resource_name == "Bodi":
				# Standar kendaraan Braga: cat metalik bervariasi, garis panel, kotoran jalan, clearcoat hujan, livery angkot.
				var sb := ShaderMaterial.new()
				sb.shader = SHADER_BODI
				sb.set_shader_parameter("peta_detail", NOISE_DETAIL)
				sb.set_shader_parameter("warna_bodi", warna)
				sb.set_shader_parameter("logam", 0.50)
				sb.set_shader_parameter("kasar", 0.20)
				sb.set_shader_parameter("livery_angkot", 0.0 if bool(k_info["motor"]) else 1.0)
				mi.set_surface_override_material(i, sb)
				continue
			elif m.resource_name == "Aksen":
				dup.albedo_color = aksen
				dup.emission_enabled = true
				dup.emission = aksen
				dup.emission_energy_multiplier = 2.0
			elif m.resource_name == "Rem":
				if k_info["mat_rem"] == null:
					k_info["mat_rem"] = dup
				dup = k_info["mat_rem"]
			mi.set_surface_override_material(i, dup)
	induk.add_child(mi)
	return mi

func tambah_lampu_depan(induk: Node3D, pos: Vector3, ukuran: Vector3, mat: Material) -> void:
	var bm := BoxMesh.new()
	bm.size = ukuran
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 78.0
	mi.visibility_range_end_margin = 6.0
	induk.add_child(mi)

# Lampu depan: genangan cahaya di aspal di depan kendaraan + kerucut kabut (terlihat di hujan/haze).
func tambah_sorot_kendaraan(node: Node3D, lampu: Vector3, jangkau: float, lebar_kerucut: float) -> void:
	if mat_cahaya_lampu == null:
		mat_cahaya_lampu = ShaderMaterial.new()
		mat_cahaya_lampu.shader = SHADER_GENANGAN
		mat_cahaya_lampu.set_shader_parameter("kuat", 2.6)
		mat_cahaya_lampu.set_shader_parameter("dasar", 0.09)
		mat_sorot_lampu = ShaderMaterial.new()
		mat_sorot_lampu.shader = SHADER_SOROT
		mat_sorot_lampu.set_shader_parameter("warna", Color("fff0cc"))
		mat_sorot_lampu.set_shader_parameter("kuat", 0.06)
	# Kotak volume: "bohlam" virtual 1,4 m di atas aspal, jangkau m di depan lampu (konvensi genangan_cahaya: bohlam = puncak - 0,5).
	var y_bohlam := 1.4
	var bawah := -0.5
	var atas := y_bohlam + 0.5
	var kotak := BoxMesh.new()
	kotak.size = Vector3(jangkau * 2.0, atas - bawah, jangkau * 2.0)
	var vol := MeshInstance3D.new()
	vol.name = "CahayaLampu"
	vol.mesh = kotak
	vol.material_override = mat_cahaya_lampu
	vol.position = Vector3(0.0, (atas + bawah) * 0.5, lampu.z + jangkau * 0.9)
	vol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vol.visibility_range_end = 55.0
	node.add_child(vol)
	var kerucut := CylinderMesh.new()
	kerucut.top_radius = 0.12
	kerucut.bottom_radius = lebar_kerucut * 2.2
	kerucut.height = jangkau * 1.5
	kerucut.radial_segments = 10
	kerucut.rings = 1
	kerucut.cap_top = false
	kerucut.cap_bottom = false
	var sorot := MeshInstance3D.new()
	sorot.name = "SorotLampu"
	sorot.mesh = kerucut
	sorot.material_override = mat_sorot_lampu
	sorot.rotation.x = -PI * 0.5 + 0.1  # puncak (UV.y = 0) di lampu, melebar ke depan dan sedikit turun
	sorot.position = lampu + Vector3(0.0, -kerucut.height * 0.5 * sin(0.1), kerucut.height * 0.5 * cos(0.1))
	sorot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sorot.visibility_range_end = 60.0
	node.add_child(sorot)

# Plat nomor Bandung (kode D) di belakang kendaraan, terbaca dari dekat saja.
func tambah_plat(node: Node3D, pos: Vector3, idx: int) -> void:
	var papan := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.42, 0.13, 0.015)
	papan.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("111317")
	mat.roughness = 0.5
	papan.material_override = mat
	papan.position = pos
	papan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	papan.visibility_range_end = 30.0
	node.add_child(papan)
	var teks := Label3D.new()
	teks.font = KIT.FONT_MONO
	teks.font_size = 64
	teks.pixel_size = 0.075 / 64.0
	teks.outline_size = 0
	teks.text = "D %d %s" % [1000 + (idx * 7919) % 9000, HURUF_PLAT[idx % HURUF_PLAT.size()]]
	teks.modulate = Color("e8e8e0")
	teks.double_sided = false
	teks.rotation.y = PI
	teks.position = pos + Vector3(0.0, 0.0, -0.01)
	teks.visibility_range_end = 22.0
	node.add_child(teks)

func buat_angkot_visual(idx: int, mesh_v: Dictionary, mesh_npc: Dictionary, mat_depan: Material) -> Dictionary:
	var info: Array = TRAYEK_ANGKOT[idx % TRAYEK_ANGKOT.size()]
	var warna := Color(info[1])
	var aksen := Color("42fff0")
	var node := Node3D.new()
	node.name = "AngkotOSM_%d" % idx
	node.visible = false
	wadah_lalu.add_child(node)
	tambah_bayang(node, Vector2(2.3, 4.6))

	var k := {
		"node": node,
		"motor": false,
		"roda": [] as Array[Node3D],
		"radius_roda": 0.32,
		"mat_rem": null,
		"aktif": false,
		"seg_idx": -1,
		"a": Vector3.ZERO,
		"b": Vector3.ZERO,
		"panjang": 20.0,
		"lebar": 8.0,
		"jarak": 0.0,
		"laju_target": 6.2 + 0.55 * idx,
		"laju": 0.0,
		"mengerem": false,
		"pos": Vector3.ZERO,
		"yaw": 0.0,
		"setengah_panjang": 1.75,
		"setengah_lebar": 0.86,
	}
	pasang_bodi(node, mesh_v.get("AngkotBodi"), warna, aksen, k)
	var rm: Mesh = mesh_v.get("RodaMobil")
	for sx in [-0.76, 0.76]:
		for sz in [-1.06, 1.06]:
			var r := pasang_bodi(node, rm, warna, aksen, k)
			r.position = Vector3(sx, 0.32, sz)
			(k["roda"] as Array[Node3D]).append(r)
	for sx in [-0.56, 0.56]:
		tambah_lampu_depan(node, Vector3(sx, 0.62, 1.73), Vector3(0.20, 0.09, 0.04), mat_depan)
	tambah_sorot_kendaraan(node, Vector3(0.0, 0.62, 1.75), 4.2, 0.7)
	tambah_plat(node, Vector3(0.0, 0.5, -1.77), idx)

	var lbl := Label3D.new()
	lbl.font = KIT.FONT_MONO
	lbl.font_size = 96
	lbl.pixel_size = 0.11 / 96.0
	lbl.outline_size = 0
	lbl.text = info[0]
	lbl.modulate = Color("aeffdb")
	lbl.double_sided = false
	lbl.position = Vector3(0.0, 1.62, 1.62)
	lbl.visibility_range_end = 56.0
	node.add_child(lbl)
	k["peng"] = buat_orang_kendaraan(node, mesh_npc, Vector3(-0.42, 0.95, 0.62), Color("3a5874"), Color("cfa082"), 0.0)
	return k

# Sopir atau pengendara (badan + kepala, origin di tengah badan) sebagai anak node kendaraan.
func buat_orang_kendaraan(induk: Node3D, mesh_npc: Dictionary, pos: Vector3, warna_badan: Color, warna_kepala: Color, miring: float) -> Node3D:
	var orang := Node3D.new()
	orang.name = "Pengendara"
	orang.position = pos
	induk.add_child(orang)
	for pasangan in [["Badan", warna_badan], ["Kepala", warna_kepala]]:
		var m: Mesh = mesh_npc.get(pasangan[0])
		if m == null:
			continue
		var cat := StandardMaterial3D.new()
		cat.albedo_color = pasangan[1]
		cat.roughness = 0.75
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = cat
		mi.position = Vector3(0.0, -0.95, 0.0)
		mi.rotation.x = miring
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 78.0
		mi.visibility_range_end_margin = 6.0
		orang.add_child(mi)
	return orang

func buat_motor_visual(idx: int, mesh_v: Dictionary, mesh_npc: Dictionary, mat_depan: Material) -> Dictionary:
	var warna := Color(WARNA_MOTOR[idx % WARNA_MOTOR.size()])
	var aksen := Color("ff9636")
	var node := Node3D.new()
	node.name = "MotorOSM_%d" % idx
	node.visible = false
	wadah_lalu.add_child(node)
	tambah_bayang(node, Vector2(0.9, 2.1))

	var k := {
		"node": node,
		"motor": true,
		"roda": [] as Array[Node3D],
		"radius_roda": 0.27,
		"mat_rem": null,
		"aktif": false,
		"seg_idx": -1,
		"a": Vector3.ZERO,
		"b": Vector3.ZERO,
		"panjang": 20.0,
		"lebar": 8.0,
		"jarak": 0.0,
		"laju_target": 7.4 + 0.5 * idx,
		"laju": 0.0,
		"mengerem": false,
		"pos": Vector3.ZERO,
		"yaw": 0.0,
		"setengah_panjang": 0.95,
		"setengah_lebar": 0.36,
	}
	pasang_bodi(node, mesh_v.get("MotorBodi"), warna, aksen, k)
	var stang := Node3D.new()
	stang.position = Vector3(0.0, 0.94, 0.46)
	stang.rotation.x = -0.18
	node.add_child(stang)
	pasang_bodi(stang, mesh_v.get("MotorStang"), warna, aksen, k)
	var rm: Mesh = mesh_v.get("RodaMotor")
	for sz in [-0.58, 0.62]:
		var r := pasang_bodi(node, rm, warna, aksen, k)
		r.position = Vector3(0.0, 0.27, sz)
		(k["roda"] as Array[Node3D]).append(r)
	tambah_lampu_depan(node, Vector3(0.0, 0.86, 0.62), Vector3(0.14, 0.09, 0.04), mat_depan)
	tambah_sorot_kendaraan(node, Vector3(0.0, 0.86, 0.66), 3.0, 0.4)
	tambah_plat(node, Vector3(0.0, 0.62, -0.95), idx + JUMLAH_ANGKOT)

	var peng := Node3D.new()
	peng.position = Vector3(0.0, 0.90, -0.15)
	node.add_child(peng)
	var mat_org := StandardMaterial3D.new()
	mat_org.albedo_color = Color(JAKET_PENGENDARA[idx % JAKET_PENGENDARA.size()])
	mat_org.roughness = 0.78
	var mat_helm := StandardMaterial3D.new()
	mat_helm.albedo_color = Color("cfd8dc")
	mat_helm.roughness = 0.25
	mat_helm.metallic = 0.35
	for pair in [["Badan", mat_org], ["Kepala", mat_helm]]:
		var m: Mesh = mesh_npc.get(pair[0])
		if m != null:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			mi.material_override = pair[1]
			mi.position = Vector3(0.0, -0.95, 0.0)
			mi.rotation.x = 0.20
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 78.0
			mi.visibility_range_end_margin = 6.0
			peng.add_child(mi)
	k["peng"] = peng
	return k

func _process(dt: float) -> void:
	if peta_osm == null:
		return
	var fokus := peta_osm.posisi_fokus() as Vector3
	var di_inti := DETAIL.INTI.has_point(Vector2(fokus.x, fokus.z))
	if not visible:
		visible = true
	wadah_warga.visible = not di_inti  # zona inti punya pejalan sendiri; lalu lintas berjalan di seluruh peta
	jam += dt
	segarkan_daftar_segmen()
	if not di_inti:
		perbarui_warga(fokus, dt)
	perbarui_lalu_lintas(fokus, dt)
	perbarui_bajak_osm(dt)

func segarkan_daftar_segmen() -> void:
	var keys: Array = peta_osm.chunk_aktif.keys()
	keys.sort()
	var tanda := ",".join(keys)
	if tanda == tanda_chunk_terakhir:
		return
	tanda_chunk_terakhir = tanda
	seg_jalan_kaki.clear()
	ujung_seg.clear()
	seg_kendaraan.clear()
	aspal.clear()
	aspal_setengah.clear()
	var zona_inti_warga := DETAIL.INTI.grow(4.0)
	for k_raw in keys:
		var raw: Dictionary = peta_osm.chunks_data.get(k_raw, {})
		for seg in raw.get("jalan", []):
			var a := Vector3(float(seg.a[0]), 0.0, float(seg.a[1]))
			var b := Vector3(float(seg.b[0]), 0.0, float(seg.b[1]))
			var panjang := a.distance_to(b)
			if panjang < 9.0:
				if str(seg.get("kelas", "")) not in ["footway", "steps", "path", "pedestrian", "cycleway"]:
					aspal.append(Vector4(a.x, a.z, b.x, b.z))
					aspal_setengah.append(float(seg.get("lebar", 6.0)) * 0.5)
					var lebar_p := float(seg.get("lebar", 6.0))
					var a_p := Vector2(a.x, a.z)
					var b_p := Vector2(b.x, b.z)
					var mid_p := (a_p + b_p) * 0.5
					var dalam := DETAIL.INTI.has_point(mid_p) or DETAIL.INTI.has_point(a_p) or DETAIL.INTI.has_point(b_p)
					if lebar_p >= 3.5 and panjang >= 2.0 and not KAIT_OSM.has_point(mid_p) and (KORIDOR_BRAGA.has_point(mid_p) or not dalam):
						seg_kendaraan.append({"a": a, "b": b, "mid": (a + b) * 0.5, "panjang": panjang, "lebar": lebar_p})
				continue
			var a2 := Vector2(a.x, a.z)
			var b2 := Vector2(b.x, b.z)
			var mid2 := (a2 + b2) * 0.5
			var lebar := float(seg.get("lebar", 6.0))
			var kelas := str(seg.get("kelas", ""))
			var jalan_kend := kelas not in ["footway", "steps", "path", "pedestrian", "cycleway"]
			if jalan_kend:
				aspal.append(Vector4(a.x, a.z, b.x, b.z))
				aspal_setengah.append(lebar * 0.5)
			if (bool(seg.get("trotoar", false)) or not jalan_kend) and not zona_inti_warga.has_point(a2) and not zona_inti_warga.has_point(b2) and not zona_inti_warga.has_point(mid2):
				seg_jalan_kaki.append({"a": a, "b": b, "mid": (a + b) * 0.5, "panjang": panjang, "lebar": lebar})
				for ujung in [a, b]:
					var kunci := kunci_titik(ujung)
					if not ujung_seg.has(kunci):
						ujung_seg[kunci] = []
					ujung_seg[kunci].append(seg_jalan_kaki.size() - 1)
			# Lalu lintas memakai semua ruas jalan kendaraan (juga yang pendek) agar rute tidak putus;
			# zona inti hanya dilewati lewat koridor Jalan Braga buatan tangan di bawah.
			var di_koridor := KORIDOR_BRAGA.has_point(mid2)
			var di_inti_mid := DETAIL.INTI.has_point(mid2) or DETAIL.INTI.has_point(a2) or DETAIL.INTI.has_point(b2)
			if jalan_kend and lebar >= 3.5 and panjang >= 2.0 and not KAIT_OSM.has_point(mid2) and (di_koridor or not di_inti_mid):
				seg_kendaraan.append({"a": a, "b": b, "mid": (a + b) * 0.5, "panjang": panjang, "lebar": lebar})
	# Jalan Braga buatan tangan (8 m, x = 18): ujung utara buntu (simpang), ujung selatan menyambung ke jalan OSM.
	var panjang_braga := BRAGA_UTARA.distance_to(BRAGA_SELATAN)
	seg_kendaraan.append({"a": BRAGA_UTARA, "b": BRAGA_SELATAN, "mid": (BRAGA_UTARA + BRAGA_SELATAN) * 0.5, "panjang": panjang_braga, "lebar": 8.0})
	seg_kendaraan.append({"a": BRAGA_SELATAN, "b": BRAGA_SAMBUNG, "mid": (BRAGA_SELATAN + BRAGA_SAMBUNG) * 0.5, "panjang": BRAGA_SELATAN.distance_to(BRAGA_SAMBUNG), "lebar": 9.0})

func kunci_titik(v: Vector3) -> Vector2i:
	return Vector2i(roundi(v.x * 10.0), roundi(v.z * 10.0))

func perbarui_warga(fokus: Vector3, dt: float) -> void:
	var hujan_nyala := cuaca == null or bool(cuaca.get("aktif_hujan"))
	var daftar_kendarai := get_tree().get_nodes_in_group("kendaraan_kendarai")
	var cam := get_viewport().get_camera_3d()
	var jatah_tempat := 4  # batasi pembangunan jalur per frame
	for i in JUMLAH_WARGA:
		var st := slot_warga[i]
		st["kaget"] = maxf(0.0, float(st["kaget"]) - dt)
		var skala := float(st["tinggi"]) / 1.69
		if not bool(st["aktif"]):
			if float(st["tunggu"]) > 0.0:
				st["tunggu"] = float(st["tunggu"]) - dt
				continue
			if jatah_tempat <= 0:
				continue
			jatah_tempat -= 1
			if not tempatkan_warga(i, fokus, cam):
				st["tunggu"] = 0.3 if not seg_jalan_kaki.is_empty() else 0.0
				continue
		elif not bool(st["tertabrak"]) and (st["pos"] as Vector3).distance_squared_to(fokus) > 80.0 * 80.0:
			lepas_warga(i)  # jauh di luar pandangan
			continue

		if bool(st["tertabrak"]):
			proses_jatuh(st, dt, skala)
			pose_jatuh_osm(i, st)
			if not bool(st["tertabrak"]):
				st["tarik"] = (st["pos"] as Vector3) - titik_jalur(st)
				st["pos"] = titik_jalur(st) + (st["tarik"] as Vector3)
			continue

		# Jalan terus di sepanjang jalur; di ujung jalur hanya menghilang bila sudah di luar pandangan.
		var s := float(st["s"]) + float(st["arah_jalur"]) * float(st["laju"]) * dt
		var total := float(st["total"])
		if s >= total or s <= 0.0:
			if (st["pos"] as Vector3).distance_squared_to(fokus) > 58.0 * 58.0:
				lepas_warga(i)
				continue
			if s >= total and float(st["arah_jalur"]) > 0.0 and lanjutkan_jalur(st):
				s = float(st["s"])
				total = float(st["total"])
			else:
				s = clampf(s, 0.0, total)
				st["arah_jalur"] = -float(st["arah_jalur"])  # benar-benar buntu: berbalik (diputar halus di bawah)
		st["s"] = s
		var tarik: Vector3 = st["tarik"]
		tarik = tarik.lerp(Vector3.ZERO, minf(dt * 1.4, 1.0))
		st["tarik"] = tarik
		var p := titik_jalur(st) + tarik
		var arah_jalan := tangen_jalur(st) * float(st["arah_jalur"])
		st["pos"] = p
		# Putar badan dibatasi kecepatan sudut: frame tersendat tidak membuat warga berbalik seketika.
		var yaw_lama := float(st["yaw"])
		var yaw_halus := lerp_angle(yaw_lama, atan2(arah_jalan.x, arah_jalan.z), minf(dt * 8.0, 1.0))
		st["yaw"] = rotate_toward(yaw_lama, yaw_halus, minf(5.0 * dt, 0.6))
		var ayun := sin(jam * TAU * 1.8 + i * 0.7)

		if cek_tabrak_kendaraan(st, p, skala, i < JUMLAH_PAYUNG and hujan_nyala, daftar_kendarai):
			proses_jatuh(st, dt, skala)
			pose_jatuh_osm(i, st)
			continue
		if is_instance_valid(kurir) and not bool(kurir.get("sedang_mengemudi")):
			if kurir.velocity.length() > 3.0 and kurir.global_position.distance_squared_to(p) < 4.84:
				st["kaget"] = 1.6
		for v_item in daftar_kendarai:
			var v_node := v_item as Node3D
			if v_node != null and v_node.global_position.distance_squared_to(p) < 5.76:
				st["kaget"] = 1.6
				break
		pose_warga_osm(i, p, float(st["yaw"]), ayun, -1.0, float(st["kaget"]), float(st["tinggi"]), hujan_nyala)

# Ujung jalur tercapai di dalam pandangan (ujung ruas, atau jalur terpotong di depan jalan lebar): sambung ke ruas
# trotoar yang ujungnya <= 14 m dari warga (simpul ruas ada di tengah persimpangan), paling searah langkah (belok boleh, balik arah tidak), mulai dari posisi
# warga sekarang. false bila tidak ada sambungan yang layak.
func lanjutkan_jalur(st: Dictionary) -> bool:
	var pos: Vector3 = st["pos"]
	var arah := tangen_jalur(st)
	var calon: Array[Vector3] = []  # x = indeks ruas, y = 1 bila mulai dari a, z = skor
	for k in seg_jalan_kaki.size():
		if k == int(st["seg_id"]):
			continue
		var seg := seg_jalan_kaki[k]
		var a: Vector3 = seg["a"]
		var b: Vector3 = seg["b"]
		var dari_a := pos.distance_squared_to(a) <= pos.distance_squared_to(b)
		var dekat := a if dari_a else b
		if pos.distance_squared_to(dekat) > 196.0:
			continue
		var skor := arah.dot(dekat.direction_to(b if dari_a else a))
		if skor > -0.35:
			calon.append(Vector3(k, int(dari_a), skor))
	calon.sort_custom(func(x: Vector3, y: Vector3) -> bool: return x.z > y.z)
	for n in mini(calon.size(), 3):
		var c := calon[n]
		var jalur := bangun_jalur(int(c.x), c.y > 0.5, float(st.get("sisi", 1.0)), pos)
		if jalur.size() < 12 or jalur[0].distance_to(pos) > 0.6:
			continue  # terlalu pendek, atau awalnya terpangkas (warga di atas aspal) sehingga akan melompat
		st["jalur"] = jalur
		st["total"] = float(jalur.size() - 1)
		st["seg_id"] = int(c.x)
		st["s"] = 0.0
		st["tarik"] = Vector3.ZERO
		return true
	return false

func titik_jalur(st: Dictionary) -> Vector3:
	var jalur: PackedVector3Array = st["jalur"]
	var s := clampf(float(st["s"]), 0.0, float(jalur.size() - 1) - 0.001)
	var n := floori(s)
	return jalur[n].lerp(jalur[n + 1], s - n)

func tangen_jalur(st: Dictionary) -> Vector3:
	var jalur: PackedVector3Array = st["jalur"]
	var n := clampi(floori(float(st["s"])), 0, jalur.size() - 2)
	return (jalur[n + 1] - jalur[n]).normalized()

func lepas_warga(i: int) -> void:
	slot_warga[i]["aktif"] = false
	slot_warga[i]["tunggu"] = 0.3
	sembunyikan_warga(i)

# Tabrakan kendaraan kendarai: sama dengan warga Jalan Braga (ambang laju, jatuh, bangkit, darah).
func cek_tabrak_kendaraan(st: Dictionary, pos_warga: Vector3, skala: float, punya_payung: bool, daftar_kendarai: Array) -> bool:
	for v_item in daftar_kendarai:
		var veh := v_item as RigidBody3D
		if veh == null:
			continue
		var v_veh: Vector3 = veh.linear_velocity
		var laju := v_veh.length()
		if laju <= 1.35:
			continue
		var loc := veh.global_transform.affine_inverse() * pos_warga
		var jenis_v := int(veh.get("jenis"))
		var hx := 1.05 if jenis_v == 0 else 0.58
		var hz := 1.88 if jenis_v == 0 else 1.12
		if absf(loc.x) >= hx or absf(loc.z) >= hz or absf(loc.y) >= 1.7:
			continue
		var samping := pos_warga - veh.global_position
		samping.y = 0.0
		samping = samping.normalized() if samping.length_squared() > 0.001 else veh.global_transform.basis.x
		var berdarah := laju > 5.5
		var parah := laju > 9.5
		st["tertabrak"] = true
		st["luka"] = berdarah
		st["parah"] = parah
		st["bangkit"] = 0.0
		st["durasi_jatuh"] = 10.5 if parah else (3.8 if berdarah else 2.2)
		st["waktu"] = 0.0
		st["darah_jatuh"] = false
		st["pos"] = pos_warga + Vector3(0.0, 0.90 * skala, 0.0)
		st["y0"] = pos_warga.y
		if not berdarah:
			st["vel"] = v_veh * 0.82 + samping + Vector3.UP * 0.95
			st["vrot"] = Vector3(randf_range(2.5, 4.5), randf_range(-2.5, 2.5), randf_range(-3.0, 3.0))
		elif not parah:
			st["vel"] = v_veh * 1.02 + samping * 1.8 + Vector3.UP * clampf(1.4 + laju * 0.18, 1.8, 3.2)
			st["vrot"] = Vector3(randf_range(4.5, 7.5), randf_range(-4.0, 4.0), randf_range(-5.0, 5.0))
		else:
			st["vel"] = v_veh * 1.12 + samping * 2.4 + Vector3.UP * clampf(2.0 + laju * 0.24, 2.6, 4.6)
			st["vrot"] = Vector3(randf_range(6.0, 9.5), randf_range(-5.5, 5.5), randf_range(-6.5, 6.5))
		st["rot"] = Vector3(0.0, float(st["yaw"]), 0.0)
		if punya_payung:
			st["p_pos"] = pos_warga + Vector3(0.0, 1.5, 0.0)
			st["p_vel"] = (st["vel"] as Vector3) * 0.8 + Vector3.UP * 1.6
			st["p_rot"] = Vector3.ZERO
			st["p_vrot"] = Vector3(randf_range(-6.0, 6.0), randf_range(-6.0, 6.0), randf_range(-6.0, 6.0))
		var gore := EFEK_GORE.dapatkan(self)
		if gore != null:
			gore.picu_tabrak_npc(st["pos"], v_veh, 0.28 if not berdarah else clampf((laju - 5.0) / 7.5, 0.30, 1.0), berdarah)
		if veh.has_method("terima_hentakan_ringan"):
			veh.terima_hentakan_ringan(clampf(laju / 8.5, 0.25, 0.95))
		for lain in slot_warga:
			if lain != st and bool(lain["aktif"]) and not bool(lain["tertabrak"]) and (lain["pos"] as Vector3).distance_squared_to(pos_warga) < 36.0:
				lain["kaget"] = 2.6
		return true
	return false

func proses_jatuh(st: Dictionary, dt: float, skala: float) -> void:
	var waktu := float(st["waktu"]) + dt
	st["waktu"] = waktu
	var pos: Vector3 = st["pos"]
	var vel: Vector3 = st["vel"]
	var rot: Vector3 = st["rot"]
	var vrot: Vector3 = st["vrot"]
	var y_dasar := float(st.get("y0", 0.0))
	var y_lantai := y_dasar + 0.16
	if waktu >= float(st["durasi_jatuh"]):
		var bangkit := minf(1.0, float(st["bangkit"]) + dt / 0.85)
		st["bangkit"] = bangkit
		pos.y = lerpf(y_lantai, y_dasar + 0.90 * skala, smoothstep(0.0, 1.0, bangkit))
		rot.x = lerpf(rot.x, 0.0, minf(dt * 8.0, 1.0))
		rot.z = lerpf(rot.z, 0.0, minf(dt * 8.0, 1.0))
		st["pos"] = pos
		st["rot"] = rot
		if bangkit >= 1.0:
			st["tertabrak"] = false
			st["bangkit"] = 0.0
			st["kaget"] = 1.8
			st["pos"] = pos - Vector3(0.0, 0.90 * skala, 0.0)
		return
	vel.y -= 15.5 * dt
	pos += vel * dt
	if pos.y <= y_lantai:
		pos.y = y_lantai
		if bool(st["parah"]) and not bool(st["darah_jatuh"]):
			st["darah_jatuh"] = true
			var gore := EFEK_GORE.dapatkan(self)
			if gore != null:
				gore.tambah_genangan(pos, 0.65)
		vel.y = -vel.y * 0.22 if vel.y < -2.2 else 0.0
		vel.x = move_toward(vel.x, 0.0, 7.5 * dt)
		vel.z = move_toward(vel.z, 0.0, 7.5 * dt)
		rot.x = lerpf(rot.x, PI * 0.5, minf(dt * 10.0, 1.0))
		rot.z = lerpf(rot.z, 0.0, minf(dt * 10.0, 1.0))
		vrot *= maxf(0.0, 1.0 - 8.5 * dt)
	else:
		rot += vrot * dt
	var p_vel: Vector3 = st["p_vel"]
	var p_pos: Vector3 = st["p_pos"]
	var p_rot: Vector3 = st["p_rot"]
	var p_vrot: Vector3 = st["p_vrot"]
	p_vel.y -= 11.0 * dt
	p_pos += p_vel * dt
	if p_pos.y <= y_dasar + 0.10:
		p_pos.y = y_dasar + 0.10
		p_vel = Vector3(move_toward(p_vel.x, 0.0, 6.0 * dt), 0.0, move_toward(p_vel.z, 0.0, 6.0 * dt))
		p_rot.z = lerpf(p_rot.z, PI * 0.46, minf(dt * 8.0, 1.0))
		p_vrot *= maxf(0.0, 1.0 - 7.0 * dt)
	else:
		p_rot += p_vrot * dt
	st["pos"] = pos
	st["vel"] = vel
	st["rot"] = rot
	st["vrot"] = vrot
	st["p_pos"] = p_pos
	st["p_vel"] = p_vel
	st["p_rot"] = p_rot
	st["p_vrot"] = p_vrot

func pose_jatuh_osm(i: int, st: Dictionary) -> void:
	var skala := float(st["tinggi"]) / 1.69
	var lebar := 0.94 + 0.04 * (i % 4)
	var pusat := Vector3(0.0, 0.90, 0.0)
	var f := Transform3D(Basis.from_euler(st["rot"]).scaled_local(Vector3(lebar, skala, lebar)), st["pos"]) * Transform3D(Basis.IDENTITY, -pusat)
	mm_jaket.set_instance_transform(i, f)
	mm_kepala.set_instance_transform(i, f)
	var pb: Vector3 = st["pos"]
	mm_bayang.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1.4, 1.0, 1.4)), Vector3(pb.x, 0.03, pb.z)))
	var acak := float(st["pose_acak"])
	var sisa := 1.0 - float(st["bangkit"])
	var goyang := clampf((st["vel"] as Vector3).length() * 0.08, 0.0, 0.45) * sin(jam * 10.0 + acak)
	for j in 2:
		var sisi := -1.0 if j == 0 else 1.0
		var rot_lengan := Vector3(-1.35 + goyang * sisi + 0.3 * sin(acak + j), 0.0, sisi * (0.65 + 0.25 * cos(acak))) * sisa
		mm_lengan.set_instance_transform(i * 2 + j, f * Transform3D(Basis.from_euler(rot_lengan), Vector3(sisi * 0.215, 1.36, 0.0)))
		var rot_kaki := Vector3(0.35 * sin(acak + j * 1.7) + goyang * -sisi, 0.0, sisi * 0.28) * sisa
		mm_kaki.set_instance_transform(i * 2 + j, f * Transform3D(Basis.from_euler(rot_kaki), Vector3(sisi * 0.095, 0.86, 0.0)))
	if i < JUMLAH_PAYUNG:
		mm_payung.set_instance_transform(i, Transform3D(Basis.from_euler(st["p_rot"]).scaled_local(Vector3(1.0, skala, 1.0)), st["p_pos"]))

# Pilih ruas trotoar lalu bangun jalur panjang yang menyambung lewat persimpangan.
# Isi awal boleh dekat pemain; selanjutnya hanya muncul di luar jangkauan pandang (> 58 m atau di luar frustum).
func tempatkan_warga(idx: int, fokus: Vector3, cam: Camera3D) -> bool:
	if seg_jalan_kaki.is_empty():
		return false
	var st := slot_warga[idx]
	var awal := not bool(st["pernah"])
	var jarak_min := 8.0 if awal else 52.0
	var jarak_maks := 60.0 if awal else 78.0
	var dipakai := {}
	for j in JUMLAH_WARGA:
		if j != idx and bool(slot_warga[j]["aktif"]):
			var sid := int(slot_warga[j]["seg_id"])
			dipakai[sid] = int(dipakai.get(sid, 0)) + 1
	var kandidat: Array[int] = []
	for s_idx in seg_jalan_kaki.size():
		var d := ((seg_jalan_kaki[s_idx]["mid"] as Vector3) - fokus).length()
		if d >= jarak_min and d <= jarak_maks:
			kandidat.append(s_idx)
	if kandidat.is_empty():
		return false
	var coba := mini(kandidat.size(), 8)
	var mulai := (idx * 7 + floori(jam * 3.0)) % kandidat.size()
	var urut: Array[int] = []
	for n in kandidat.size():
		urut.append(kandidat[(mulai + n) % kandidat.size()])
	urut.sort_custom(func(x: int, y: int) -> bool: return int(dipakai.get(x, 0)) < int(dipakai.get(y, 0)))
	for n in coba:
		var sid := urut[n]
		var jalur := bangun_jalur(sid, (idx + n) % 2 == 0, 1.0 if (idx / 2 + n) % 2 == 0 else -1.0)
		if jalur.size() < 40:
			continue
		var mulai_s := 0.0
		if awal:
			mulai_s = float(jalur.size() - 1) * (0.1 + 0.07 * float(idx % 6))
		var p := jalur[int(mulai_s)]
		if not awal and cam != null and cam.is_position_in_frustum(p) and p.distance_to(fokus) < 56.0:
			continue
		st["aktif"] = true
		st["pernah"] = true
		st["seg_id"] = sid
		st["jalur"] = jalur
		st["total"] = float(jalur.size() - 1)
		st["sisi"] = 1.0 if (idx / 2 + n) % 2 == 0 else -1.0
		st["s"] = mulai_s
		st["arah_jalur"] = 1.0
		st["tarik"] = Vector3.ZERO
		st["tertabrak"] = false
		st["kaget"] = 0.0
		st["pos"] = titik_jalur(st)
		var tg := tangen_jalur(st)
		st["yaw"] = atan2(tg.x, tg.z)
		return true
	return false

# Jalur trotoar sepanjang <= 170 m yang mengikuti ruas bersambung (belokan paling lurus lebih dulu),
# disampel tiap 1 m. Dipotong sebelum zona inti atau aspal jalan lain yang lebih lebar dari 12 m.
func bangun_jalur(awal_idx: int, dari_a: bool, sisi: float, awal_pos := Vector3.INF) -> PackedVector3Array:
	var titik := PackedVector3Array()
	if awal_pos.is_finite():
		titik.append(awal_pos)  # sambungan mulus dari posisi warga saat jalur diperpanjang
	var cur := awal_idx
	var arah_dari_a := dari_a
	var kunjungan := {}
	var panjang := 0.0
	for langkah in 14:
		kunjungan[cur] = true
		var seg := seg_jalan_kaki[cur]
		var p: Vector3 = seg["a"] if arah_dari_a else seg["b"]
		var q: Vector3 = seg["b"] if arah_dari_a else seg["a"]
		var u := p.direction_to(q)
		var geser := Vector3(-u.z, 0.0, u.x) * sisi * (float(seg["lebar"]) * 0.5 + 0.65)
		titik.append(p + geser)
		titik.append(q + geser)
		panjang += float(seg["panjang"])
		if panjang >= 170.0:
			break
		var terbaik := -1
		var dot_terbaik := 0.3
		for k in ujung_seg.get(kunci_titik(q), []):
			if kunjungan.has(k):
				continue
			var lain := seg_jalan_kaki[k]
			var dari_a_lain := kunci_titik(lain["a"]) == kunci_titik(q)
			var ujung_lain: Vector3 = lain["b"] if dari_a_lain else lain["a"]
			var d := u.dot(q.direction_to(ujung_lain))
			if d > dot_terbaik:
				dot_terbaik = d
				terbaik = k
		if terbaik < 0:
			break
		cur = terbaik
		arah_dari_a = kunci_titik(seg_jalan_kaki[cur]["a"]) == kunci_titik(q)
	var rapat := sampel_polyline(titik, 1.0)
	return potong_jalur(rapat)

func sampel_polyline(titik: PackedVector3Array, langkah: float) -> PackedVector3Array:
	var hasil := PackedVector3Array()
	if titik.size() < 2:
		return hasil
	hasil.append(titik[0])
	var sisa := langkah
	for i in range(1, titik.size()):
		var a := titik[i - 1]
		var b := titik[i]
		var panjang := a.distance_to(b)
		if panjang < 0.001:
			continue
		var pos := sisa
		while pos <= panjang:
			hasil.append(a.lerp(b, pos / panjang))
			pos += langkah
		sisa = pos - panjang
	return hasil

func potong_jalur(rapat: PackedVector3Array) -> PackedVector3Array:
	if rapat.size() < 2:
		return rapat
	var minx := rapat[0].x
	var maxx := rapat[0].x
	var minz := rapat[0].z
	var maxz := rapat[0].z
	for v in rapat:
		minx = minf(minx, v.x)
		maxx = maxf(maxx, v.x)
		minz = minf(minz, v.z)
		maxz = maxf(maxz, v.z)
	var dekat: Array[int] = []
	for i in aspal.size():
		var r := aspal[i]
		if minf(r.x, r.z) > maxx + 8.0 or maxf(r.x, r.z) < minx - 8.0 or minf(r.y, r.w) > maxz + 8.0 or maxf(r.y, r.w) < minz - 8.0:
			continue
		dekat.append(i)
	var hasil := PackedVector3Array()
	var run := 0
	for n in rapat.size():
		var di := di_aspal(rapat[n], dekat)
		if di and DETAIL.INTI.grow(1.5).has_point(Vector2(rapat[n].x, rapat[n].z)):
			break  # zona inti punya pejalan sendiri
		run = run + 1 if di else 0
		if run > 12:
			hasil.resize(maxi(0, hasil.size() - 12))
			break
		hasil.append(rapat[n])
	# Buang awal jalur bila dimulai di atas aspal.
	var mulai := 0
	while mulai < hasil.size() and di_aspal(hasil[mulai], dekat):
		mulai += 1
	return hasil.slice(mulai)

func di_aspal(p: Vector3, indeks: Array[int]) -> bool:
	if DETAIL.INTI.grow(1.5).has_point(Vector2(p.x, p.z)):
		return true
	var p2 := Vector2(p.x, p.z)
	for i in indeks:
		var r := aspal[i]
		var dekat := Geometry2D.get_closest_point_to_segment(p2, Vector2(r.x, r.y), Vector2(r.z, r.w))
		if p2.distance_to(dekat) < aspal_setengah[i] - 0.25:
			return true
	return false

func sembunyikan_warga(i: int) -> void:
	var nol := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -50.0, 0.0))
	mm_jaket.set_instance_transform(i, nol)
	mm_kepala.set_instance_transform(i, nol)
	mm_lengan.set_instance_transform(i * 2, nol)
	mm_lengan.set_instance_transform(i * 2 + 1, nol)
	mm_kaki.set_instance_transform(i * 2, nol)
	mm_kaki.set_instance_transform(i * 2 + 1, nol)
	if i < JUMLAH_PAYUNG:
		mm_payung.set_instance_transform(i, nol)
	mm_bayang.set_instance_transform(i, nol)

func pose_warga_osm(i: int, p: Vector3, yaw: float, ayun: float, dur_obrol: float, kaget: float, tinggi: float, hujan: bool) -> void:
	var basis := Basis(Vector3.UP, yaw)
	var skala := tinggi / 1.69
	var lebar := 0.94 + 0.04 * (i % 4)
	var f := Transform3D(basis.scaled_local(Vector3(lebar, skala, lebar)), p)
	var bob := absf(ayun) * 0.032
	mm_bayang.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.95, 1.0, 0.95)), Vector3(p.x, 0.03, p.z)))
	mm_jaket.set_instance_transform(i, f.translated_local(Vector3(0.0, bob, 0.0)))
	var angguk := 0.010 * sin(jam * 2.2 + i)
	mm_kepala.set_instance_transform(i, f.translated_local(Vector3(0.0, bob + angguk, 0.0)))
	var punya_payung := i < JUMLAH_PAYUNG and hujan
	for j in 2:
		var sisi := -1.0 if j == 0 else 1.0
		var langkah := ayun * sisi
		var bahu := Vector3(sisi * 0.215, 1.36 + bob, 0.0)
		var gestur := langkah * -0.40
		if kaget > 0.0:
			gestur = -2.2 + sin(jam * 14.0 + j) * 0.25
		elif dur_obrol >= 0.0 and j == 1:
			gestur = -0.50 - 0.22 * sin(dur_obrol * 5.6 + i)
		if punya_payung and j == 1:
			gestur = -0.78
			var tangan := f * (bahu + Basis(Vector3.RIGHT, gestur) * Vector3(0.0, -0.39, 0.0))
			mm_payung.set_instance_transform(i, Transform3D(basis.scaled_local(Vector3(1.0, skala, 1.0)), tangan))
		mm_lengan.set_instance_transform(i * 2 + j, f * Transform3D(Basis(Vector3.RIGHT, gestur), bahu))
		var pinggul := Vector3(sisi * 0.095, 0.86 + bob, 0.0)
		mm_kaki.set_instance_transform(i * 2 + j, f * Transform3D(Basis(Vector3.RIGHT, langkah * 0.35), pinggul))
	if i < JUMLAH_PAYUNG and not punya_payung:
		mm_payung.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -50.0, 0.0)))

func perbarui_lalu_lintas(fokus: Vector3, dt: float) -> void:
	var daftar_kendarai := get_tree().get_nodes_in_group("kendaraan_kendarai")
	var cam := get_viewport().get_camera_3d()
	var mesin_terbaik_d2 := 22.0 * 22.0
	var mesin_terbaik: Dictionary = {"aktif": false, "pos": Vector3.ZERO, "laju": 0.0, "motor": false}

	for idx in kendaraan_osm.size():
		var k := kendaraan_osm[idx]
		var node: Node3D = k["node"]
		if bool(k.get("tertabrak", false)):
			proses_tertabrak_osm(k, node, dt, fokus)
			continue
		if float(k.get("jeda_respawn", 0.0)) > 0.0:
			k["jeda_respawn"] = float(k["jeda_respawn"]) - dt
			node.visible = false
			continue
		proses_pengendara_jatuh(k, dt)
		if not bool(k["aktif"]):
			if not tempatkan_kendaraan(idx, fokus, cam):
				node.visible = false
				continue
		elif (k["pos"] as Vector3).distance_squared_to(fokus) > 110.0 * 110.0:
			k["aktif"] = false  # jauh di luar pandangan; muncul lagi di tempat lain di luar pandangan
			node.visible = false
			continue

		var u := Vector3.ZERO
		var pos := Vector3.ZERO
		var laju := float(k["laju"])
		var panjang := float(k["panjang"])
		var a: Vector3 = k["a"]
		var b: Vector3 = k["b"]
		var lat := move_toward(float(k["lat"]), float(k["lebar"]) * 0.24, 1.5 * dt)
		k["lat"] = lat
		if float(k.get("uturn", -1.0)) >= 0.0:
			# Putar balik di ujung jalan buntu: setengah lingkaran dari lajur kiri ke lajur seberang.
			var th := float(k["uturn"]) + minf(laju, 3.2) * dt / maxf(lat, 0.8)
			var arah: Vector3 = k["u_arah"]
			var kiri := Vector3(arah.z, 0.0, -arah.x)
			var c: Vector3 = k["u_pusat"]
			var r := float(k["u_r"])
			pos = c + kiri * r * cos(th) + arah * r * sin(th)
			u = (-kiri * sin(th) + arah * cos(th)).normalized()
			laju = move_toward(laju, 3.2, 6.0 * dt)
			if th >= PI:
				k["uturn"] = -1.0
				tetapkan_segmen(k, b, a, panjang, float(k["lebar"]), r)
			else:
				k["uturn"] = th
		else:
			u = a.direction_to(b)
			var jarak := float(k["jarak"])
			if jarak >= panjang - 0.5 and (k["lanjut"] as Dictionary).is_empty() == false:
				var l: Dictionary = k["lanjut"]
				var celah := b.distance_to(l["a"])
				if celah > 0.6:
					# Jembatani celah antar ruas dengan ruas lurus sementara, lalu lanjut ke ruas tujuan.
					tetapkan_segmen(k, b, l["a"], celah, float(l["lebar"]), 0.0)
					k["lanjut"] = l
				else:
					tetapkan_segmen(k, l["a"], l["b"], float(l["panjang"]), float(l["lebar"]), maxf(0.0, jarak - panjang))
				a = k["a"]
				b = k["b"]
				panjang = float(k["panjang"])
				u = a.direction_to(b)
				jarak = float(k["jarak"])
			elif (k["lanjut"] as Dictionary).is_empty() and jarak >= panjang - maxf(lat, 1.0) - 0.05:
				# Ujung buntu: di luar pandangan cukup ditarik, di dalam pandangan putar balik.
				if (b as Vector3).distance_squared_to(fokus) > 85.0 * 85.0:
					k["aktif"] = false
					node.visible = false
					continue
				var d := maxf(lat, 1.0)
				k["uturn"] = 0.0
				k["u_arah"] = u
				k["u_r"] = d
				k["u_pusat"] = a + u * (panjang - d)
				continue
			var kanan := Vector3(-u.z, 0.0, u.x)
			var halangan := cek_halangan_depan(k, a + u * jarak - kanan * lat, u, daftar_kendarai, idx)
			var target_laju := 0.0 if halangan else float(k["laju_target"])
			laju = move_toward(laju, target_laju, (8.5 if halangan else 3.2) * dt)
			k["mengerem"] = halangan and laju < float(k["laju_target"]) * 0.85
			jarak += laju * dt
			k["jarak"] = jarak
			pos = a + u * minf(jarak, panjang) - kanan * lat
		k["laju"] = laju
		# Offset lajur ikut berputar di tikungan; batasi langkah agar mobil menikung, bukan melompat.
		pos = (k["pos"] as Vector3).move_toward(pos, (laju + 4.0) * dt)
		var mat_rem := k["mat_rem"] as StandardMaterial3D
		if mat_rem != null:
			mat_rem.emission_energy_multiplier = 3.2 if bool(k["mengerem"]) else 0.9
		k["pos"] = pos
		k["yaw"] = lerp_angle(float(k["yaw"]), atan2(u.x, u.z), minf(dt * 6.5, 1.0))

		node.visible = true
		node.global_position = pos
		node.rotation = Vector3(0.0, float(k["yaw"]), 0.0)
		if cek_tabrak_osm(k, node, u, laju, daftar_kendarai):
			continue
		var putar_roda := laju * dt / float(k["radius_roda"])
		for r: Node3D in k["roda"]:
			r.rotate_x(putar_roda)

		var d2 := pos.distance_squared_to(fokus)
		if d2 < mesin_terbaik_d2:
			mesin_terbaik_d2 = d2
			mesin_terbaik = {"aktif": true, "pos": pos + Vector3.UP * 0.65, "laju": laju, "motor": bool(k["motor"])}

	info_mesin_cache = mesin_terbaik

# Pasang kendaraan pada ruas a -> b pada jarak `jarak`, lalu cari ruas lanjutannya (kosong = jalan buntu).
func tetapkan_segmen(k: Dictionary, a: Vector3, b: Vector3, panjang: float, lebar: float, jarak: float) -> void:
	k["a"] = a
	k["b"] = b
	k["panjang"] = panjang
	k["lebar"] = lebar
	k["jarak"] = jarak
	k["uturn"] = -1.0
	k["lanjut"] = cari_lanjutan(a, b)

# Ruas yang menyambung di ujung b dengan belokan paling lurus; {} bila tidak ada.
func cari_lanjutan(a: Vector3, b: Vector3) -> Dictionary:
	var arah_lalu := a.direction_to(b)
	var terbaik := {}
	var skor_terbaik := -INF
	for seg in seg_kendaraan:
		for balik in [false, true]:
			var s_a: Vector3 = seg["b"] if balik else seg["a"]
			var s_b: Vector3 = seg["a"] if balik else seg["b"]
			var d_sambung := b.distance_to(s_a)
			if d_sambung > 6.5:
				continue
			if s_a.distance_to(a) < 0.5 and s_b.distance_to(b) < 0.5:
				continue  # ruas yang sama
			if s_b.distance_to(a) < 0.5 and s_a.distance_to(b) < 0.5:
				continue  # ruas yang sama, arah balik (putar balik ditangani terpisah)
			var dot := arah_lalu.dot(s_a.direction_to(s_b))
			if dot < -0.25:
				continue
			var skor := dot * 10.0 - d_sambung
			if skor > skor_terbaik:
				skor_terbaik = skor
				terbaik = {"a": s_a, "b": s_b, "panjang": float(seg["panjang"]), "lebar": float(seg["lebar"])}
	return terbaik

# Kendaraan baru muncul di luar pandangan (dan di luar frustum kamera bila dekat); isi awal boleh di mana saja.
# Kendaraan baru muncul di luar pandangan (dan di luar frustum kamera bila dekat); isi awal boleh di mana saja.
func tempatkan_kendaraan(idx: int, fokus: Vector3, cam: Camera3D) -> bool:
	if seg_kendaraan.is_empty():
		return false
	var k := kendaraan_osm[idx]
	var awal := not bool(k.get("pernah", false))
	var jarak_min := 18.0 if awal else 42.0
	var jarak_maks := 95.0
	var kandidat: Array[int] = []
	for s_idx in seg_kendaraan.size():
		var seg := seg_kendaraan[s_idx]
		if float(seg["panjang"]) < 14.0 or float(seg["lebar"]) < 6.0:
			continue
		var d := ((seg["mid"] as Vector3) - fokus).length()
		if d >= jarak_min - 20.0 and d <= jarak_maks + 25.0:
			kandidat.append(s_idx)
	if kandidat.is_empty():
		return false
	var mulai := (idx * 11 + floori(jam * 0.5)) % kandidat.size()
	for n in mini(kandidat.size(), 12):
		var sid := kandidat[(mulai + n) % kandidat.size()]
		var seg := seg_kendaraan[sid]
		var balik := (idx + n + floori(jam)) % 2 == 1
		var a: Vector3 = seg["b"] if balik else seg["a"]
		var b: Vector3 = seg["a"] if balik else seg["b"]
		var u := a.direction_to(b)
		var panjang := float(seg["panjang"])
		var lat := float(seg["lebar"]) * 0.24
		var kanan := Vector3(-u.z, 0.0, u.x)
		for langkah in 6:
			var t := 0.08 + 0.84 * float((langkah + idx) % 6) / 5.0
			var jarak := panjang * t
			var pos := a + u * jarak - kanan * lat
			var d := pos.distance_to(fokus)
			if d < jarak_min or d > jarak_maks:
				continue
			if not awal and cam != null and d < 80.0 and cam.is_position_in_frustum(pos + Vector3.UP):
				continue
			pulihkan_visual(k)
			k["aktif"] = true
			k["pernah"] = true
			k["lat"] = lat
			tetapkan_segmen(k, a, b, panjang, float(seg["lebar"]), jarak)
			k["laju"] = float(k["laju_target"]) * 0.6
			k["pos"] = pos
			k["yaw"] = atan2(u.x, u.z)
			return true
	return false

func cek_halangan_depan(k: Dictionary, pos: Vector3, u: Vector3, daftar_kendarai: Array, idx_sendiri: int) -> bool:
	var panjang_stop := float(k["setengah_panjang"]) + 7.2
	var batas_samping := float(k["setengah_lebar"]) + 1.35
	if is_instance_valid(kurir) and not bool(kurir.get("sedang_mengemudi")):
		var d := kurir.global_position - pos
		var depan := d.x * u.x + d.z * u.z
		var samping := absf(d.x * (-u.z) + d.z * u.x)
		if depan > 0.0 and depan < panjang_stop and samping < batas_samping:
			return true
	for v_item in daftar_kendarai:
		var v := v_item as Node3D
		if v == null:
			continue
		var d := v.global_position - pos
		var depan := d.x * u.x + d.z * u.z
		var samping := absf(d.x * (-u.z) + d.z * u.x)
		if depan > 0.0 and depan < panjang_stop + 1.5 and samping < batas_samping + 0.5:
			return true
	for j in kendaraan_osm.size():
		if j == idx_sendiri or not bool(kendaraan_osm[j]["aktif"]):
			continue
		var d := (kendaraan_osm[j]["pos"] as Vector3) - pos
		var depan := d.x * u.x + d.z * u.z
		var samping := absf(d.x * (-u.z) + d.z * u.x)
		if depan > 0.0 and depan < panjang_stop + 1.2 and samping < batas_samping:
			return true
	return false

# ---------- Tabrakan dan pembajakan kendaraan lalu lintas OSM ----------

func setengah_kendaraan_pemain(veh: RigidBody3D) -> Vector2:
	match int(veh.get("jenis")):
		0:
			return Vector2(0.80, 1.64)
		2:
			return Vector2(0.86, 1.75)
	return Vector2(0.34, 0.88)

# Tumpang tindih kotak berorientasi (lebar, panjang) di bidang datar; Vector2(penetrasi, x lokal lawan di bingkai a).
func obb_datar(tf_a: Transform3D, ha: Vector2, tf_b: Transform3D, hb: Vector2) -> Vector2:
	var loc := tf_a.affine_inverse() * tf_b.origin
	if absf(loc.y) > 1.8:
		return Vector2.ZERO
	var rel := tf_a.basis.inverse() * tf_b.basis
	var ox := ha.x + absf(rel.x.x) * hb.x + absf(rel.z.x) * hb.y - absf(loc.x)
	var oz := ha.y + absf(rel.x.z) * hb.x + absf(rel.z.z) * hb.y - absf(loc.z)
	if ox <= 0.0 or oz <= 0.0:
		return Vector2.ZERO
	var loc_b := tf_b.affine_inverse() * tf_a.origin
	var inv := rel.inverse()
	var ovx := hb.x + absf(inv.x.x) * ha.x + absf(inv.z.x) * ha.y - absf(loc_b.x)
	var ovz := hb.y + absf(inv.x.z) * ha.x + absf(inv.z.z) * ha.y - absf(loc_b.z)
	if ovx <= 0.0 or ovz <= 0.0:
		return Vector2.ZERO
	return Vector2(minf(minf(ox, oz), minf(ovx, ovz)), loc.x)

func cek_tabrak_osm(k: Dictionary, node: Node3D, u: Vector3, laju: float, daftar_kendarai: Array) -> bool:
	var ha := Vector2(float(k["setengah_lebar"]), float(k["setengah_panjang"]))
	for v_item in daftar_kendarai:
		var veh := v_item as RigidBody3D
		if veh == null or not is_instance_valid(veh):
			continue
		var v_k := u * laju
		var v_rel := veh.linear_velocity - v_k
		if v_rel.length() <= 1.35 and veh.linear_velocity.length() <= 1.4:
			continue
		var info := obb_datar(node.global_transform, ha, veh.global_transform, setengah_kendaraan_pemain(veh))
		if info.x <= 0.0:
			continue
		tabrak_osm(k, node, veh, v_k, v_rel.length(), info.y)
		return true
	return false

func tabrak_osm(k: Dictionary, node: Node3D, veh: RigidBody3D, v_k: Vector3, laju_rel: float, loc_x: float) -> void:
	var motor := bool(k["motor"])
	var tf := node.global_transform
	tf.origin.y = maxf(tf.origin.y, 0.02)
	var ukuran := Vector3(float(k["setengah_lebar"]) * 2.0, 1.1 if motor else 1.9, float(k["setengah_panjang"]) * 2.0)
	var rb := BANGKAI.buat(self, tf, ukuran, 210.0 if motor else 920.0, v_k)
	var titik := (veh.global_position + node.global_position) * 0.5 + Vector3.UP * 0.45
	rb.add_collision_exception_with(veh)
	var lepas := func() -> void:
		if is_instance_valid(rb) and is_instance_valid(veh):
			rb.remove_collision_exception_with(veh)
	get_tree().create_timer(0.3).timeout.connect(lepas)
	BANGKAI.tumbukan(rb, veh, titik)
	if motor:
		rb.apply_torque_impulse(Vector3(0.0, 0.0, (1.0 if loc_x >= 0.0 else -1.0) * rb.mass * clampf(laju_rel * 0.12, 0.6, 1.6)))
	k["tertabrak"] = true
	k["bangkai"] = rb
	k["umur_tabrak"] = 0.0
	k["laju"] = 0.0
	if veh.has_method("picu_tabrakan"):
		veh.picu_tabrakan(maxf(laju_rel, 3.6), rb.mass, titik)
	var peng: Node3D = k.get("peng")
	if peng != null and (motor or laju_rel > 4.0):
		var berdarah := laju_rel > 5.5
		var parah := laju_rel > 9.5
		var arah_samping := Vector3(-v_k.z, 0.0, v_k.x).normalized() * (1.0 if loc_x < 0.0 else -1.0)
		var vel := veh.linear_velocity * (1.12 if berdarah else 0.9) + arah_samping * randf_range(1.0, 2.6) + Vector3.UP * clampf(1.2 + laju_rel * 0.2, 1.4, 4.6)
		lepaskan_pengendara(k, vel, Vector3(randf_range(3.0, 8.0), randf_range(-4.0, 4.0), randf_range(-5.0, 5.0)), parah, berdarah, 10.5 if parah else (3.8 if berdarah else 2.4))
		var gore := EFEK_GORE.dapatkan(self)
		if gore != null:
			gore.picu_tabrak_npc(peng.global_position, veh.linear_velocity, clampf((laju_rel - 4.5) / 8.0, 0.25, 0.95), berdarah)

func lepaskan_pengendara(k: Dictionary, vel: Vector3, vrot: Vector3, parah: bool, berdarah: bool, durasi: float) -> void:
	var peng: Node3D = k.get("peng")
	if peng == null or bool(k.get("peng_lepas", false)):
		return
	var tf := peng.global_transform
	peng.reparent(wadah_lalu, true)
	peng.global_transform = tf
	var st := slot_warga[0].duplicate()
	st["tertabrak"] = true
	st["parah"] = parah
	st["luka"] = berdarah
	st["bangkit"] = 0.0
	st["durasi_jatuh"] = durasi
	st["waktu"] = 0.0
	st["darah_jatuh"] = false
	st["pos"] = tf.origin
	st["y0"] = maxf(0.0, tf.origin.y - 0.95)
	st["vel"] = vel
	st["rot"] = tf.basis.get_euler()
	st["vrot"] = vrot
	st["vel"] = vel
	k["peng_lepas"] = true
	k["peng_st"] = st
	k["peng_selesai"] = 0.0

func proses_pengendara_jatuh(k: Dictionary, dt: float) -> void:
	if not bool(k.get("peng_lepas", false)):
		return
	var st: Dictionary = k["peng_st"]
	var peng: Node3D = k["peng"]
	if peng == null or not is_instance_valid(peng):
		return
	if bool(st["tertabrak"]):
		proses_jatuh(st, dt, 1.0)
		if bool(st["tertabrak"]):
			peng.global_position = st["pos"]
			peng.global_rotation = st["rot"]
		return
	k["peng_selesai"] = float(k["peng_selesai"]) + dt
	if float(k["peng_selesai"]) > 5.0:
		peng.visible = false  # sudah berlalu dari pandangan

func proses_tertabrak_osm(k: Dictionary, node: Node3D, dt: float, fokus: Vector3) -> void:
	k["umur_tabrak"] = float(k["umur_tabrak"]) + dt
	var rb := k.get("bangkai") as RigidBody3D
	if rb != null and is_instance_valid(rb):
		node.global_transform = rb.global_transform
		k["pos"] = node.global_position
	proses_pengendara_jatuh(k, dt)
	var jauh := node.global_position.distance_to(fokus) > 16.0
	var umur := float(k["umur_tabrak"])
	# Proksi yang jatuh di tepi area termuat (chunk tetangga belum punya lantai) langsung dipulihkan.
	var jatuh := node.global_position.y < -3.0
	if (umur > 8.0 and jauh) or umur > 13.0 or jatuh or rb == null or not is_instance_valid(rb):
		k["tertabrak"] = false
		k["aktif"] = false
		k["jeda_respawn"] = 1.0
		node.visible = false
		pulihkan_visual(k)

# Kembalikan kendaraan ke keadaan utuh untuk dipakai ulang (proksi dibuang, pengendara kembali di jok).
func pulihkan_visual(k: Dictionary) -> void:
	var rb := k.get("bangkai") as RigidBody3D
	if rb != null and is_instance_valid(rb):
		rb.queue_free()
	k["bangkai"] = null
	k["tertabrak"] = false
	var node: Node3D = k["node"]
	var peng: Node3D = k.get("peng")
	if peng != null and is_instance_valid(peng):
		if bool(k.get("peng_lepas", false)):
			peng.reparent(node, false)
		peng.position = Vector3(0.0, 0.90, -0.15) if bool(k["motor"]) else Vector3(-0.42, 0.95, 0.62)
		peng.rotation = Vector3.ZERO
		peng.visible = true
	k["peng_lepas"] = false

# Bajak: kurir berjalan kaki dekat kendaraan lalu lintas, tekan E; pengendara terlempar, kendaraan jadi milik pemain.
func perbarui_bajak_osm(dt: float) -> void:
	jeda_bajak = maxf(0.0, jeda_bajak - dt)
	if not is_instance_valid(kurir) or bool(kurir.get("sedang_mengemudi")) or KENDARAAN_SCRIPT.interaksi_misi_aktif(kurir):
		KENDARAAN_SCRIPT.atur_prompt(self, "", false)
		return
	var terdekat := -1
	var jarak_min := 3.6
	for idx in kendaraan_osm.size():
		var k := kendaraan_osm[idx]
		if not bool(k["aktif"]) or bool(k.get("tertabrak", false)) or not (k["node"] as Node3D).visible:
			continue
		var d := (k["pos"] as Vector3).distance_to(kurir.global_position)
		if d < jarak_min and KENDARAAN_SCRIPT.bisa_dijangkau(kurir, k["node"]):
			jarak_min = d
			terdekat = idx
	for v_item in get_tree().get_nodes_in_group("kendaraan_kendarai"):
		var veh := v_item as Node3D
		if veh != null and is_instance_valid(veh) and veh.global_position.distance_to(kurir.global_position) < minf(3.4, jarak_min):
			KENDARAAN_SCRIPT.atur_prompt(self, "", false)
			return
	if terdekat < 0:
		KENDARAAN_SCRIPT.atur_prompt(self, "", false)
		return
	var k := kendaraan_osm[terdekat]
	var pakai_gp := bool(kurir.get("pakai_gamepad"))
	KENDARAAN_SCRIPT.atur_prompt(self, ("Tekan Y/△ untuk bajak " if pakai_gp else "Tekan E untuk bajak ") + ("Motor Listrik" if bool(k["motor"]) else "Angkot Listrik"), true)
	if jeda_bajak <= 0.0 and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var tekan := Input.is_physical_key_pressed(KEY_E)
		var joy_id: int = int(kurir.get("joy_id"))
		if joy_id >= 0 and Input.is_joy_button_pressed(joy_id, JOY_BUTTON_Y):
			tekan = true
		if tekan:
			bajak_osm(terdekat)

func bajak_osm(idx: int) -> Node:
	jeda_bajak = 0.7
	KENDARAAN_SCRIPT.atur_prompt(self, "", false)
	var k := kendaraan_osm[idx]
	var node: Node3D = k["node"]
	var tf := node.global_transform
	tf.origin.y = maxf(tf.origin.y, 0.08)
	var samping := tf.basis.x
	lepaskan_pengendara(k, -samping * 2.8 + Vector3.UP * 1.5, Vector3(3.2, 2.5, 3.0), false, false, 2.0)
	var gore := EFEK_GORE.dapatkan(self)
	var peng: Node3D = k.get("peng")
	if gore != null and peng != null:
		gore.picu_tabrak_npc(peng.global_position, -samping * 2.8, 0.25, false)
	var motor := bool(k["motor"])
	var baru := KENDARAAN_SCENE.instantiate() as RigidBody3D
	baru.name = (node.name as String) + "_Bajak"
	baru.set("jenis", 1 if motor else 2)
	var warna: String = WARNA_MOTOR[idx % WARNA_MOTOR.size()] if motor else TRAYEK_ANGKOT[idx % TRAYEK_ANGKOT.size()][1]
	baru.set("warna_bodi", warna)
	baru.set("warna_aksen", "ff9636" if motor else "42fff0")
	if not motor:
		baru.set("label_trayek", TRAYEK_ANGKOT[idx % TRAYEK_ANGKOT.size()][0])
	baru.set("adalah_bajak", true)
	peta_osm.get_parent().add_child(baru)
	baru.global_transform = tf
	KENDARAAN_SCRIPT.daftarkan_bajak(baru)
	baru.naik()
	# Kendaraan lalu lintas ditarik dari jalan sampai sepi; pengendara yang jatuh tetap terlihat sebentar.
	k["aktif"] = false
	k["laju"] = 0.0
	k["jeda_respawn"] = 8.0
	node.visible = false
	return baru

func posisi_obrolan_terdekat(posisi: Vector3) -> Vector3:
	if not wadah_warga.visible:
		return Vector3.ZERO
	var terbaik := Vector3.ZERO
	var d2_terbaik := 100.0
	for st in slot_warga:
		if not bool(st["aktif"]):
			continue
		var p: Vector3 = st["pos"]
		var d2 := p.distance_squared_to(posisi)
		if d2 < d2_terbaik:
			d2_terbaik = d2
			terbaik = p + Vector3.UP * 1.5
	return terbaik

func info_mesin_terdekat(_posisi: Vector3) -> Dictionary:
	return info_mesin_cache

func jumlah_warga_aktif() -> int:
	var n := 0
	for st in slot_warga:
		if bool(st["aktif"]):
			n += 1
	return n

func jumlah_kendaraan_aktif() -> int:
	var n := 0
	for k in kendaraan_osm:
		if bool(k["aktif"]):
			n += 1
	return n
