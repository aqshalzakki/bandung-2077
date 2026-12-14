extends Node3D
## Warga organik (mesh Blender 5.3 npc_warga.glb) di Jalan Braga (10 warga)
## dan Gang Pertama (7 warga: pedagang batagor, pelanggan, warga mengobrol,
## serta pejalan kaki gang). Semua dirender lewat MultiMesh tanpa bayangan.

const MODEL_NPC := preload("res://assets/characters/npc_warga.glb")
const TROTOAR_Y := 0.08
const JARAK_OBROL := 0.56
const WARNA_JAKET := ["a85258", "417e91", "c58a49", "516660", "687db6",
	"9b5566", "648e66", "a68e72", "745f91", "8f5540"]
const WARNA_GANG := ["b64a3e", "3e7d8a", "c99342", "596f8f", "7c537e", "487d5a", "a6674a"]
const WARNA_KULIT := ["d6a98b", "b6866a", "e0b89c", "c6967a", "a8795f"]
const WARNA_PAYUNG := ["d7924c", "953d5a", "407e82", "65518a", "547ea1"]
const TINGGI := [1.69, 1.82, 1.56, 1.75, 1.63, 1.79, 1.68, 1.53, 1.77, 1.61]
const TINGGI_GANG := [1.60, 1.74, 1.66, 1.72, 1.63, 1.76, 1.68]
const PEMBAWA_PAYUNG := [0, 3, 4, 7, 8]
const PAYUNG_GANG := [5, 6]

# x trotoar, z awal, z akhir, fase awal. Ruas barat kedua mengitari bangku z=5.
const RUAS: Array[Vector4] = [
	Vector4(13.04, -14.0, -6.6, 0.7),
	Vector4(13.04, -3.6, 13.7, 8.2),
	Vector4(13.04, 21.0, 29.0, 4.1),
	Vector4(22.94, -13.8, 6.5, 16.4),
	Vector4(22.94, 11.2, 28.8, 5.7),
]

## Posisi berurutan, dua pejalan per ruas di Jalan Braga.
var posisi_pejalan := PackedVector3Array()
var obrolan := PackedVector3Array()
var jam := 0.0
var sudut_hadap := PackedFloat32Array()
var sudut_gang := PackedFloat32Array()
var visual: Node3D
var visual_gang: Node3D
var jaket: MultiMesh
var kepala: MultiMesh
var lengan: MultiMesh
var kaki: MultiMesh
var payung: MultiMesh
var g_jaket: MultiMesh
var g_kepala: MultiMesh
var g_lengan: MultiMesh
var g_kaki: MultiMesh
var g_payung: MultiMesh

func _ready() -> void:
	add_to_group("pejalan_braga")
	var jumlah := RUAS.size() * 2
	posisi_pejalan.resize(jumlah)
	sudut_hadap.resize(jumlah)
	sudut_gang.resize(TINGGI_GANG.size())

	visual = Node3D.new()
	visual.name = "Warga"
	add_child(visual)
	visual_gang = Node3D.new()
	visual_gang.name = "WargaGang"
	add_child(visual_gang)

	var cat := StandardMaterial3D.new()
	cat.vertex_color_use_as_albedo = true
	cat.vertex_color_is_srgb = true
	cat.roughness = 0.78

	var bagian := ekstrak_mesh()
	jaket = batch(visual, "Jaket", bagian["Badan"], cat, jumlah)
	kepala = batch(visual, "Kepala", bagian["Kepala"], cat, jumlah)
	lengan = batch(visual, "Lengan", bagian["Lengan"], cat, jumlah * 2)
	kaki = batch(visual, "Kaki", bagian["Kaki"], cat, jumlah * 2)
	payung = batch(visual, "Payung", bagian["Payung"], cat, PEMBAWA_PAYUNG.size())

	for i in jumlah:
		var warna := Color(WARNA_JAKET[i])
		jaket.set_instance_color(i, warna)
		kepala.set_instance_color(i, Color(WARNA_KULIT[i % WARNA_KULIT.size()]))
		for sisi in 2:
			lengan.set_instance_color(i * 2 + sisi, warna.darkened(0.08))
			kaki.set_instance_color(i * 2 + sisi, Color("313b47").lerp(warna, 0.18))
	for i in PEMBAWA_PAYUNG.size():
		payung.set_instance_color(i, Color(WARNA_PAYUNG[i]))

	var jg := TINGGI_GANG.size()
	g_jaket = batch(visual_gang, "Jaket", bagian["Badan"], cat, jg)
	g_kepala = batch(visual_gang, "Kepala", bagian["Kepala"], cat, jg)
	g_lengan = batch(visual_gang, "Lengan", bagian["Lengan"], cat, jg * 2)
	g_kaki = batch(visual_gang, "Kaki", bagian["Kaki"], cat, jg * 2)
	g_payung = batch(visual_gang, "Payung", bagian["Payung"], cat, PAYUNG_GANG.size())
	for i in jg:
		var warna := Color(WARNA_GANG[i])
		g_jaket.set_instance_color(i, warna)
		g_kepala.set_instance_color(i, Color(WARNA_KULIT[(i + 2) % WARNA_KULIT.size()]))
		for sisi in 2:
			g_lengan.set_instance_color(i * 2 + sisi, warna.darkened(0.08))
			g_kaki.set_instance_color(i * 2 + sisi, Color("2c3440").lerp(warna, 0.18))
	for i in PAYUNG_GANG.size():
		g_payung.set_instance_color(i, Color(WARNA_PAYUNG[(i + 2) % WARNA_PAYUNG.size()]))

	_process(1.0)

func ekstrak_mesh() -> Dictionary:
	var sumber := MODEL_NPC.instantiate()
	var hasil := {}
	for nama in ["Badan", "Kepala", "Lengan", "Kaki", "Payung"]:
		var node := sumber.find_child(nama, true, false) as MeshInstance3D
		if node != null and node.mesh != null:
			hasil[nama] = node.mesh
	sumber.free()
	return hasil

func posisi_obrolan() -> PackedVector3Array:
	return obrolan

func _process(dt: float) -> void:
	jam += dt
	var kamera := get_viewport().get_camera_3d()
	var gambar_braga := true
	var gambar_gang := true
	if kamera != null:
		var p := kamera.global_position
		gambar_braga = p.x >= 8.5 or p.z <= -13.0 or p.z >= 14.0
		gambar_gang = p.x <= 6.5 and p.z >= -21.0 and p.z <= 21.0
	visual.visible = gambar_braga
	visual_gang.visible = gambar_gang
	obrolan.clear()

	for indeks in RUAS.size():
		var ruas := RUAS[indeks]
		var tengah := (ruas.y + ruas.z) * 0.5
		var waktu_jalan := (ruas.z - ruas.y) * 0.5 / (1.0 + 0.06 * indeks)
		var waktu_obrol := 5.9 + 0.4 * (indeks % 3)
		var waktu := fposmod(jam + ruas.w, 2.0 * waktu_jalan + waktu_obrol + 2.2)
		var bicara := waktu >= waktu_jalan and waktu < waktu_jalan + waktu_obrol
		if bicara:
			obrolan.append(to_global(Vector3(x_lintasan(indeks, tengah), 1.6, tengah)))

		for sisi in 2:
			var i := indeks * 2 + sisi
			var orientasi := -1.0 if sisi == 0 else 1.0
			var ujung := ruas.y if sisi == 0 else ruas.z
			var dekat := tengah + orientasi * JARAK_OBROL
			var maju := waktu < waktu_jalan
			var lerp_z := clampf(waktu / waktu_jalan, 0.0, 1.0) if maju else \
				1.0 - clampf((waktu - waktu_jalan - waktu_obrol) / waktu_jalan, 0.0, 1.0)
			var z := lerpf(ujung, dekat, lerp_z)
			var p := Vector3(x_lintasan(indeks, z), TROTOAR_Y, z)
			var lama_jalan := waktu if maju else waktu - waktu_jalan - waktu_obrol
			var berjalan := lama_jalan > 0.0 and lama_jalan < waktu_jalan
			var arah := -orientasi if maju or bicara else orientasi
			var z_hadap := z + arah * 0.22
			var target_yaw := atan2(x_lintasan(indeks, z_hadap) - p.x, arah * 0.22)
			if lerp_z <= 0.0:
				target_yaw = PI * 0.5 if ruas.x < 18 else -PI * 0.5

			posisi_pejalan[i] = p
			sudut_hadap[i] = lerp_angle(sudut_hadap[i], target_yaw, minf(dt * 8.0, 1.0))
			if gambar_braga:
				var ayun := sin(lama_jalan * TAU * (1.8 + indeks * 0.07)) if berjalan else 0.0
				pose_warga(jaket, kepala, lengan, kaki, payung, PEMBAWA_PAYUNG, TINGGI,
					i, p, sudut_hadap[i], ayun, waktu - waktu_jalan if bicara else -1.0, false)

	if gambar_gang:
		perbarui_warga_gang(dt)

func perbarui_warga_gang(dt: float) -> void:
	# 0: Pedagang Batagor (Ema) di balik gerobak, mengaduk wajan
	sudut_gang[0] = -PI * 0.5 - 0.16
	pose_warga(g_jaket, g_kepala, g_lengan, g_kaki, g_payung, PAYUNG_GANG, TINGGI_GANG,
		0, Vector3(1.62, 0.0, 8.80), sudut_gang[0], 0.0, jam, true)
	# 1 & 2: Dua pelanggan memesan & mengobrol di depan gerobak batagor
	sudut_gang[1] = PI * 0.42
	pose_warga(g_jaket, g_kepala, g_lengan, g_kaki, g_payung, PAYUNG_GANG, TINGGI_GANG,
		1, Vector3(0.28, 0.0, 9.35), sudut_gang[1], 0.0, jam + 0.8, false)
	sudut_gang[2] = PI * 0.62
	pose_warga(g_jaket, g_kepala, g_lengan, g_kaki, g_payung, PAYUNG_GANG, TINGGI_GANG,
		2, Vector3(0.22, 0.0, 8.20), sudut_gang[2], 0.0, jam + 2.1, false)
	# 3 & 4: Pasangan warga mengobrol di tepi toko sisi barat gang
	sudut_gang[3] = PI
	pose_warga(g_jaket, g_kepala, g_lengan, g_kaki, g_payung, PAYUNG_GANG, TINGGI_GANG,
		3, Vector3(-1.36, 0.0, 3.85), sudut_gang[3], 0.0, jam + 1.3, false)
	sudut_gang[4] = 0.0
	pose_warga(g_jaket, g_kepala, g_lengan, g_kaki, g_payung, PAYUNG_GANG, TINGGI_GANG,
		4, Vector3(-1.36, 0.0, 2.82), sudut_gang[4], 0.0, jam + 2.7, false)
	# 5 & 6: Dua pejalan kaki gang berpayung menyusuri tepi kiri & kanan
	var jalur_gang: Array[Vector4] = [
		Vector4(-1.08, -11.5, 1.2, 0.0),
		Vector4(1.06, -12.0, 5.2, 6.4),
	]
	for idx in 2:
		var id := 5 + idx
		var j := jalur_gang[idx]
		var dur := (j.z - j.y) / 1.05
		var t := fposmod(jam + j.w, dur * 2.0 + 3.0)
		var maju := t < dur
		var balik := t >= dur + 1.5 and t < dur * 2.0 + 1.5
		var frac := clampf(t / dur, 0.0, 1.0) if maju else (
			1.0 - clampf((t - dur - 1.5) / dur, 0.0, 1.0) if balik else (1.0 if t < dur + 1.5 else 0.0)
		)
		var z := lerpf(j.y, j.z, frac)
		var target_yaw := 0.0 if maju else PI
		sudut_gang[id] = lerp_angle(sudut_gang[id], target_yaw, minf(dt * 7.0, 1.0))
		var ayun := sin(jam * TAU * 1.75 + idx) if (maju or balik) else 0.0
		pose_warga(g_jaket, g_kepala, g_lengan, g_kaki, g_payung, PAYUNG_GANG, TINGGI_GANG,
			id, Vector3(j.x, 0.0, z), sudut_gang[id], ayun, -1.0, false)

func x_lintasan(indeks: int, z: float) -> float:
	var x := RUAS[indeks].x
	if indeks == 1:
		var tikung := smoothstep(3.4, 3.9, z) * (1.0 - smoothstep(6.1, 6.6, z))
		x -= 0.18 * tikung
	return x

func pose_warga(
	m_jaket: MultiMesh, m_kepala: MultiMesh, m_lengan: MultiMesh, m_kaki: MultiMesh,
	m_payung: MultiMesh, daftar_payung: Array, daftar_tinggi: Array,
	i: int, p: Vector3, yaw: float, ayun: float, durasi_obrol: float, memasak: bool
) -> void:
	var basis := Basis(Vector3.UP, yaw)
	var skala: float = daftar_tinggi[i] / 1.69
	var lebar := 0.94 + 0.04 * (i % 4)
	var f := Transform3D(basis.scaled_local(Vector3(lebar, skala, lebar)), p)
	var bob := absf(ayun) * 0.032
	m_jaket.set_instance_transform(i, f.translated_local(Vector3(0, bob, 0)))
	var angguk := 0.010 * sin(jam * 2.2 + i)
	m_kepala.set_instance_transform(i, f.translated_local(Vector3(0, bob + angguk, 0)))
	var u := daftar_payung.find(i)
	var ke_dalam := -1.0 if p.x < 18.0 else 1.0
	var sisi_payung := 1.0 if basis.x.x * ke_dalam >= 0.0 else -1.0
	for j in 2:
		var sisi := -1.0 if j == 0 else 1.0
		var langkah := ayun * sisi
		var bahu := Vector3(sisi * 0.215, 1.36 + bob, 0)
		var gestur := langkah * -0.40
		if memasak:
			gestur = -0.65 - 0.18 * sin(jam * 4.8 + j * 1.4)
		elif durasi_obrol >= 0.0 and j == 1 and int(durasi_obrol / 1.55) % 2 == i % 2:
			gestur = -0.50 - 0.22 * sin(durasi_obrol * 5.6 + i)
		if u >= 0 and sisi == sisi_payung:
			gestur = -0.78
			var tangan := f * (bahu + Basis(Vector3.RIGHT, gestur) * Vector3(0, -0.39, 0))
			m_payung.set_instance_transform(u, Transform3D(basis.scaled_local(Vector3(1.0, skala, 1.0)), tangan))
		m_lengan.set_instance_transform(i * 2 + j, f * Transform3D(Basis(Vector3.RIGHT, gestur), bahu))
		var pinggul := Vector3(sisi * 0.095, 0.86 + bob, 0)
		m_kaki.set_instance_transform(i * 2 + j, f * Transform3D(Basis(Vector3.RIGHT, langkah * 0.35), pinggul))

func batch(induk: Node3D, label: String, mesh: Mesh, cat: Material, jumlah: int) -> MultiMesh:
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
	node.visibility_range_end = 40.0
	node.visibility_range_end_margin = 4.0
	induk.add_child(node)
	return m
