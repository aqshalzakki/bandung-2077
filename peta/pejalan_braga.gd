extends Node3D
## Lima pasang warga memakai trotoar yang sudah ada. Tiap pasang berjalan
## dari dua ujung ruas, berhenti mengobrol, lalu kembali ke ujung masing-masing.

const TROTOAR_Y := 0.08
const JARAK_OBROL := 0.56
const WARNA_JAKET := ["a85258", "417e91", "c58a49", "516660", "687db6",
	"9b5566", "648e66", "a68e72", "745f91", "8f5540"]
const WARNA_KULIT := ["b98b71", "8b644f", "c69d82", "a5785e", "956951"]
const WARNA_PAYUNG := ["d7924c", "953d5a", "407e82", "65518a", "547ea1"]
const TINGGI := [1.69, 1.82, 1.56, 1.75, 1.63, 1.79, 1.68, 1.53, 1.77, 1.61]
const PEMBAWA_PAYUNG := [0, 3, 4, 7, 8]
# x trotoar, z awal, z akhir, fase awal. Ruas barat kedua mengitari bangku z=5.
const RUAS: Array[Vector4] = [
	Vector4(13.04, -14.0, -6.6, 0.7),
	Vector4(13.04, -3.6, 13.7, 8.2),
	Vector4(13.04, 21.0, 29.0, 4.1),
	Vector4(22.94, -13.8, 6.5, 16.4),
	Vector4(22.94, 11.2, 28.8, 5.7),
]

## Posisi berurutan, dua pejalan per ruas. Pusat obrolan aktif tersedia
## lewat posisi_obrolan() untuk sumber audio 3D.
var posisi_pejalan := PackedVector3Array()
var obrolan := PackedVector3Array()
var jam := 0.0
var sudut_hadap := PackedFloat32Array()
var visual: Node3D
var jaket: MultiMesh
var kepala: MultiMesh
var lengan: MultiMesh
var kaki: MultiMesh
var payung: MultiMesh

func _ready() -> void:
	add_to_group("pejalan_braga")
	var jumlah := RUAS.size() * 2
	posisi_pejalan.resize(jumlah)
	sudut_hadap.resize(jumlah)
	visual = Node3D.new()
	visual.name = "Warga"
	add_child(visual)

	var cat := StandardMaterial3D.new()
	cat.vertex_color_use_as_albedo = true
	cat.vertex_color_is_srgb = true
	cat.roughness = 0.84
	var tabung := CylinderMesh.new()
	tabung.top_radius = 0.45
	tabung.bottom_radius = 0.5
	tabung.height = 1.0
	tabung.radial_segments = 8
	tabung.rings = 0
	var bola := SphereMesh.new()
	bola.radius = 0.5
	bola.height = 1.0
	bola.radial_segments = 8
	bola.rings = 4
	var kotak := BoxMesh.new()

	jaket = batch("Jaket", gabung([
		[tabung, Vector3(0, 1.17, 0), Vector3(0.42, 0.53, 0.25), Color.WHITE],
		[kotak, Vector3(0, 1.38, 0), Vector3(0.36, 0.10, 0.235), Color("dccbc0")],
		[kotak, Vector3(0, 1.14, 0.118), Vector3(0.026, 0.45, 0.025), Color("866c69")],
		[kotak, Vector3(-0.081, 1.24, 0.115), Vector3(0.075, 0.039, 0.027), Color("ebdac3")],
		[tabung, Vector3(0, 1.45, 0), Vector3(0.18, 0.087, 0.16), Color("a69388")],
	]), cat, jumlah)
	kepala = batch("Kepala", gabung([
		[bola, Vector3(0, 1.572, 0.015), Vector3(0.178, 0.221, 0.175), Color.WHITE],
		[bola, Vector3(0, 1.636, -0.021), Vector3(0.199, 0.139, 0.177), Color("4f4540")],
		[bola, Vector3(0, 1.569, 0.100), Vector3(0.039, 0.045, 0.044), Color("e8beae")],
		[kotak, Vector3(-0.036, 1.591, 0.094), Vector3(0.022, 0.014, 0.012), Color("493935")],
		[kotak, Vector3(0.036, 1.591, 0.094), Vector3(0.022, 0.014, 0.012), Color("493935")],
	]), cat, jumlah)
	lengan = batch("Lengan", gabung([
		[tabung, Vector3(0, -0.171, 0.008), Vector3(0.108, 0.362, 0.104), Color.WHITE],
		[tabung, Vector3(0, -0.323, 0.008), Vector3(0.104, 0.048, 0.10), Color("b19994")],
		[bola, Vector3(0, -0.382, 0.020), Vector3(0.079, 0.122, 0.086), Color("e7cbb7")],
	]), cat, jumlah * 2)
	kaki = batch("Kaki", gabung([
		[tabung, Vector3(0, -0.25, 0), Vector3(0.152, 0.54, 0.165), Color.WHITE],
		[tabung, Vector3(0, -0.60, 0.018), Vector3(0.122, 0.34, 0.121), Color("bbb9bb")],
		[kotak, Vector3(0, -0.806, 0.050), Vector3(0.133, 0.088, 0.236), Color("756a66")],
		[kotak, Vector3(0, -0.849, 0.052), Vector3(0.140, 0.027, 0.24), Color("9e9284")],
	]), cat, jumlah * 2)

	var atap := CylinderMesh.new()
	atap.top_radius = 0.105
	atap.bottom_radius = 0.52
	atap.height = 1.0
	atap.radial_segments = 10
	atap.rings = 0
	payung = batch("Payung", gabung([
		[atap, Vector3(0, 0.071, 0), Vector3(1.0, 0.155, 1.0), Color.WHITE],
		[tabung, Vector3(0, -0.35, 0), Vector3(0.019, 0.73, 0.019), Color("796a62")],
		[tabung, Vector3(0, 0.18, 0), Vector3(0.028, 0.1, 0.028), Color("c3b9ae")],
		[kotak, Vector3(0, -0.717, 0.026), Vector3(0.034, 0.040, 0.082), Color("4c3b37")],
	]), cat, PEMBAWA_PAYUNG.size())

	for i in jumlah:
		var warna := Color(WARNA_JAKET[i])
		jaket.set_instance_color(i, warna)
		kepala.set_instance_color(i, Color(WARNA_KULIT[i % WARNA_KULIT.size()]))
		for sisi in 2:
			lengan.set_instance_color(i * 2 + sisi, warna.darkened(0.10))
			kaki.set_instance_color(i * 2 + sisi, Color("394551").lerp(warna, 0.21))
	for i in PEMBAWA_PAYUNG.size():
		payung.set_instance_color(i, Color(WARNA_PAYUNG[i]))
	_process(1.0)

func posisi_obrolan() -> PackedVector3Array:
	return obrolan

func _process(dt: float) -> void:
	jam += dt
	var kamera := get_viewport().get_camera_3d()
	var gambar := true
	if kamera != null:
		var p := kamera.global_position
		# Bangunan antara gang dan Braga menutup ruas ini dari tengah gang.
		gambar = p.x >= 8.5 or p.z <= -13.0 or p.z >= 14.0
	visual.visible = gambar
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
			if gambar:
				var ayun := sin(lama_jalan * TAU * (1.8 + indeks * 0.07)) if berjalan else 0.0
				pose(i, p, ayun, waktu - waktu_jalan if bicara else -1.0)

func x_lintasan(indeks: int, z: float) -> float:
	var x := RUAS[indeks].x
	if indeks == 1:
		var tikung := smoothstep(3.4, 3.9, z) * (1.0 - smoothstep(6.1, 6.6, z))
		x -= 0.18 * tikung
	return x

func pose(i: int, p: Vector3, ayun: float, durasi_obrol: float) -> void:
	var basis := Basis(Vector3.UP, sudut_hadap[i])
	var skala: float = TINGGI[i] / 1.69
	var lebar := 0.93 + 0.045 * (i % 4)
	var f := Transform3D(basis.scaled_local(Vector3(lebar, skala, lebar)), p)
	var bob := absf(ayun) * 0.035
	jaket.set_instance_transform(i, f.translated_local(Vector3(0, bob, 0)))
	kepala.set_instance_transform(i, f.translated_local(Vector3(0, bob + 0.011 * sin(jam * 2.0 + i), 0)))
	var u := PEMBAWA_PAYUNG.find(i)
	var ke_dalam := -1.0 if p.x < 18 else 1.0
	var sisi_payung := 1.0 if basis.x.x * ke_dalam >= 0.0 else -1.0
	for j in 2:
		var sisi := -1.0 if j == 0 else 1.0
		var langkah := ayun * sisi
		var bahu := Vector3(sisi * 0.207, 1.367 + bob, 0)
		var gestur := langkah * -0.39
		if durasi_obrol >= 0.0 and j == 1 and int(durasi_obrol / 1.55) % 2 == i % 2:
			gestur = -0.48 - 0.24 * sin(durasi_obrol * 6.0 + i)
		if u >= 0 and sisi == sisi_payung:
			gestur = -0.77
			var tangan := f * (bahu + Basis(Vector3.RIGHT, gestur) * Vector3(0, -0.395, 0))
			payung.set_instance_transform(u, Transform3D(basis.scaled_local(Vector3(1, skala, 1)),
				tangan + Vector3.UP * (0.72 * skala)))
		lengan.set_instance_transform(i * 2 + j, f * Transform3D(Basis(Vector3.RIGHT, gestur), bahu))
		var pinggul := Vector3(sisi * 0.092, 0.865 + bob, 0)
		kaki.set_instance_transform(i * 2 + j, f * Transform3D(Basis(Vector3.RIGHT, langkah * 0.34), pinggul))

func batch(label: String, mesh: Mesh, cat: Material, jumlah: int) -> MultiMesh:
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
	visual.add_child(node)
	return m

func gabung(bagian: Array) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for potong in bagian:
		var mesh: Mesh = potong[0]
		var a := mesh.surface_get_arrays(0)
		var warna := PackedColorArray()
		warna.resize(a[Mesh.ARRAY_VERTEX].size())
		warna.fill(potong[3])
		a[Mesh.ARRAY_COLOR] = warna
		var berwarna := ArrayMesh.new()
		berwarna.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var f := Transform3D(Basis.from_scale(potong[2]), potong[1])
		s.append_from(berwarna, 0, f)
	return s.commit()
