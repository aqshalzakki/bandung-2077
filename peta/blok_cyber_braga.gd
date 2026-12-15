@tool
extends "res://bentuk.gd"
## Dekorasi per ruas. Koordinat mengikuti muka gedung Jalan Braga.

const DETAIL := preload("res://komponen/DetailGang.tscn")
const KABUT := preload("res://material/kabut_blok_cyber.gdshader")
const LAYAR := preload("res://material/layar_blok_cyber.gdshader")
const HOLOGRAM := preload("res://material/hologram_blok_cyber.gdshader")
const UAP := preload("res://komponen/UapBraga.tscn")
const BAJA := "283240"
const Z_JEMBATAN := 10.55

@export var judul_layar := "SINYAL MALAM"
@export var subjudul_layar := "BRAGA 2077   //   SIARAN LOKAL"
@export var judul_hologram := "JEDA"
@export_enum("Tengah", "Utara", "Selatan") var ruas := 0
var detail

func _ready() -> void:
	detail = DETAIL.instantiate()
	add_child(detail)
	match ruas:
		0:
			bangun_tengah()
		1:
			bangun_papan([
				[12.85, 6.9, -10.3, "ROTI", GOLD], [12.94, 7.5, -4.1, "SENI", MINT],
				[23.1, 7.0, -11.9, "ARUN", MINT], [23.2, 6.6, -4.8, "ARA", PINK],
			])
			bangun_kabel(-12.8, 6.6, 7.5, 0.72, 0.8, true)
			bangun_kabel(-3.2, 7.3, 6.7, -0.48, 1.1, false)
			bangun_proyeksi(Vector3(22.85, 4.35, -8.65), -PI * 0.5)
		2:
			bangun_papan([
				[12.92, 7.6, 24.5, "FILM", PINK],
				[23.17, 6.1, 18.7, "POS", GOLD], [23.08, 7.7, 25.45, "PASAR", MINT],
			])
			bangun_kabel(22.3, 6.6, 7.3, 0.58, 0.95, true)
			bangun_kabel(27.1, 8.0, 6.9, -0.53, 1.24, false)
			bangun_proyeksi(Vector3(13.25, 4.6, 26.8), PI * 0.5)
	detail.build()

func bangun_tengah() -> void:
	bangun_papan([
		[12.73, 4.9, 1.0, "SELA", MINT], [13.04, 7.35, 1.25, "KOPI", PINK],
		[12.75, 5.6, 5.8, "RADIO", "ffab54"], [13.14, 8.25, 6.13, "NADA", MINT],
		[12.8, 5.05, 13.05, "CETAK", "a189ff"], [13.07, 7.7, 13.34, "JEDA", PINK],
		[23.29, 4.85, 1.9, "ROTI", MINT], [22.93, 7.55, 2.16, "RONA", "ff927a"],
		[23.2, 4.45, 7.45, "OPTIK", PINK], [22.85, 7.2, 7.67, "LUMEN", MINT],
		[23.23, 5.28, 13.7, "ARUN", "b296ff"], [22.93, 8.15, 13.98, "KASET", PINK],
	])
	bangun_jembatan()
	bangun_utilitas()
	bangun_proyeksi(Vector3(13.8, 4.16, 2.3), PI * 0.5)
	bangun_proyeksi(Vector3(22.15, 4.45, 12.0), -PI * 0.5)
	bangun_kabut()
	bangun_cahaya()

func kotak(jenis: String, p: Vector3, ukuran: Vector3, warna: String) -> void:
	detail.piece(Transform3D.IDENTITY, jenis, p, ukuran, warna)

func batang(a: Vector3, b: Vector3, lebar: float, warna: String) -> void:
	detail.link(Transform3D.IDENTITY, "tabung", a, b, lebar, warna)

func tulisan(p: Vector3, yaw: float, teks: String, ukuran: float, warna: String) -> Label3D:
	var label := words(p.x, p.y, p.z, teks, ukuran, warna)
	label.rotation.y = yaw
	label.visibility_range_end = 36.0
	return label

func bangun_papan(daftar: Array) -> void:
	for papan in daftar:
		var p := Vector3(papan[0], papan[1], papan[2])
		var warna: String = papan[4]
		var teks: String = papan[3]
		var tinggi := clampf(0.54 + teks.length() * 0.36, 1.85, 2.5)
		var arah := -1.0 if p.x < 18.0 else 1.0
		var x_tembok := 11.98 if arah < 0 else 24.02
		kotak("dinding", p, Vector3(0.6, tinggi, 0.13), "121525")
		for sisi: float in [-1.0, 1.0]:
			kotak("led", p + Vector3(sisi * 0.28, 0, 0), Vector3(0.028, tinggi, 0.16), warna)
			kotak("led", p + Vector3(0, sisi * tinggi * 0.5, 0), Vector3(0.57, 0.028, 0.16), warna)
			var y := p.y + sisi * tinggi * 0.31
			batang(Vector3(x_tembok, y, p.z), Vector3(p.x + arah * 0.28, y, p.z), 0.075, BAJA)
			var label := tulisan(p + Vector3.BACK * sisi * 0.075, PI if sisi < 0 else 0.0,
				"\n".join(teks.split()), minf(0.32, 2.15 / teks.length()), warna)
			label.line_spacing = -4.0

func bangun_jembatan() -> void:
	var z := Z_JEMBATAN
	kotak("dinding", Vector3(18, 7.58, z), Vector3(12.2, 0.42, 2.12), "303b4b")
	for sisi: float in [-1.0, 1.0]:
		var tepi := z + sisi * 1.04
		kotak("dinding", Vector3(18, 9.93, tepi), Vector3(12.2, 0.19, 0.15), BAJA)
		kotak("led", Vector3(18, 7.47, tepi + sisi * 0.06), Vector3(11.7, 0.045, 0.036), MINT)
		for i in 7:
			var x := 12.15 + float(i) * 1.95
			kotak("dinding", Vector3(x, 8.78, tepi), Vector3(0.11, 2.40, 0.14), BAJA)
		for x in [12.35, 23.65]:
			batang(Vector3(x, 7.53, tepi), Vector3(x + (1.25 if x < 18.0 else -1.25), 9.87, tepi), 0.11, "536276")
		var muka := tepi + sisi * 0.105
		var yaw := PI if sisi < 0.0 else 0.0
		panel(Vector3(18, 8.78, muka), Vector2(8.8, 2.12), yaw, LAYAR, "IklanSinyal")
		tulisan(Vector3(18 - sisi * 1.59, 8.96, muka + sisi * 0.025), yaw, judul_layar, 0.67, "e6fbff")
		tulisan(Vector3(18 - sisi * 1.56, 8.48, muka + sisi * 0.025), yaw, subjudul_layar, 0.22, "ff99d4")

func panel(p: Vector3, ukuran: Vector2, yaw: float, shader: Shader, nama: String) -> void:
	var mesh := QuadMesh.new()
	mesh.size = ukuran
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var layar := MeshInstance3D.new()
	layar.name = nama
	layar.mesh = mesh
	layar.material_override = mat
	layar.position = p
	layar.rotation.y = yaw
	layar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(layar)

func bangun_utilitas() -> void:
	for n in 5:
		var z: float = [0.9, 3.65, 6.9, 12.3, 14.15][n]
		var bohlam := n % 2 == 0
		bangun_kabel(z, 6.25 + n * 0.23, 7.83 - n * 0.18, 0.78 if bohlam else -0.62, 0.6 + 0.22 * n, bohlam)
	for sisi: float in [-1.0, 1.0]:
		var x := 18.0 + sisi * 5.75
		var belakang := 18.0 + sisi * 5.99
		for i in 2:
			var z := (6.4 if sisi < 0 else 12.27) + i * 0.24
			batang(Vector3(x, 2.96, z), Vector3(x, 8.55, z), 0.14, "604457")
			batang(Vector3(x, 8.55, z), Vector3(belakang, 8.65, z), 0.14, BAJA)
			for y in [3.36, 5.16, 7.16]:
				batang(Vector3(x, y - 0.035, z), Vector3(x, y + 0.035, z), 0.21, "718199")
		var emitter := UAP.instantiate() as GPUParticles3D
		emitter.position = Vector3(x - sisi * 0.13, 2.99, 6.4 if sisi < 0.0 else 12.27)
		emitter.amount = 5
		emitter.scale = Vector3.ONE * 1.5
		add_child(emitter)

func bangun_kabel(z: float, y_kiri: float, y_kanan: float, geser: float, kendur: float, bohlam: bool) -> void:
	var awal := Vector3(12.08, y_kiri, z)
	var akhir := Vector3(23.93, y_kanan, z + geser)
	var lalu := awal
	for i in range(1, 11):
		var t := float(i) / 10.0
		var titik := awal.lerp(akhir, t) - Vector3.UP * sin(t * PI) * kendur
		batang(lalu, titik, 0.035 if bohlam else 0.023, "151827")
		if bohlam and i % 3 == 0:
			kotak("led", titik - Vector3.UP * 0.06, Vector3(0.095, 0.11, 0.095), "ffd7a0")
		lalu = titik

func bangun_proyeksi(p: Vector3, yaw: float) -> void:
	panel(p, Vector2(1.7, 1.62), yaw, HOLOGRAM, "Proyeksi")
	tulisan(p + Vector3(sin(yaw) * 0.016, 0, 0), yaw, judul_hologram, 0.22, "a1fff7")
	var x_tembok := 12.02 if yaw > 0.0 else 23.98
	var alas := p - Vector3.UP * 0.87
	kotak("dinding", alas, Vector3(0.3, 0.09, 0.63), BAJA)
	batang(Vector3(x_tembok, alas.y, alas.z), alas, 0.09, BAJA)

func bangun_kabut() -> void:
	var volume := FogVolume.new()
	volume.name = "KabutUnguCyan"
	volume.position = Vector3(18, 4.9, 7.5)
	volume.size = Vector3(17, 11, 47)
	var mat := ShaderMaterial.new()
	mat.shader = KABUT
	volume.material = mat
	add_child(volume)

func bangun_cahaya() -> void:
	for data in [[Vector3(13.13, 4.66, 4.8), Vector3(16.5, 0, 6.95), MINT],
			[Vector3(22.90, 4.88, 10.9), Vector3(18.5, 0, 10.0), PINK]]:
		var lampu := SpotLight3D.new()
		lampu.position = data[0]
		lampu.light_color = Color(data[2])
		lampu.light_energy = 4.3
		lampu.light_specular = 0.57
		lampu.light_volumetric_fog_energy = 0.32
		lampu.spot_range = 9.0
		lampu.spot_angle = 34.0
		lampu.distance_fade_enabled = true
		lampu.distance_fade_begin = 23.0
		lampu.distance_fade_length = 7.0
		add_child(lampu)
		lampu.look_at(to_global(data[1]))
