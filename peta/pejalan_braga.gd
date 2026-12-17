extends Node3D
## Warga organik (mesh Blender 5.3 npc_warga.glb) di Jalan Braga (10 warga)
## dan Gang Pertama (7 warga: pedagang batagor, pelanggan, warga mengobrol,
## serta pejalan kaki gang). Semua dirender lewat MultiMesh tanpa bayangan.

const MODEL_NPC := preload("res://assets/characters/npc_warga.glb")
const EFEK_GORE := preload("res://komponen/efek_gore.gd")
const TEX_KAIN_NOR := preload("res://textures/concrete_wall_001_nor_gl.jpg")
const SHADER_NPC := preload("res://material/npc_warga.gdshader")
const NOISE_DETAIL := preload("res://material/GenanganNoise.tres")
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
var status_braga: Array[Dictionary] = []
var status_gang: Array[Dictionary] = []
var posisi_gang := PackedVector3Array()
var kurir: CharacterBody3D

func buat_status(acak: float) -> Dictionary:
	return {
		"tertabrak": false,
		"parah": false,
		"luka": false,
		"bangkit": 0.0,
		"durasi_jatuh": 2.4,
		"pos": Vector3.ZERO,
		"vel": Vector3.ZERO,
		"rot": Vector3.ZERO,
		"vrot": Vector3.ZERO,
		"waktu": 0.0,
		"darah_jatuh": false,
		"kaget": 0.0,
		"pose_acak": acak,
		"p_pos": Vector3.ZERO,
		"p_vel": Vector3.ZERO,
		"p_rot": Vector3.ZERO,
		"p_vrot": Vector3.ZERO,
	}

func _ready() -> void:
	add_to_group("pejalan_braga")
	kurir = get_node_or_null("../../../MC") as CharacterBody3D
	var jumlah := RUAS.size() * 2
	posisi_pejalan.resize(jumlah)
	sudut_hadap.resize(jumlah)
	posisi_gang.resize(TINGGI_GANG.size())
	sudut_gang.resize(TINGGI_GANG.size())
	for i in jumlah:
		status_braga.append(buat_status(fmod(i * 1.73, TAU)))
	for i in TINGGI_GANG.size():
		status_gang.append(buat_status(fmod((i + 5) * 2.11, TAU)))

	visual = Node3D.new()
	visual.name = "Warga"
	add_child(visual)
	visual_gang = Node3D.new()
	visual_gang.name = "WargaGang"
	add_child(visual_gang)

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

	var bagian := ekstrak_mesh()
	jaket = batch(visual, "Jaket", bagian["Badan"], cat_bagian(cat, 0), jumlah)
	kepala = batch(visual, "Kepala", bagian["Kepala"], cat_bagian(cat, 1), jumlah)
	lengan = batch(visual, "Lengan", bagian["Lengan"], cat_bagian(cat, 2), jumlah * 2)
	kaki = batch(visual, "Kaki", bagian["Kaki"], cat_bagian(cat, 3), jumlah * 2)
	payung = batch(visual, "Payung", bagian["Payung"], cat_payung, PEMBAWA_PAYUNG.size())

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
	g_jaket = batch(visual_gang, "Jaket", bagian["Badan"], cat_bagian(cat, 0), jg)
	g_kepala = batch(visual_gang, "Kepala", bagian["Kepala"], cat_bagian(cat, 1), jg)
	g_lengan = batch(visual_gang, "Lengan", bagian["Lengan"], cat_bagian(cat, 2), jg * 2)
	g_kaki = batch(visual_gang, "Kaki", bagian["Kaki"], cat_bagian(cat, 3), jg * 2)
	g_payung = batch(visual_gang, "Payung", bagian["Payung"], cat_payung, PAYUNG_GANG.size())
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
	var daftar_kendarai := get_tree().get_nodes_in_group("kendaraan_kendarai")

	for indeks in RUAS.size():
		var ruas := RUAS[indeks]
		var tengah := (ruas.y + ruas.z) * 0.5
		var waktu_jalan := (ruas.z - ruas.y) * 0.5 / (1.0 + 0.06 * indeks)
		var waktu_obrol := 5.9 + 0.4 * (indeks % 3)
		var waktu := fposmod(jam + ruas.w, 2.0 * waktu_jalan + waktu_obrol + 2.2)
		var bicara := waktu >= waktu_jalan and waktu < waktu_jalan + waktu_obrol
		if bicara and not bool(status_braga[indeks * 2]["tertabrak"]) and not bool(status_braga[indeks * 2 + 1]["tertabrak"]):
			obrolan.append(to_global(Vector3(x_lintasan(indeks, tengah), 1.6, tengah)))

		for sisi in 2:
			var i := indeks * 2 + sisi
			var st := status_braga[i]
			st["kaget"] = maxf(0.0, float(st["kaget"]) - dt)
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

			sudut_hadap[i] = lerp_angle(sudut_hadap[i], target_yaw, minf(dt * 8.0, 1.0))
			if bool(st["tertabrak"]):
				proses_warga_jatuh(st, dt, true, TINGGI[i] / 1.69)
				posisi_pejalan[i] = st["pos"]
				if gambar_braga:
					if bool(st["tertabrak"]):
						pose_warga_jatuh(jaket, kepala, lengan, kaki, payung, PEMBAWA_PAYUNG, TINGGI, i, st)
					else:
						var ayun := sin(lama_jalan * TAU * (1.8 + indeks * 0.07)) if berjalan else 0.0
						pose_warga(jaket, kepala, lengan, kaki, payung, PEMBAWA_PAYUNG, TINGGI,
							i, p, sudut_hadap[i], ayun, -1.0, false, float(st["kaget"]))
			else:
				posisi_pejalan[i] = p
				var kena := cek_tabrak_kendaraan(st, p, sudut_hadap[i], TINGGI[i] / 1.69, PEMBAWA_PAYUNG.find(i) >= 0, daftar_kendarai, status_braga, posisi_pejalan)
				if kena:
					proses_warga_jatuh(st, dt, true, TINGGI[i] / 1.69)
					posisi_pejalan[i] = st["pos"]
					if gambar_braga:
						pose_warga_jatuh(jaket, kepala, lengan, kaki, payung, PEMBAWA_PAYUNG, TINGGI, i, st)
				else:
					cek_senggol_kurir(st, p)
					if gambar_braga:
						var ayun := sin(lama_jalan * TAU * (1.8 + indeks * 0.07)) if berjalan else 0.0
						pose_warga(jaket, kepala, lengan, kaki, payung, PEMBAWA_PAYUNG, TINGGI,
							i, p, sudut_hadap[i], ayun, waktu - waktu_jalan if bicara else -1.0, false, float(st["kaget"]))

	if gambar_gang:
		perbarui_warga_gang(dt, daftar_kendarai)

func perbarui_warga_gang(dt: float, daftar_kendarai: Array = []) -> void:
	var target_gang: Array[Dictionary] = [
		{"pos": Vector3(1.62, 0.0, 8.80), "yaw": -PI * 0.5 - 0.16, "ayun": 0.0, "obrol": jam, "masak": true},
		{"pos": Vector3(0.28, 0.0, 9.35), "yaw": PI * 0.42, "ayun": 0.0, "obrol": jam + 0.8, "masak": false},
		{"pos": Vector3(0.22, 0.0, 8.20), "yaw": PI * 0.62, "ayun": 0.0, "obrol": jam + 2.1, "masak": false},
		{"pos": Vector3(-1.36, 0.0, 3.85), "yaw": PI, "ayun": 0.0, "obrol": jam + 1.3, "masak": false},
		{"pos": Vector3(-1.36, 0.0, 2.82), "yaw": 0.0, "ayun": 0.0, "obrol": jam + 2.7, "masak": false},
	]
	var jalur_gang: Array[Vector4] = [
		Vector4(-1.08, -11.5, 1.2, 0.0),
		Vector4(1.06, -12.0, 5.2, 6.4),
	]
	for idx in 2:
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
		var id := 5 + idx
		sudut_gang[id] = lerp_angle(sudut_gang[id], target_yaw, minf(dt * 7.0, 1.0))
		var ayun := sin(jam * TAU * 1.75 + idx) if (maju or balik) else 0.0
		target_gang.append({"pos": Vector3(j.x, 0.0, z), "yaw": sudut_gang[id], "ayun": ayun, "obrol": -1.0, "masak": false})

	for i in target_gang.size():
		var tg := target_gang[i]
		var st := status_gang[i]
		st["kaget"] = maxf(0.0, float(st["kaget"]) - dt)
		if i < 5:
			sudut_gang[i] = float(tg["yaw"])
		var p: Vector3 = tg["pos"]
		if bool(st["tertabrak"]):
			proses_warga_jatuh(st, dt, false, TINGGI_GANG[i] / 1.69)
			posisi_gang[i] = st["pos"]
			if bool(st["tertabrak"]):
				pose_warga_jatuh(g_jaket, g_kepala, g_lengan, g_kaki, g_payung, PAYUNG_GANG, TINGGI_GANG, i, st)
			else:
				pose_warga(g_jaket, g_kepala, g_lengan, g_kaki, g_payung, PAYUNG_GANG, TINGGI_GANG,
					i, p, sudut_gang[i], float(tg["ayun"]), -1.0, false, float(st["kaget"]))
		else:
			posisi_gang[i] = p
			var kena := cek_tabrak_kendaraan(st, p, float(tg["yaw"]), TINGGI_GANG[i] / 1.69, PAYUNG_GANG.find(i) >= 0, daftar_kendarai, status_gang, posisi_gang)
			if kena:
				proses_warga_jatuh(st, dt, false, TINGGI_GANG[i] / 1.69)
				posisi_gang[i] = st["pos"]
				pose_warga_jatuh(g_jaket, g_kepala, g_lengan, g_kaki, g_payung, PAYUNG_GANG, TINGGI_GANG, i, st)
			else:
				cek_senggol_kurir(st, p)
				pose_warga(g_jaket, g_kepala, g_lengan, g_kaki, g_payung, PAYUNG_GANG, TINGGI_GANG,
					i, p, sudut_gang[i], float(tg["ayun"]), float(tg["obrol"]), bool(tg["masak"]), float(st["kaget"]))

func cek_senggol_kurir(st: Dictionary, pos_warga: Vector3) -> void:
	if kurir == null or bool(kurir.get("sedang_mengemudi")):
		return
	if kurir.velocity.length() < 3.2 or float(st["kaget"]) > 0.2:
		return
	var d := Vector2(kurir.global_position.x - pos_warga.x, kurir.global_position.z - pos_warga.z)
	if d.length_squared() < 0.52:
		st["kaget"] = 1.6

func cek_tabrak_kendaraan(
	st: Dictionary, pos_warga: Vector3, yaw: float, skala: float, punya_payung: bool,
	daftar_kendarai: Array, daftar_st: Array[Dictionary], posisi_semua: PackedVector3Array
) -> bool:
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
		if absf(loc.x) < hx and absf(loc.z) < hz and absf(loc.y) < 1.7:
			var dorong_samping := pos_warga - veh.global_position
			dorong_samping.y = 0.0
			dorong_samping = dorong_samping.normalized() if dorong_samping.length_squared() > 0.001 else veh.global_transform.basis.x
			var berdarah := laju > 5.5
			var parah := laju > 9.5
			var durasi_jatuh := 10.5 if parah else (3.8 if berdarah else 2.2)
			st["tertabrak"] = true
			st["luka"] = berdarah
			st["parah"] = parah
			st["bangkit"] = 0.0
			st["durasi_jatuh"] = durasi_jatuh
			st["waktu"] = 0.0
			st["darah_jatuh"] = false
			st["pos"] = pos_warga + Vector3(0.0, 0.90 * skala, 0.0)
			if not berdarah:
				st["vel"] = v_veh * 0.82 + dorong_samping * 1.0 + Vector3.UP * 0.95
				st["vrot"] = Vector3(randf_range(2.5, 4.5), randf_range(-2.5, 2.5), randf_range(-3.0, 3.0))
			elif not parah:
				st["vel"] = v_veh * 1.02 + dorong_samping * 1.8 + Vector3.UP * clampf(1.4 + laju * 0.18, 1.8, 3.2)
				st["vrot"] = Vector3(randf_range(4.5, 7.5), randf_range(-4.0, 4.0), randf_range(-5.0, 5.0))
			else:
				st["vel"] = v_veh * 1.12 + dorong_samping * 2.4 + Vector3.UP * clampf(2.0 + laju * 0.24, 2.6, 4.6)
				st["vrot"] = Vector3(randf_range(6.0, 9.5), randf_range(-5.5, 5.5), randf_range(-6.5, 6.5))
			st["rot"] = Vector3(0.0, yaw, 0.0)
			if punya_payung:
				st["p_pos"] = pos_warga + Vector3(0.0, 1.5, 0.0)
				st["p_vel"] = (st["vel"] as Vector3) * 0.8 + Vector3.UP * 1.6
				st["p_rot"] = Vector3.ZERO
				st["p_vrot"] = Vector3(randf_range(-6.0, 6.0), randf_range(-6.0, 6.0), randf_range(-6.0, 6.0))
			var gore := EFEK_GORE.dapatkan(self)
			if gore != null:
				var intens := 0.28 if not berdarah else clampf((laju - 5.0) / 7.5, 0.30, 1.0)
				gore.picu_tabrak_npc(st["pos"], v_veh, intens, berdarah)
			if veh.has_method("terima_hentakan_ringan"):
				veh.terima_hentakan_ringan(clampf(laju / 8.5, 0.25, 0.95))
			for j in daftar_st.size():
				var st_lain := daftar_st[j]
				if st_lain != st and not bool(st_lain["tertabrak"]) and posisi_semua[j].distance_squared_to(pos_warga) < 36.0:
					st_lain["kaget"] = 2.6
			return true
	return false

func proses_warga_jatuh(st: Dictionary, dt: float, di_braga: bool, skala := 1.0) -> void:
	var waktu := float(st["waktu"]) + dt
	st["waktu"] = waktu
	var pos: Vector3 = st["pos"]
	var vel: Vector3 = st["vel"]
	var rot: Vector3 = st["rot"]
	var vrot: Vector3 = st["vrot"]

	var min_x := 12.35 if di_braga else -2.05
	var max_x := 23.65 if di_braga else 2.05
	var min_z := -14.5
	var max_z := 29.4 if di_braga else 14.5
	var y_dasar := 0.08 if (di_braga and (pos.x <= 14.0 or pos.x >= 22.0)) else 0.0
	var y_lantai := y_dasar + 0.16

	var parah := bool(st["parah"])
	var durasi_jatuh := float(st["durasi_jatuh"])
	if not parah and waktu >= durasi_jatuh:
		var bangkit := minf(1.0, float(st["bangkit"]) + dt / 0.85)
		st["bangkit"] = bangkit
		var t_b := smoothstep(0.0, 1.0, bangkit)
		pos.y = lerpf(y_lantai, y_dasar + 0.90 * skala, t_b)
		rot.x = lerpf(rot.x, 0.0, minf(dt * 8.0, 1.0))
		rot.z = lerpf(rot.z, 0.0, minf(dt * 8.0, 1.0))
		st["pos"] = pos
		st["rot"] = rot
		if bangkit >= 1.0:
			st["tertabrak"] = false
			st["bangkit"] = 0.0
			st["kaget"] = 1.8
		return

	vel.y -= 15.5 * dt
	pos += vel * dt

	if pos.x < min_x:
		pos.x = min_x
		vel.x = absf(vel.x) * 0.35
	elif pos.x > max_x:
		pos.x = max_x
		vel.x = -absf(vel.x) * 0.35
	if pos.z < min_z:
		pos.z = min_z
		vel.z = absf(vel.z) * 0.35
	elif pos.z > max_z:
		pos.z = max_z
		vel.z = -absf(vel.z) * 0.35

	y_dasar = 0.08 if (di_braga and (pos.x <= 14.0 or pos.x >= 22.0)) else 0.0
	y_lantai = y_dasar + 0.16
	if pos.y <= y_lantai:
		pos.y = y_lantai
		if parah and not bool(st["darah_jatuh"]):
			st["darah_jatuh"] = true
			var gore := EFEK_GORE.dapatkan(self)
			if gore != null:
				gore.tambah_genangan(pos, 0.65)
		if vel.y < -2.2:
			vel.y = -vel.y * 0.22
		else:
			vel.y = 0.0
		vel.x = move_toward(vel.x, 0.0, 7.5 * dt)
		vel.z = move_toward(vel.z, 0.0, 7.5 * dt)
		rot.x = lerpf(rot.x, PI * 0.5, minf(dt * 10.0, 1.0))
		rot.z = lerpf(rot.z, 0.0, minf(dt * 10.0, 1.0))
		vrot *= maxf(0.0, 1.0 - 8.5 * dt)
	else:
		rot += vrot * dt

	var p_pos: Vector3 = st["p_pos"]
	var p_vel: Vector3 = st["p_vel"]
	var p_rot: Vector3 = st["p_rot"]
	var p_vrot: Vector3 = st["p_vrot"]
	p_vel.y -= 11.0 * dt
	p_pos += p_vel * dt
	p_pos.x = clampf(p_pos.x, min_x, max_x)
	p_pos.z = clampf(p_pos.z, min_z, max_z)
	var yp := (0.08 if (di_braga and (p_pos.x <= 14.0 or p_pos.x >= 22.0)) else 0.0) + 0.10
	if p_pos.y <= yp:
		p_pos.y = yp
		p_vel.y = 0.0
		p_vel.x = move_toward(p_vel.x, 0.0, 6.0 * dt)
		p_vel.z = move_toward(p_vel.z, 0.0, 6.0 * dt)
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

	if parah and waktu > durasi_jatuh:
		st["tertabrak"] = false

func x_lintasan(indeks: int, z: float) -> float:
	var x := RUAS[indeks].x
	if indeks == 1:
		var tikung := smoothstep(3.4, 3.9, z) * (1.0 - smoothstep(6.1, 6.6, z))
		x -= 0.18 * tikung
	return x

func pose_warga(
	m_jaket: MultiMesh, m_kepala: MultiMesh, m_lengan: MultiMesh, m_kaki: MultiMesh,
	m_payung: MultiMesh, daftar_payung: Array, daftar_tinggi: Array,
	i: int, p: Vector3, yaw: float, ayun: float, durasi_obrol: float, memasak: bool, kaget := 0.0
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
		if kaget > 0.0:
			gestur = -2.2 + sin(jam * 14.0 + j) * 0.25
		elif memasak:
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

func pose_warga_jatuh(
	m_jaket: MultiMesh, m_kepala: MultiMesh, m_lengan: MultiMesh, m_kaki: MultiMesh,
	m_payung: MultiMesh, daftar_payung: Array, daftar_tinggi: Array,
	i: int, st: Dictionary
) -> void:
	var skala: float = daftar_tinggi[i] / 1.69
	var lebar := 0.94 + 0.04 * (i % 4)
	var pusat := Vector3(0.0, 0.90, 0.0)
	var rot: Vector3 = st["rot"]
	var pos: Vector3 = st["pos"]
	var basis := Basis.from_euler(rot)
	var f := Transform3D(basis.scaled_local(Vector3(lebar, skala, lebar)), pos) * Transform3D(Basis.IDENTITY, -pusat)
	m_jaket.set_instance_transform(i, f)
	m_kepala.set_instance_transform(i, f)
	var acak := float(st["pose_acak"])
	var sisa := 1.0 - float(st["bangkit"])
	var goyang := clampf((st["vel"] as Vector3).length() * 0.08, 0.0, 0.45) * sin(jam * 10.0 + acak)
	for j in 2:
		var sisi := -1.0 if j == 0 else 1.0
		var bahu := Vector3(sisi * 0.215, 1.36, 0)
		var rot_lengan := Vector3(-1.35 + goyang * sisi + 0.3 * sin(acak + j), 0.0, sisi * (0.65 + 0.25 * cos(acak))) * sisa
		m_lengan.set_instance_transform(i * 2 + j, f * Transform3D(Basis.from_euler(rot_lengan), bahu))
		var pinggul := Vector3(sisi * 0.095, 0.86, 0)
		var rot_kaki := Vector3(0.35 * sin(acak + j * 1.7) + goyang * -sisi, 0.0, sisi * 0.28) * sisa
		m_kaki.set_instance_transform(i * 2 + j, f * Transform3D(Basis.from_euler(rot_kaki), pinggul))
	var u := daftar_payung.find(i)
	if u >= 0:
		var p_rot: Vector3 = st["p_rot"]
		var p_pos: Vector3 = st["p_pos"]
		m_payung.set_instance_transform(u, Transform3D(Basis.from_euler(p_rot).scaled_local(Vector3(1.0, skala, 1.0)), p_pos))

# Material NPC per bagian tubuh (lihat npc_warga.gdshader `bagian`).
func cat_bagian(cat: ShaderMaterial, bagian_tubuh: int) -> ShaderMaterial:
	var m := cat.duplicate() as ShaderMaterial
	m.set_shader_parameter("bagian", bagian_tubuh)
	return m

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
