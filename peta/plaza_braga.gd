extends "res://bentuk.gd"
## Plaza pejalan kaki. Titik masuk dari z negatif dan area duduk di tepi.

const BENDA_RUSAK := preload("res://komponen/destructible/benda_rusak.gd")
const LAMPU := preload("res://komponen/LampuKlasik.tscn")
const GEROBAK := preload("res://komponen/Gerobak.tscn")
const MOTOR := preload("res://komponen/Motor.tscn")
const WARGA := preload("res://assets/characters/npc_warga.glb")
const AUDIO := preload("res://assets/audio/braga/obrolan.ogg")
const PAVING := preload("res://material/paving_braga.gdshader")
const LOGAM := "202931"
const KAYU := "775142"

var judul := "BRAGA"
var pejalan: Array[Node3D] = []
var kaki_pejalan: Array[Array] = []
var fase := 0.0
var lampu_dekat: Array[Light3D] = []
var partikel_dekat: Array[GPUParticles3D] = []
var aktif_dekat := true
var profil_spawn_warga_us := 0
var mat_batu := ShaderMaterial.new()

func _ready() -> void:
	mat_batu.shader = PAVING
	var lantai := box(0, 0.0, 0, 6.5, 0.12, 8.0, STEEL, 0, 0.035)
	lantai.material_override = mat_batu
	lantai.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	solid(0, 0, 0, 6.5, 0.12, 8.0)
	for x in [-3.22, 3.22]:
		for i in 11:
			var warna := IVORY if i % 2 == 0 else LOGAM
			box(x, 0.07, -3.57 + i * 0.72, 0.13, 0.13, 0.72, warna, 0, 0.012).cast_shadow = 0
	bangun_huruf()
	bangun_jam()
	pasang(LAMPU, Vector3(-2.72, 0.06, -1.9), PI * 0.5)
	pasang(GEROBAK, Vector3(-2.25, 0.06, 3.05), PI * 0.5)
	pasang(MOTOR, Vector3(2.24, 0.067, 1.05), PI / 2)
	sepeda(Vector3(2.55, 0.065, -2.8))
	pasang_benda_rusak("PotPlaza", Vector3(-2.56, 0.065, -3.20), 1)
	pasang_benda_rusak("PetiPlaza", Vector3(2.55, 0.065, 3.29), 0)
	box(-2.51, 0.52, -0.49, 0.57, 0.10, 1.42, KAYU)
	box(-2.78, 0.79, -0.49, 0.11, 0.47, 1.42, KAYU)
	for z in [-0.94, -0.04]:
		box(-2.51, 0.28, z, 0.42, 0.45, 0.12, LOGAM)
	var sebelum_warga := Time.get_ticks_usec()
	bangun_warga()
	profil_spawn_warga_us = Time.get_ticks_usec() - sebelum_warga
	var suara := AudioStreamPlayer3D.new()
	var sumber := AUDIO.duplicate() as AudioStreamOggVorbis
	sumber.loop = true
	suara.stream = sumber
	suara.position = Vector3(-2.1, 1.25, 0.5)
	suara.unit_size = 2.2
	suara.max_distance = 13.0
	suara.volume_db = -20.0
	suara.autoplay = true
	add_child(suara)
	for node in find_children("*", "GeometryInstance3D", true, false):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if node is GPUParticles3D and node.emitting:
			partikel_dekat.append(node)
			node.emitting = false
	for node in find_children("*", "Light3D", true, false):
		lampu_dekat.append(node)
		node.hide()
	aktif_dekat = false

func pasang(scene: PackedScene, lokasi: Vector3, yaw: float) -> void:
	var barang := scene.instantiate() as Node3D
	barang.position = lokasi
	barang.rotation.y = yaw
	add_child(barang)

func pasang_benda_rusak(nama: String, p: Vector3, jenis: int) -> void:
	var prop := BENDA_RUSAK.new()
	prop.name = nama
	prop.position = p
	prop.jenis = jenis
	prop.pulih_otomatis = 18.0
	add_child(prop)

func bangun_huruf() -> void:
	var dasar := Vector3(0, 0.41, 2.0)
	if judul != "BRAGA":
		box(0, 0.91, dasar.z, 4.65, 1.14, 0.29, LOGAM)
		var papan := words(0, 1.00, dasar.z - 0.16, judul, 0.35, IVORY, FONT_DECO)
		papan.rotation.y = PI
		solid(0, 0.91, dasar.z, 4.65, 1.14, 0.29)
		return
	box(0, 0.23, dasar.z, 5.82, 0.34, 0.62, "383d46")
	solid(0, 0.25, dasar.z, 5.82, 0.45, 0.62)
	var alur := {
		"B": [[0,0],[0,10],[5,10],[7,8],[7,7],[5,5],[0,5],[5,5],[7,3],[7,2],[5,0],[0,0]],
		"R": [[0,0],[0,10],[5,10],[7,8],[7,7],[5,5],[0,5],[3,5],[7,0]],
		"A": [[0,0],[3.5,10],[7,0]],
		"G": [[7,8],[5,10],[2,10],[0,8],[0,2],[2,0],[5,0],[7,2],[7,4],[4.6,4]]
	}
	for i in judul.length():
		var karakter := judul.substr(i, 1)
		var x := (judul.length() * 0.5 - i - 0.5) * 1.10 + 0.385
		var asal := dasar + Vector3(x, 0.12, 0)
		var titik: Array = alur.get(karakter, [])
		for j in range(1, titik.size()):
			var a := asal + Vector3(-titik[j - 1][0] * 0.11, titik[j - 1][1] * 0.104, 0)
			var b := asal + Vector3(-titik[j][0] * 0.11, titik[j][1] * 0.104, 0)
			tube(a, b, 0.072, "ffe8cd", 0.85)
		if karakter == "A":
			tube(asal + Vector3(-0.15, 0.40, 0), asal + Vector3(-0.62, 0.40, 0), 0.072, "ffe8cd", 0.85)

func bangun_jam() -> void:
	var x := 2.50
	var z := -0.68
	box(x, 0.23, z, 0.45, 0.34, 0.42, LOGAM)
	solid(x, 1.55, z, 0.43, 3.0, 0.4)
	tube(Vector3(x, 0.35, z), Vector3(x, 2.81, z), 0.057, LOGAM)
	for y in [0.47, 1.76, 2.20]:
		tube(Vector3(x, y - 0.045, z), Vector3(x, y + 0.045, z), 0.12, "675545")
	tube(Vector3(x, 2.72, z - 0.095), Vector3(x, 2.72, z + 0.095), 0.46, LOGAM)
	for sisi in [-1.0, 1.0]:
		var muka := z + float(sisi) * 0.55
		var piring := CylinderMesh.new()
		piring.top_radius = 0.355
		piring.bottom_radius = 0.355
		piring.height = 0.045
		piring.radial_segments = 32
		place(piring, Vector3(x, 2.72, muka), "edcb92", 0.35).rotation.x = PI / 2
		var angka := words(x, 2.74, muka + 0.028 * sisi, "XII\nIX   III\nVI", 0.106, LOGAM, FONT_DECO)
		angka.rotation.y = PI if sisi < 0 else 0.0
		for jarum in [Vector3(-0.13, -0.13, 0), Vector3(0.14, 0.20, 0)]:
			var tengah := Vector3(x, 2.72, muka + 0.031 * sisi)
			tube(tengah, tengah + jarum, 0.014, LOGAM)

func sepeda(p: Vector3) -> void:
	var roda := TorusMesh.new()
	roda.inner_radius = 0.25
	roda.outer_radius = 0.28
	roda.rings = 12
	roda.ring_segments = 8
	var a := p + Vector3(-0.43, 0.28, 0)
	var b := p + Vector3(0.43, 0.28, 0)
	var sadel := p + Vector3(-0.14, 0.76, 0)
	var stang := p + Vector3(0.36, 0.82, 0)
	for t in [a, b]:
		place(roda, t, LOGAM).rotation.x = PI / 2
		tube(t + Vector3.UP * 0.25, t - Vector3.UP * 0.25, 0.008, STEEL)
		tube(t + Vector3.RIGHT * 0.25, t - Vector3.RIGHT * 0.25, 0.008, STEEL)
	for bagian in [[a, sadel], [a, b], [sadel, stang], [stang, b], [sadel, p + Vector3.UP * 0.28]]:
		tube(bagian[0], bagian[1], 0.021, "9d5545")
	box(sadel.x, sadel.y + 0.03, sadel.z, 0.22, 0.045, 0.11, LOGAM)
	tube(stang - Vector3.BACK * 0.16, stang + Vector3.BACK * 0.16, 0.018, LOGAM)

func model_bagian(sumber: Node3D, nama: String, induk: Node3D, p: Vector3, warna: String) -> MeshInstance3D:
	var asal := sumber.find_child(nama, true, false) as MeshInstance3D
	var m := MeshInstance3D.new()
	m.mesh = asal.mesh
	m.material_override = paint(warna)
	m.position = p
	induk.add_child(m)
	return m

func bangun_warga() -> void:
	var sumber := WARGA.instantiate() as Node3D
	var duduk: Node3D = group(Vector3(-2.52, 0.06, -0.53), PI * 0.5)
	model_bagian(sumber, "Badan", duduk, Vector3.DOWN * 0.34, "52686a")
	model_bagian(sumber, "Kepala", duduk, Vector3.DOWN * 0.34, "cf9a78")
	for sisi in [-1.0, 1.0]:
		var x := float(sisi) * 0.12
		duduk.tube(Vector3(x, 0.57, 0.0), Vector3(x, 0.51, 0.39), 0.085, "3a465a")
		duduk.tube(Vector3(x, 0.51, 0.39), Vector3(x, 0.08, 0.39), 0.063, "3a465a")
		duduk.box(x, 0.055, 0.46, 0.15, 0.11, 0.22, LOGAM)
	for i in 2:
		var n: Node3D = group(Vector3(-1.27 if i == 0 else 1.44, 0.065, 0.0))
		pejalan.append(n)
		var warna := "a35c52" if i == 0 else "52658d"
		model_bagian(sumber, "Badan", n, Vector3.ZERO, warna)
		model_bagian(sumber, "Kepala", n, Vector3.ZERO, "c59579")
		var kaki := []
		for sisi in [-1, 1]:
			model_bagian(sumber, "Lengan", n, Vector3(0.18 * sisi, 1.25, 0), warna)
			kaki.append(model_bagian(sumber, "Kaki", n, Vector3(0.10 * sisi, 0.76, 0), "3a465a"))
		kaki_pejalan.append(kaki)
	sumber.free()

func _process(dt: float) -> void:
	var kamera := get_viewport().get_camera_3d()
	var dekat := kamera != null and kamera.global_position.distance_squared_to(global_position) <= 3600.0
	if dekat != aktif_dekat:
		aktif_dekat = dekat
		for lampu in lampu_dekat:
			lampu.visible = dekat
		for partikel in partikel_dekat:
			partikel.emitting = dekat
	if not dekat:
		return
	fase += dt
	for i in mini(pejalan.size(), kaki_pejalan.size()):
		var waktu := fase * 0.43 + i * 1.6
		var n := pejalan[i]
		n.position.z = -0.75 + sin(waktu) * 2.0
		n.rotation.y = 0.0 if cos(waktu) > 0.0 else PI
		for k in 2:
			kaki_pejalan[i][k].rotation.x = sin(fase * 5.9 + k * PI + i) * 0.24 * absf(cos(waktu))
