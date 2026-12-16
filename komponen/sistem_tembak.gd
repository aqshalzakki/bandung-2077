extends Node3D
## Fondasi sistem shooter third-person, dash, animasi prosedural senjata,
## efek tembak (pool), dan audio DSP orisinal untuk Bandung 2077.

signal tembakan_dilepas(titik_impak: Vector3, normal: Vector3, kena: bool, sasaran: Object)
signal status_berubah()

const WAKTU_SIAGA := 4.5
const JUMLAH_TRACER := 6
const JUMLAH_IMPAK := 6
const POSE_SENJATA := preload("res://komponen/pose_senjata.gd")
const VFX := preload("res://komponen/vfx_tempur.gd")

const JALUR_SFX := {
	"tembak": "res://assets/audio/senjata/pistol_tembak.ogg",
	"tembak_smg": "res://assets/audio/senjata/smg_tembak.ogg",
	"tembak_shotgun": "res://assets/audio/senjata/shotgun_tembak.ogg",
	"kosong": "res://assets/audio/senjata/pistol_kosong.ogg",
	"mag_keluar": "res://assets/audio/senjata/pistol_mag_keluar.ogg",
	"mag_masuk": "res://assets/audio/senjata/pistol_mag_masuk.ogg",
	"kokang": "res://assets/audio/senjata/pistol_kokang.ogg",
	"dash": "res://assets/audio/senjata/dash.ogg",
	"impak": "res://assets/audio/senjata/impak_peluru.ogg",
}

static var cache_sfx: Dictionary = {}

var kurir: CharacterBody3D
var skel: Skeleton3D
var indeks_tulang: Dictionary = {}
var mesh_rok: MeshInstance3D
var koreksi_rok := PackedInt32Array()
var bobot_rok_sebelum := Vector2(-1.0, -1.0)

var senjata_aktif: Dictionary = {
	"id": "kujang_9",
	"nama": "KUJANG-9",
	"jenis": "PISTOL",
	"tier": "UMUM",
	"warna_tier": Color("39E58C"),
	"elemen": "",
	"damage": 22.0,
	"kapasitas_mag": 12,
	"peluru": 12,
	"cadangan": 72,
	"fire_rate": 0.21,
	"reload_dur": 1.25,
	"recoil_pitch": 0.032,
	"recoil_yaw": 0.011,
	"jarak": 75.0,
	"otomatis": false,
	"pelet": 1,
	"sebar_bidik": 0.004,
	"sebar_hip": 0.022,
}

# Status tempur
var membidik := false
var paksa_bidik := false
var faktor_bidik := 0.0
var bobot_siaga := 0.0
var bobot_angkat := 0.0
var sisa_siaga := 0.0
var sisa_pose_tembak := 0.0
var kecepatan_kurir := 0.0
var sedang_lompat := false
var cooldown_tembak := 0.0
var sedang_reload := false
var waktu_reload := 0.0
var fase_sfx_reload := 0
var tombol_tembak_lalu := false
var hitmarker_sisa := 0.0
var hitmarker_krit := false

# Recoil & crosshair bloom
var kick_senjata := 0.0
var bloom := 0.0
var recoil_cam_pitch := 0.0
var recoil_cam_yaw := 0.0
var sudut_aim_pitch := 0.0

# Dash
var sedang_dash := false
var sisa_dash := 0.0
var durasi_dash := 0.18
var cooldown_dash := 0.0
var cooldown_dash_maks := 1.1
var arah_dash := Vector3.ZERO
const LAJU_DASH := 10.6

# Visual senjata & efek pool
var lampiran_tangan: BoneAttachment3D
var pivot_senjata: Node3D
var model_pistol: Node3D
var model_smg: Node3D
var model_shotgun: Node3D
var mesh_slide: MeshInstance3D
var mesh_mag: MeshInstance3D
var mat_aksen_senjata: StandardMaterial3D
var ujung_laras: Marker3D
var flash_mesh: MeshInstance3D
var mat_flash_muzzle: StandardMaterial3D
var flash_lampu: OmniLight3D
var sisa_flash := 0.0

var pool_tracer: Array[Dictionary] = []
var idx_tracer := 0
var pool_impak: Array[Dictionary] = []
var idx_impak := 0
var lapisan_efek: Node3D

# Pemutar audio (senjata pemain 2D agar penuh & punchy; impak tetap 3D di titik kena)
var sfx_tembak: AudioStreamPlayer
var sfx_mekanis: AudioStreamPlayer
var sfx_dash: AudioStreamPlayer
var sfx_hit: AudioStreamPlayer
var sfx_impak: AudioStreamPlayer3D

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	kurir = get_parent() as CharacterBody3D
	siapkan_audio()
	siapkan_efek_pool()
	call_deferred("pasang_ke_skeleton")

func pasang_ke_skeleton() -> void:
	if kurir == null:
		return
	var target_root: Node = kurir.get("badan_aktif") as Node
	if target_root == null or not is_instance_valid(target_root):
		target_root = kurir.model
	skel = target_root.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null:
		return
	mesh_rok = null
	koreksi_rok = PackedInt32Array()
	lampiran_tangan = null
	pivot_senjata = null
	mesh_slide = null
	mesh_mag = null
	flash_mesh = null
	flash_lampu = null
	indeks_tulang.clear()
	for m in target_root.find_children("*", "MeshInstance3D", true, false):
		if m.mesh is ArrayMesh and m.mesh.get_blend_shape_count() >= 2:
			var kiri: int = m.find_blend_shape_by_name("RokLututL")
			var kanan: int = m.find_blend_shape_by_name("RokLututR")
			if kiri >= 0 and kanan >= 0:
				mesh_rok = m
				koreksi_rok = PackedInt32Array([kiri, kanan])
				break
	bangun_model_pistol()
	# IK tangan membaca hasil AnimationTree termasuk klip crouch. Attachment
	# mengikuti pose akhir sehingga senjata tetap menggenggam saat transisi.
	var pose := POSE_SENJATA.new()
	pose.name = "PoseSenjata"
	pose.sistem_tembak = self
	skel.add_child(pose)

func bangun_model_pistol() -> void:
	lampiran_tangan = BoneAttachment3D.new()
	lampiran_tangan.name = "LampiranSenjata"
	lampiran_tangan.bone_name = "mixamorig_RightHand"
	# Rig FBX memakai skala impor; ukuran senjata dan offset grip tetap meter.
	lampiran_tangan.set_disable_scale(true)
	skel.add_child(lampiran_tangan)
	pivot_senjata = Node3D.new()
	pivot_senjata.name = "PistolKujang9"
	pivot_senjata.visible = false
	lampiran_tangan.add_child(pivot_senjata)
	# Grip tetap dalam koordinat tangan, termasuk saat bobot IK/transisi berubah.
	# Mixamo RightHand: X atas, Y arah jari/laras, Z sisi telapak.
	pivot_senjata.transform = Transform3D(Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3(0.015, 0.068, 0.018))

	var mat_bodi := StandardMaterial3D.new()
	mat_bodi.albedo_color = Color("1b2230")
	mat_bodi.metallic = 0.72
	mat_bodi.roughness = 0.34

	var mat_grip := StandardMaterial3D.new()
	mat_grip.albedo_color = Color("11151d")
	mat_grip.metallic = 0.25
	mat_grip.roughness = 0.75

	mat_aksen_senjata = StandardMaterial3D.new()
	mat_aksen_senjata.albedo_color = Color("00e5ff")
	mat_aksen_senjata.emission_enabled = true
	mat_aksen_senjata.emission = Color("00e5ff")
	mat_aksen_senjata.emission_energy_multiplier = 2.4
	var mat_aksen := mat_aksen_senjata

	# --- 1. MODEL PISTOL (KUJANG-9) ---
	model_pistol = Node3D.new()
	model_pistol.name = "ModelPistol"
	pivot_senjata.add_child(model_pistol)

	var grip := MeshInstance3D.new()
	var mg := BoxMesh.new()
	mg.size = Vector3(0.030, 0.098, 0.044)
	grip.mesh = mg
	grip.material_override = mat_grip
	grip.position = Vector3(0.0, -0.028, -0.015)
	grip.rotation.x = 0.22
	grip.layers = 2 | 8
	model_pistol.add_child(grip)

	mesh_mag = MeshInstance3D.new()
	var mm := BoxMesh.new()
	mm.size = Vector3(0.022, 0.082, 0.034)
	mesh_mag.mesh = mm
	mesh_mag.material_override = mat_bodi
	mesh_mag.position = Vector3(0.0, -0.040, -0.018)
	mesh_mag.rotation.x = 0.22
	mesh_mag.layers = 2 | 8
	model_pistol.add_child(mesh_mag)

	var rangka := MeshInstance3D.new()
	var mr := BoxMesh.new()
	mr.size = Vector3(0.032, 0.028, 0.195)
	rangka.mesh = mr
	rangka.material_override = mat_bodi
	rangka.position = Vector3(0.0, 0.024, 0.052)
	rangka.layers = 2 | 8
	model_pistol.add_child(rangka)

	mesh_slide = MeshInstance3D.new()
	var ms := BoxMesh.new()
	ms.size = Vector3(0.034, 0.034, 0.215)
	mesh_slide.mesh = ms
	mesh_slide.material_override = mat_bodi
	mesh_slide.position = Vector3(0.0, 0.052, 0.050)
	mesh_slide.layers = 2 | 8
	model_pistol.add_child(mesh_slide)

	for s in [-1.0, 1.0]:
		var strip := MeshInstance3D.new()
		var mst := BoxMesh.new()
		mst.size = Vector3(0.004, 0.007, 0.145)
		strip.mesh = mst
		strip.material_override = mat_aksen
		strip.position = Vector3(s * 0.0175, 0.004, 0.015)
		strip.layers = 2 | 8
		mesh_slide.add_child(strip)

	var laras := MeshInstance3D.new()
	var ml := CylinderMesh.new()
	ml.top_radius = 0.009
	ml.bottom_radius = 0.009
	ml.height = 0.045
	laras.mesh = ml
	laras.material_override = mat_grip
	laras.position = Vector3(0.0, 0.049, 0.165)
	laras.rotation.x = PI * 0.5
	laras.layers = 2 | 8
	model_pistol.add_child(laras)

	# --- 2. MODEL SMG (SIKU-45): bodi kompak, magasin panjang vertikal, foregrip & holo-sight ---
	model_smg = Node3D.new()
	model_smg.name = "ModelSMG"
	model_smg.visible = false
	pivot_senjata.add_child(model_smg)
	for b_info in [
		[Vector3(0.032, 0.10, 0.044), mat_grip, Vector3(0.0, -0.028, -0.015), Vector3(0.20, 0.0, 0.0)],
		[Vector3(0.044, 0.068, 0.34), mat_bodi, Vector3(0.0, 0.046, 0.105), Vector3.ZERO],
		[Vector3(0.026, 0.155, 0.040), mat_grip, Vector3(0.0, -0.048, 0.145), Vector3(-0.14, 0.0, 0.0)],
		[Vector3(0.026, 0.085, 0.032), mat_grip, Vector3(0.0, -0.020, 0.235), Vector3(0.08, 0.0, 0.0)],
		[Vector3(0.030, 0.028, 0.075), mat_bodi, Vector3(0.0, 0.094, 0.085), Vector3.ZERO],
		[Vector3(0.048, 0.010, 0.22), mat_aksen, Vector3(0.0, 0.056, 0.125), Vector3.ZERO],
	]:
		var m_s := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = b_info[0]
		m_s.mesh = bx
		m_s.material_override = b_info[1]
		m_s.position = b_info[2]
		m_s.rotation = b_info[3]
		m_s.layers = 2 | 8
		model_smg.add_child(m_s)
	var laras_smg := MeshInstance3D.new()
	var cl_smg := CylinderMesh.new()
	cl_smg.top_radius = 0.012
	cl_smg.bottom_radius = 0.012
	cl_smg.height = 0.09
	laras_smg.mesh = cl_smg
	laras_smg.material_override = mat_grip
	laras_smg.position = Vector3(0.0, 0.048, 0.31)
	laras_smg.rotation.x = PI * 0.5
	laras_smg.layers = 2 | 8
	model_smg.add_child(laras_smg)

	# --- 3. MODEL SHOTGUN (SG-12 BRAGA): popor belakang, receiver tebal, pompa bawah, laras kembar panjang ---
	model_shotgun = Node3D.new()
	model_shotgun.name = "ModelShotgun"
	model_shotgun.visible = false
	pivot_senjata.add_child(model_shotgun)
	for b_info in [
		[Vector3(0.034, 0.10, 0.046), mat_grip, Vector3(0.0, -0.028, -0.015), Vector3(0.24, 0.0, 0.0)],
		[Vector3(0.038, 0.085, 0.22), mat_grip, Vector3(0.0, 0.012, -0.145), Vector3(-0.08, 0.0, 0.0)],
		[Vector3(0.052, 0.072, 0.28), mat_bodi, Vector3(0.0, 0.048, 0.095), Vector3.ZERO],
		[Vector3(0.056, 0.044, 0.17), mat_grip, Vector3(0.0, 0.018, 0.335), Vector3.ZERO],
		[Vector3(0.056, 0.012, 0.24), mat_aksen, Vector3(0.0, 0.054, 0.135), Vector3.ZERO],
	]:
		var m_sg := MeshInstance3D.new()
		var bx2 := BoxMesh.new()
		bx2.size = b_info[0]
		m_sg.mesh = bx2
		m_sg.material_override = b_info[1]
		m_sg.position = b_info[2]
		m_sg.rotation = b_info[3]
		m_sg.layers = 2 | 8
		model_shotgun.add_child(m_sg)
	for y_laras in [0.064, 0.028]:
		var l_sg := MeshInstance3D.new()
		var c_sg := CylinderMesh.new()
		c_sg.top_radius = 0.015 if y_laras > 0.05 else 0.013
		c_sg.bottom_radius = c_sg.top_radius
		c_sg.height = 0.38
		l_sg.mesh = c_sg
		l_sg.material_override = mat_bodi if y_laras > 0.05 else mat_grip
		l_sg.position = Vector3(0.0, y_laras, 0.41)
		l_sg.rotation.x = PI * 0.5
		l_sg.layers = 2 | 8
		model_shotgun.add_child(l_sg)

	ujung_laras = Marker3D.new()
	ujung_laras.name = "UjungLaras"
	ujung_laras.position = Vector3(0.0, 0.050, 0.195)
	pivot_senjata.add_child(ujung_laras)

	# Muzzle flash bintang 3 bidang bersilang (additive emissive + kilat cahaya)
	flash_mesh = MeshInstance3D.new()
	var mf := BoxMesh.new()
	mf.size = Vector3(0.11, 0.035, 0.22)
	flash_mesh.mesh = mf
	mat_flash_muzzle = StandardMaterial3D.new()
	mat_flash_muzzle.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_flash_muzzle.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat_flash_muzzle.albedo_color = Color("99f6ff")
	mat_flash_muzzle.emission_enabled = true
	mat_flash_muzzle.emission = Color("66f0ff")
	mat_flash_muzzle.emission_energy_multiplier = 8.5
	mat_flash_muzzle.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash_mesh.material_override = mat_flash_muzzle
	flash_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash_mesh.position = Vector3(0.0, 0.0, 0.08)
	flash_mesh.visible = false
	for sudut in [60.0, 120.0]:
		var sayap := MeshInstance3D.new()
		sayap.mesh = mf
		sayap.material_override = mat_flash_muzzle
		sayap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sayap.rotation.z = deg_to_rad(sudut)
		flash_mesh.add_child(sayap)
	ujung_laras.add_child(flash_mesh)

	flash_lampu = OmniLight3D.new()
	flash_lampu.light_color = Color("6ceeff")
	flash_lampu.light_energy = 0.0
	flash_lampu.omni_range = 5.5
	flash_lampu.shadow_enabled = false
	flash_lampu.visible = false
	ujung_laras.add_child(flash_lampu)

func siapkan_efek_pool() -> void:
	lapisan_efek = Node3D.new()
	lapisan_efek.name = "EfekTembakPool"
	lapisan_efek.top_level = true
	add_child(lapisan_efek)

	var mat_tracer := StandardMaterial3D.new()
	mat_tracer.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_tracer.albedo_color = Color("7bf6ff")
	mat_tracer.emission_enabled = true
	mat_tracer.emission = Color("5ef2ff")
	mat_tracer.emission_energy_multiplier = 4.5
	mat_tracer.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	for i in JUMLAH_TRACER:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.014, 0.014, 1.0)
		m.mesh = bm
		m.material_override = mat_tracer.duplicate()
		m.visible = false
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lapisan_efek.add_child(m)
		pool_tracer.append({"node": m, "sisa": 0.0, "dur": 0.065})

	var mat_impak := StandardMaterial3D.new()
	mat_impak.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_impak.albedo_color = Color("ffd166")
	mat_impak.emission_enabled = true
	mat_impak.emission = Color("ff9e42")
	mat_impak.emission_energy_multiplier = 5.0
	mat_impak.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	for i in JUMLAH_IMPAK:
		var p := Node3D.new()
		p.visible = false
		var bilah: Array[MeshInstance3D] = []
		for j in 4:
			var sp := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(0.016, 0.016, 0.14)
			sp.mesh = b
			sp.material_override = mat_impak.duplicate()
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			p.add_child(sp)
			bilah.append(sp)
		lapisan_efek.add_child(p)
		pool_impak.append({"node": p, "bilah": bilah, "sisa": 0.0, "dur": 0.18})

func siapkan_audio() -> void:
	if cache_sfx.is_empty():
		for kunci in JALUR_SFX:
			var aliran := load(JALUR_SFX[kunci]) as AudioStream
			if aliran != null:
				cache_sfx[kunci] = aliran

	sfx_tembak = _buat_pemutar_2d("SfxTembak", -1.5)
	sfx_mekanis = _buat_pemutar_2d("SfxMekanis", -3.0)
	sfx_dash = _buat_pemutar_2d("SfxDash", -5.0)
	sfx_hit = _buat_pemutar_2d("SfxHitmarker", -4.5)
	sfx_impak = _buat_pemutar_3d("SfxImpak", -5.5)
	sfx_impak.top_level = true

func _buat_pemutar_2d(nama: String, vol_db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = nama
	p.volume_db = vol_db
	add_child(p)
	return p

func _buat_pemutar_3d(nama: String, vol_db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.name = nama
	p.volume_db = vol_db
	p.unit_size = 7.0
	p.max_distance = 40.0
	add_child(p)
	return p

func pasang_senjata(data: Dictionary) -> void:
	var salin := data.duplicate(true)
	if salin.has("warna_hex"):
		salin["warna_tier"] = Color(str(salin["warna_hex"]))
	elif not salin.has("warna_tier"):
		salin["warna_tier"] = Color("39E58C")
	senjata_aktif = salin
	sedang_reload = false
	waktu_reload = 0.0
	var jenis := str(senjata_aktif.get("jenis", "PISTOL"))
	if model_pistol != null:
		model_pistol.visible = jenis == "PISTOL"
	if model_smg != null:
		model_smg.visible = jenis == "SMG"
	if model_shotgun != null:
		model_shotgun.visible = jenis == "SHOTGUN"
	if ujung_laras != null:
		ujung_laras.position = Vector3(0.0, 0.062, 0.62) if jenis == "SHOTGUN" else (Vector3(0.0, 0.048, 0.37) if jenis == "SMG" else Vector3(0.0, 0.050, 0.195))
	if mat_aksen_senjata != null:
		var col: Color = senjata_aktif["warna_tier"]
		mat_aksen_senjata.albedo_color = col
		mat_aksen_senjata.emission = col
	status_berubah.emit()

func aktifkan_siaga() -> void:
	sisa_siaga = WAKTU_SIAGA

func minta_reload() -> bool:
	if sedang_reload or (kurir != null and bool(kurir.get("sedang_mengemudi"))):
		return false
	var peluru := int(senjata_aktif["peluru"])
	var kap := int(senjata_aktif["kapasitas_mag"])
	var cad := int(senjata_aktif["cadangan"])
	if peluru >= kap or cad <= 0:
		return false
	sedang_reload = true
	waktu_reload = 0.0
	fase_sfx_reload = 0
	sisa_siaga = maxf(sisa_siaga, float(senjata_aktif["reload_dur"]) + 1.5)
	status_berubah.emit()
	return true

func minta_dash(arah_input: Vector3) -> bool:
	if sedang_dash or cooldown_dash > 0.0:
		return false
	if kurir == null or bool(kurir.get("sedang_mengemudi")):
		return false
	if bool(kurir.get("mengendap")):
		return false
	var arah := arah_input
	arah.y = 0.0
	if arah.length_squared() < 0.01:
		# Jika diam, dash mundur singkat dari arah pandang kamera.
		arah = (kurir.rig.global_basis.z if kurir.rig != null else Vector3.BACK)
		arah.y = 0.0
	arah_dash = arah.normalized()
	sedang_dash = true
	sisa_dash = durasi_dash
	cooldown_dash = cooldown_dash_maks
	bloom = minf(1.0, bloom + 0.35)
	if sfx_dash != null:
		sfx_dash.stream = cache_sfx["dash"]
		sfx_dash.pitch_scale = randf_range(0.95, 1.07)
		sfx_dash.play()
	status_berubah.emit()
	return true

func coba_tembak() -> bool:
	if kurir == null or bool(kurir.get("sedang_mengemudi")):
		return false
	if sedang_reload or cooldown_tembak > 0.0:
		return false
	aktifkan_siaga()
	var peluru := int(senjata_aktif["peluru"])
	if peluru <= 0:
		cooldown_tembak = 0.25
		if sfx_mekanis != null:
			sfx_mekanis.stream = cache_sfx["kosong"]
			sfx_mekanis.pitch_scale = randf_range(0.96, 1.04)
			sfx_mekanis.play()
		if int(senjata_aktif["cadangan"]) > 0:
			minta_reload()
		return false

	senjata_aktif["peluru"] = peluru - 1
	cooldown_tembak = float(senjata_aktif["fire_rate"])
	sisa_pose_tembak = 0.55
	kick_senjata = 1.0
	bloom = minf(1.0, bloom + (0.28 if membidik else 0.45))

	var pitch_k := float(senjata_aktif["recoil_pitch"]) * (0.72 if membidik else 1.0)
	var yaw_k := randf_range(-1.0, 1.0) * float(senjata_aktif["recoil_yaw"])
	recoil_cam_pitch += pitch_k
	recoil_cam_yaw += yaw_k
	if kurir.arm != null:
		kurir.arm.rotation.x = clampf(kurir.arm.rotation.x + pitch_k, -0.95, 0.39)
	if kurir.rig != null:
		kurir.rig.rotation.y += yaw_k

	# Efek muzzle flash + asap laras + kilat cahaya
	sisa_flash = 0.065
	var elem := str(senjata_aktif.get("elemen", "NORMAL"))
	var warna_kilat := Color("5ef2ff") if elem == "EMP" else (Color("ff6a2b") if elem == "API" else Color("ffd17a"))
	if mat_flash_muzzle != null:
		mat_flash_muzzle.albedo_color = warna_kilat.lightened(0.25)
		mat_flash_muzzle.emission = warna_kilat
	if flash_mesh != null:
		flash_mesh.visible = true
		flash_mesh.rotation.z = randf_range(0.0, TAU)
		flash_mesh.scale = Vector3.ONE * randf_range(0.9, 1.35)
	if flash_lampu != null:
		flash_lampu.light_color = warna_kilat
		flash_lampu.visible = true
		flash_lampu.light_energy = 5.4
	if ujung_laras != null:
		VFX.asap_laras(self, ujung_laras.global_position, ujung_laras.global_basis.z)

	# Suara tembak sesuai jenis senjata
	if sfx_tembak != null:
		var jenis := str(senjata_aktif.get("jenis", "PISTOL"))
		var kunci_sfx := "tembak_shotgun" if jenis == "SHOTGUN" else ("tembak_smg" if jenis == "SMG" else "tembak")
		if not cache_sfx.has(kunci_sfx):
			kunci_sfx = "tembak"
		sfx_tembak.stream = cache_sfx[kunci_sfx]
		sfx_tembak.pitch_scale = randf_range(0.94, 1.06)
		sfx_tembak.play()

	# Raycast akurat dari tengah layar lalu dari laras
	for penjaga in get_tree().get_nodes_in_group("penjaga_neon"):
		penjaga.call("dengar_tembakan", kurir.global_position)
	lakukan_raycast_tembakan()
	status_berubah.emit()
	return true

func lakukan_raycast_tembakan() -> void:
	if kurir == null:
		return
	var cam := kurir.get("cam") as Camera3D
	if cam == null:
		return
	var ruang := get_world_3d().direct_space_state
	if ruang == null:
		return
	var jarak := float(senjata_aktif["jarak"])
	var vp := get_viewport().get_visible_rect().size
	var tengah := vp * 0.5
	var asal_cam: Vector3 = cam.project_ray_origin(tengah)
	var arah_cam_dasar: Vector3 = cam.project_ray_normal(tengah)
	var sebar := float(senjata_aktif.get("sebar_bidik", 0.004)) if membidik else float(senjata_aktif.get("sebar_hip", 0.022))
	var pelet := maxi(1, int(senjata_aktif.get("pelet", 1)))
	var elemen := str(senjata_aktif.get("elemen", ""))
	var bonus_crit := 0.0
	var rpg: Node = kurir.get("data_rpg") as Node
	if rpg != null and rpg.has_method("bonus_crit"):
		bonus_crit = float(rpg.call("bonus_crit"))

	for _p in pelet:
		var arah_cam := (arah_cam_dasar + Vector3(randf_range(-sebar, sebar), randf_range(-sebar, sebar), randf_range(-sebar * 0.5, sebar * 0.5))).normalized()
		var q_cam := PhysicsRayQueryParameters3D.create(asal_cam, asal_cam + arah_cam * jarak)
		q_cam.exclude = [kurir.get_rid()]
		var hit_cam := ruang.intersect_ray(q_cam)
		var target_titik: Vector3 = hit_cam["position"] if not hit_cam.is_empty() else (asal_cam + arah_cam * jarak)

		var asal_laras := ujung_laras.global_position if (ujung_laras != null and ujung_laras.is_inside_tree()) else (kurir.global_position + Vector3(0.0, 1.38, 0.0))
		var arah_laras := (target_titik - asal_laras).normalized()
		var q_laras := PhysicsRayQueryParameters3D.create(asal_laras, asal_laras + arah_laras * minf(jarak, asal_laras.distance_to(target_titik) + 0.35))
		q_laras.exclude = [kurir.get_rid()]
		var hit := ruang.intersect_ray(q_laras)

		var titik_akhir := target_titik
		var normal := Vector3.UP
		var kena := false
		var sasaran: Object = null
		if not hit.is_empty():
			titik_akhir = hit["position"]
			normal = hit["normal"]
			kena = true
			sasaran = hit["collider"]
			munculkan_impak(titik_akhir, normal, elemen)
			if _p == 0 and sfx_impak != null:
				sfx_impak.global_position = titik_akhir
				sfx_impak.stream = cache_sfx["impak"]
				sfx_impak.pitch_scale = randf_range(0.88, 1.15)
				sfx_impak.play()
			if sasaran != null and sasaran.has_method("terima_tembakan"):
				if sasaran.is_in_group("musuh_cyber"):
					sasaran.call("terima_tembakan", float(senjata_aktif["damage"]), titik_akhir, normal, arah_laras, elemen, bonus_crit)
				else:
					sasaran.call("terima_tembakan", float(senjata_aktif["damage"]), titik_akhir, normal, arah_laras)
					picu_hitmarker(false)
			elif sasaran != null and sasaran.has_method("terima_hentakan_ringan"):
				sasaran.call("terima_hentakan_ringan", 0.22)
				picu_hitmarker(false)

		munculkan_tracer(asal_laras, titik_akhir)
		if _p == 0:
			tembakan_dilepas.emit(titik_akhir, normal, kena, sasaran)

func picu_hitmarker(kritis := false) -> void:
	hitmarker_sisa = 0.22 if kritis else 0.16
	hitmarker_krit = kritis
	if sfx_hit != null and cache_sfx.has("kosong"):
		sfx_hit.stream = cache_sfx["kosong"]
		sfx_hit.pitch_scale = 2.25 if kritis else 1.55
		sfx_hit.play()

func munculkan_tracer(asal: Vector3, tujuan: Vector3) -> void:
	var item := pool_tracer[idx_tracer]
	idx_tracer = (idx_tracer + 1) % pool_tracer.size()
	var m := item["node"] as MeshInstance3D
	var panjang := asal.distance_to(tujuan)
	if panjang < 0.08:
		return
	var tengah := (asal + tujuan) * 0.5
	m.global_position = tengah
	var arah := (tujuan - asal).normalized()
	var atas := Vector3.UP if absf(arah.y) < 0.95 else Vector3.RIGHT
	m.look_at(tujuan, atas)
	m.scale = Vector3(1.0, 1.0, minf(panjang, 28.0))
	m.visible = true
	var mat := m.material_override as StandardMaterial3D
	if mat != null:
		mat.albedo_color.a = 0.92
	item["sisa"] = float(item["dur"])

func munculkan_impak(titik: Vector3, normal: Vector3, elemen := "") -> void:
	VFX.percik(self, titik, normal, elemen)
	var item := pool_impak[idx_impak]
	idx_impak = (idx_impak + 1) % pool_impak.size()
	var p := item["node"] as Node3D
	p.global_position = titik + normal * 0.02
	var atas := Vector3.UP if absf(normal.y) < 0.95 else Vector3.RIGHT
	p.look_at(titik + normal * 1.0, atas)
	p.visible = true
	var bilah: Array = item["bilah"]
	for i in bilah.size():
		var sp := bilah[i] as MeshInstance3D
		var a := float(i) * (TAU / float(bilah.size())) + randf_range(-0.35, 0.35)
		sp.position = Vector3(cos(a) * 0.05, sin(a) * 0.05, -0.04)
		sp.rotation = Vector3(randf_range(-0.4, 0.4), randf_range(-0.4, 0.4), a)
		sp.scale = Vector3.ONE
	item["sisa"] = float(item["dur"])

func perbarui_fisika(dt: float, bidik_input: bool, tembak_input: bool, kecepatan_gerak: float, lompat_aktif := false) -> void:
	if kurir == null or bool(kurir.get("sedang_mengemudi")):
		membidik = false
		sedang_dash = false
		sedang_reload = false
		sisa_siaga = 0.0
		sisa_pose_tembak = 0.0
		faktor_bidik = lerpf(faktor_bidik, 0.0, minf(dt * 12.0, 1.0))
		bobot_siaga = lerpf(bobot_siaga, 0.0, minf(dt * 12.0, 1.0))
		bobot_angkat = lerpf(bobot_angkat, 0.0, minf(dt * 12.0, 1.0))
		if pivot_senjata != null:
			pivot_senjata.visible = false
		return

	kecepatan_kurir = kecepatan_gerak
	sedang_lompat = lompat_aktif
	membidik = bidik_input
	if membidik:
		aktifkan_siaga()
	if sisa_siaga > 0.0 and not membidik and not sedang_reload:
		sisa_siaga = maxf(0.0, sisa_siaga - dt)
	if sisa_pose_tembak > 0.0:
		sisa_pose_tembak = maxf(0.0, sisa_pose_tembak - dt)

	faktor_bidik = lerpf(faktor_bidik, 1.0 if membidik else 0.0, minf(dt * 14.0, 1.0))
	var target_siaga := 1.0 if (membidik or sedang_reload or sisa_siaga > 0.0) else 0.0
	bobot_siaga = lerpf(bobot_siaga, target_siaga, minf(dt * 11.0, 1.0))
	var perlu_angkat := membidik or sedang_reload or sisa_pose_tembak > 0.0
	bobot_angkat = lerpf(bobot_angkat, 1.0 if perlu_angkat else 0.0, minf(dt * 13.0, 1.0))

	if cooldown_tembak > 0.0:
		cooldown_tembak = maxf(0.0, cooldown_tembak - dt)
	if cooldown_dash > 0.0:
		cooldown_dash = maxf(0.0, cooldown_dash - dt)
	if hitmarker_sisa > 0.0:
		hitmarker_sisa = maxf(0.0, hitmarker_sisa - dt)

	if sedang_dash:
		sisa_dash -= dt
		if sisa_dash <= 0.0:
			sedang_dash = false
			sisa_dash = 0.0

	# Semi-otomatis atau full-auto (untuk SMG)
	var otomatis := bool(senjata_aktif.get("otomatis", false))
	if tembak_input and (otomatis or not tombol_tembak_lalu):
		coba_tembak()
	tombol_tembak_lalu = tembak_input

	# Reload bertahap dengan 3 isyarat audio
	if sedang_reload:
		waktu_reload += dt
		var dur := float(senjata_aktif["reload_dur"])
		var u := clampf(waktu_reload / dur, 0.0, 1.0)
		if u >= 0.14 and fase_sfx_reload == 0:
			fase_sfx_reload = 1
			_main_mekanis("mag_keluar", 0.96)
		elif u >= 0.56 and fase_sfx_reload == 1:
			fase_sfx_reload = 2
			_main_mekanis("mag_masuk", 1.02)
		elif u >= 0.80 and fase_sfx_reload == 2:
			fase_sfx_reload = 3
			_main_mekanis("kokang", 1.0)
		if u >= 1.0:
			var kap := int(senjata_aktif["kapasitas_mag"])
			var peluru := int(senjata_aktif["peluru"])
			var cad := int(senjata_aktif["cadangan"])
			var butuh := kap - peluru
			var isi := mini(butuh, cad)
			senjata_aktif["peluru"] = peluru + isi
			senjata_aktif["cadangan"] = cad - isi
			sedang_reload = false
			waktu_reload = 0.0
			status_berubah.emit()

	# Pemulihan recoil & bloom
	kick_senjata = lerpf(kick_senjata, 0.0, minf(dt * 18.0, 1.0))
	recoil_cam_pitch = lerpf(recoil_cam_pitch, 0.0, minf(dt * 10.0, 1.0))
	recoil_cam_yaw = lerpf(recoil_cam_yaw, 0.0, minf(dt * 10.0, 1.0))
	var dasar_bloom := clampf(kecepatan_gerak / 4.2, 0.0, 1.0) * (0.14 if membidik else 0.34)
	bloom = lerpf(bloom, dasar_bloom, minf(dt * 9.5, 1.0))

	if kurir.arm != null:
		sudut_aim_pitch = lerpf(sudut_aim_pitch, clampf(kurir.arm.rotation.x, -0.58, 0.42), minf(dt * 16.0, 1.0))

	perbarui_efek(dt)

func _main_mekanis(kunci: String, pitch: float) -> void:
	if sfx_mekanis != null and cache_sfx.has(kunci):
		sfx_mekanis.stream = cache_sfx[kunci]
		sfx_mekanis.pitch_scale = pitch + randf_range(-0.03, 0.03)
		sfx_mekanis.play()

func perbarui_efek(dt: float) -> void:
	if sisa_flash > 0.0:
		sisa_flash = maxf(0.0, sisa_flash - dt)
		if sisa_flash <= 0.0:
			if flash_mesh != null:
				flash_mesh.visible = false
			if flash_lampu != null:
				flash_lampu.visible = false
				flash_lampu.light_energy = 0.0
		elif flash_lampu != null:
			flash_lampu.light_energy = 5.4 * (sisa_flash / 0.065)
	if mesh_slide != null:
		mesh_slide.position.z = 0.050 - kick_senjata * 0.034
	if mesh_mag != null:
		var turun_mag := 0.0
		if sedang_reload:
			var u := clampf(waktu_reload / float(senjata_aktif["reload_dur"]), 0.0, 1.0)
			if u > 0.14 and u < 0.60:
				turun_mag = sin(clampf((u - 0.14) / 0.46, 0.0, 1.0) * PI) * 0.11
		mesh_mag.position.y = -0.040 - turun_mag

	for item in pool_tracer:
		var s := float(item["sisa"])
		if s > 0.0:
			s = maxf(0.0, s - dt)
			item["sisa"] = s
			var m := item["node"] as MeshInstance3D
			var mat := m.material_override as StandardMaterial3D
			if mat != null:
				mat.albedo_color.a = clampf(s / float(item["dur"]), 0.0, 1.0)
			if s <= 0.0:
				m.visible = false

	for item in pool_impak:
		var s := float(item["sisa"])
		if s > 0.0:
			s = maxf(0.0, s - dt)
			item["sisa"] = s
			var p := item["node"] as Node3D
			var rasio := 1.0 - (s / float(item["dur"]))
			for sp_item in item["bilah"]:
				var sp := sp_item as MeshInstance3D
				sp.scale = Vector3.ONE * maxf(0.05, 1.0 - rasio)
				sp.position += sp.position.normalized() * dt * 1.4
			if s <= 0.0:
				p.visible = false

func perbarui_koreksi_rok() -> void:
	if mesh_rok == null or skel == null:
		return
	var bobot := float(kurir.get("bobot_jongkok")) if not bool(kurir.get("sedang_mengemudi")) else 0.0
	if bobot <= 0.001:
		if bobot_rok_sebelum != Vector2.ZERO:
			for idx in koreksi_rok:
				mesh_rok.set_blend_shape_value(idx, 0.0)
			bobot_rok_sebelum = Vector2.ZERO
		return
	for i in 2:
		var sisi := "Left" if i == 0 else "Right"
		var paha := _idx("mixamorig_" + sisi + "UpLeg")
		var lutut := _idx("mixamorig_" + sisi + "Leg")
		var delta := skel.global_basis * (skel.get_bone_global_pose(lutut).origin - skel.get_bone_global_pose(paha).origin)
		var sudut := acos(clampf(delta.normalized().dot(Vector3.DOWN), -1.0, 1.0))
		var nilai := smoothstep(deg_to_rad(25.0), deg_to_rad(85.0), sudut) * bobot
		if absf(nilai - bobot_rok_sebelum[i]) > 0.0005:
			mesh_rok.set_blend_shape_value(koreksi_rok[i], nilai)
			bobot_rok_sebelum[i] = nilai

func _process(_dt: float) -> void:
	if Engine.is_editor_hint() or kurir == null:
		return
	if bool(kurir.get("sedang_mengemudi")):
		return
	if pivot_senjata != null:
		pivot_senjata.visible = bobot_siaga > 0.06 and kurir.model.visible

func _idx(nama: String) -> int:
	if not indeks_tulang.has(nama):
		indeks_tulang[nama] = skel.find_bone(nama)
	return int(indeks_tulang[nama])

func _tambah_rot_tulang(nama: String, euler: Vector3, w: float) -> void:
	var idx := _idx(nama)
	if idx < 0:
		return
	var asal := skel.get_bone_pose_rotation(idx)
	var target := asal * Quaternion.from_euler(euler)
	skel.set_bone_pose_rotation(idx, asal.slerp(target, w))

func _slerp_rest(nama: String, euler_tambahan: Vector3, bobot: float) -> void:
	var idx := _idx(nama)
	if idx < 0 or bobot <= 0.001:
		return
	var q_rest := skel.get_bone_rest(idx).basis.get_rotation_quaternion() * Quaternion.from_euler(euler_tambahan)
	var q_asal := skel.get_bone_pose_rotation(idx)
	skel.set_bone_pose_rotation(idx, q_asal.slerp(q_rest, clampf(bobot, 0.0, 1.0)))

func _ratakan_tulang_dunia(nama: String, kanan_dunia: Vector3, pitch_rad: float, yaw_rad: float, bobot: float) -> void:
	var idx := _idx(nama)
	if idx < 0 or bobot <= 0.001:
		return
	var b_rest_dunia := (skel.global_basis * skel.get_bone_global_rest(idx).basis).orthonormalized()
	var rot_dunia := Basis(Vector3.UP, yaw_rad) * Basis(kanan_dunia, pitch_rad)
	var b_target_dunia := (rot_dunia * b_rest_dunia).orthonormalized()
	var par := skel.get_bone_parent(idx)
	var g_par := skel.get_bone_global_pose(par).basis if par >= 0 else Basis.IDENTITY
	var b_skel_target := (skel.global_basis.inverse() * b_target_dunia).orthonormalized()
	var b_lokal := (g_par.inverse() * b_skel_target).orthonormalized()
	var q_asal := skel.get_bone_pose_rotation(idx)
	skel.set_bone_pose_rotation(idx, q_asal.slerp(b_lokal.get_rotation_quaternion(), clampf(bobot, 0.0, 1.0)))
	skel.force_update_bone_child_transform(idx)

func perbarui_stabilisasi_jongkok() -> void:
	if skel == null or not is_instance_valid(kurir):
		return
	var mdl := kurir.get("model") as Node3D
	if mdl == null:
		return
	var jgk := clampf(float(kurir.get("bobot_jongkok")), 0.0, 1.0)
	if jgk <= 0.01:
		return
	var kanan: Vector3 = mdl.global_basis.x
	_ratakan_tulang_dunia("mixamorig_Spine2", kanan, -0.22, 0.0, jgk * 0.45)
	_ratakan_tulang_dunia("mixamorig_Neck", kanan, -0.06, 0.0, jgk * 0.70)
	_ratakan_tulang_dunia("mixamorig_Head", kanan, 0.0, 0.0, jgk * 0.88)

func _ik_lengan(nama_arm: String, nama_fore: String, nama_hand: String, target_global: Vector3, bobot: float, kutub_lokal: Vector3) -> void:
	var arm_idx := _idx(nama_arm)
	var fore_idx := _idx(nama_fore)
	var hand_idx := _idx(nama_hand)
	if arm_idx < 0 or fore_idx < 0 or hand_idx < 0:
		return

	var tgt := skel.to_local(target_global)
	var g_sh := skel.get_bone_global_pose(arm_idx)
	var g_el := skel.get_bone_global_pose(fore_idx)
	var g_ha := skel.get_bone_global_pose(hand_idx)
	var p_sh := g_sh.origin
	var p_el := g_el.origin
	var p_ha := g_ha.origin

	var l1 := p_sh.distance_to(p_el)
	var l2 := p_el.distance_to(p_ha)
	if l1 < 0.01 or l2 < 0.01:
		return

	var d := tgt - p_sh
	var dist := clampf(d.length(), maxf(0.05, absf(l1 - l2) + 0.01), (l1 + l2) * 0.992)
	var dir_d := d.normalized() if d.length_squared() > 0.0001 else Vector3.FORWARD

	var ortho := kutub_lokal - dir_d * kutub_lokal.dot(dir_d)
	if ortho.length_squared() < 0.0001:
		ortho = Vector3.DOWN.cross(dir_d)
	ortho = ortho.normalized()

	var cos_a := clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0)
	var sin_a := sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	var p_el_target := p_sh + dir_d * (l1 * cos_a) + ortho * (l1 * sin_a)

	var v1 := (p_el - p_sh).normalized()
	var v2 := (p_el_target - p_sh).normalized()
	var q_arm_delta := Quaternion(v1, v2)
	var par_arm := skel.get_bone_parent(arm_idx)
	var g_par_arm := skel.get_bone_global_pose(par_arm) if par_arm >= 0 else Transform3D.IDENTITY
	var b_arm_lokal := (g_par_arm.basis.inverse() * Basis(q_arm_delta) * g_sh.basis).orthonormalized()
	var q_arm_asal := skel.get_bone_pose_rotation(arm_idx)
	skel.set_bone_pose_rotation(arm_idx, q_arm_asal.slerp(b_arm_lokal.get_rotation_quaternion(), bobot))
	skel.force_update_bone_child_transform(arm_idx)

	var g_el2 := skel.get_bone_global_pose(fore_idx)
	var g_ha2 := skel.get_bone_global_pose(hand_idx)
	var vf1 := (g_ha2.origin - g_el2.origin).normalized()
	var vf2 := (tgt - g_el2.origin).normalized()
	var q_fore_delta := Quaternion(vf1, vf2)
	var g_arm2 := skel.get_bone_global_pose(arm_idx)
	var b_fore_lokal := (g_arm2.basis.inverse() * Basis(q_fore_delta) * g_el2.basis).orthonormalized()
	var q_fore_asal := skel.get_bone_pose_rotation(fore_idx)
	skel.set_bone_pose_rotation(fore_idx, q_fore_asal.slerp(b_fore_lokal.get_rotation_quaternion(), bobot))
	skel.force_update_bone_child_transform(fore_idx)

func terapkan_pose_tembak(w: float) -> void:
	var mdl := kurir.get("model") as Node3D
	if mdl == null:
		return

	# Pose badan atas hanya dikunci saat membidik/menembak/reload (bobot_angkat).
	# Saat berjalan, lari, atau lompat tanpa membidik, tulang punggung dan lengan kiri
	# tetap bebas mengikuti animasi Mixamo alami.
	var jgk := clampf(float(kurir.get("bobot_jongkok")), 0.0, 1.0)
	var w_angkat := bobot_angkat * w
	var lari_atau_lompat := (kecepatan_kurir > 2.5 or sedang_lompat) and not membidik and not sedang_reload
	var w_torso := w_angkat * (0.25 if lari_atau_lompat else 1.0)

	var maju: Vector3 = -mdl.global_basis.z
	var kanan: Vector3 = mdl.global_basis.x
	var atas := Vector3.UP
	var arah_bidik: Vector3 = (maju * cos(sudut_aim_pitch) + atas * sin(sudut_aim_pitch)).normalized()
	var arah_rendah: Vector3 = (maju * 0.86 - atas * 0.34 + kanan * 0.08).normalized()
	var arah_aktif: Vector3 = arah_rendah.slerp(arah_bidik, w_angkat).normalized()

	if w_torso > 0.01:
		var w_rata := w_torso * maxf(jgk * 0.92, maxf(faktor_bidik * 0.65, 0.35))
		var condong_jgk := -0.14 * jgk
		_ratakan_tulang_dunia("mixamorig_Spine", kanan, condong_jgk + sudut_aim_pitch * 0.25, -0.06 * faktor_bidik, w_rata)
		_ratakan_tulang_dunia("mixamorig_Spine1", kanan, condong_jgk * 0.8 + sudut_aim_pitch * 0.45 + kick_senjata * 0.05, -0.08 * faktor_bidik, w_rata)
		_ratakan_tulang_dunia("mixamorig_Spine2", kanan, condong_jgk * 0.5 + sudut_aim_pitch * 0.60 + kick_senjata * 0.06, -0.08 * faktor_bidik, w_rata)
		_ratakan_tulang_dunia("mixamorig_Neck", kanan, sudut_aim_pitch * 0.65, 0.0, maxf(w_rata, w_torso * 0.70))
		_ratakan_tulang_dunia("mixamorig_Head", kanan, sudut_aim_pitch * 0.80, 0.0, maxf(w_rata, w_torso * 0.90))

	var w_klav := w_angkat * maxf(jgk * 0.90, faktor_bidik * 0.75)
	if w_klav > 0.01:
		_slerp_rest("mixamorig_RightShoulder", Vector3.ZERO, w_klav)
		_slerp_rest("mixamorig_LeftShoulder", Vector3.ZERO, w_klav)
		var idx_sp2 := _idx("mixamorig_Spine2")
		if idx_sp2 >= 0:
			skel.force_update_bone_child_transform(idx_sp2)

	var fase_rel := 0.0
	if sedang_reload:
		fase_rel = clampf(waktu_reload / float(senjata_aktif["reload_dur"]), 0.0, 1.0)
	var angkat_rel := sin(fase_rel * PI) if sedang_reload else 0.0

	# Jangkar ke posisi aktual tulang dada (Spine2/Spine1) sebagai fallback,
	# lalu jangkar utama ke bahu kanan aktual (mixamorig_RightArm) sesudah klavikula stabil.
	var idx_dada := _idx("mixamorig_Spine2")
	if idx_dada < 0:
		idx_dada = _idx("mixamorig_Spine1")
	var pusat_dada := skel.to_global(skel.get_bone_global_pose(idx_dada).origin) if idx_dada >= 0 else (kurir.global_position + atas * 1.18)
	var idx_bahu_r := _idx("mixamorig_RightArm")
	var p_bahu_r := skel.to_global(skel.get_bone_global_pose(idx_bahu_r).origin) if idx_bahu_r >= 0 else (pusat_dada + kanan * 0.18)

	# Target tangan kanan:
	# - Saat bidik: siku sedikit ditekuk alami di depan bahu/dada kanan (tidak melintir).
	# - Saat low-ready (jalan/lari/lompat): dibawa santai di samping kanan-bawah.
	var adalah_male := int(kurir.get("jenis_karakter")) == 1
	var jangkau := 0.44 if adalah_male else 0.39
	var masuk_kiri := lerpf(0.03, 0.075, faktor_bidik)
	var pos_bidik: Vector3 = p_bahu_r + arah_bidik * (jangkau - kick_senjata * 0.045 - angkat_rel * 0.08) - kanan * masuk_kiri - atas * (0.04 - kick_senjata * 0.035 + angkat_rel * 0.03)
	var ayun_lari := sin(float(kurir.get("fase_ayun"))) * (0.032 if kecepatan_kurir > 2.5 else 0.014)
	var pos_rendah: Vector3 = p_bahu_r + kanan * 0.05 + maju * (0.24 if adalah_male else 0.20) - atas * (0.22 if lari_atau_lompat else 0.18) + atas * ayun_lari * 0.25
	var target_kanan: Vector3 = pos_rendah.lerp(pos_bidik, w_angkat)

	var w_lengan_kanan := w * (0.68 if lari_atau_lompat else 1.0)
	var kutub_r: Vector3 = (skel.global_basis.inverse() * (kanan * 0.65 - atas * 0.95 + maju * 0.10)).normalized()
	_ik_lengan("mixamorig_RightArm", "mixamorig_RightForeArm", "mixamorig_RightHand", target_kanan, w_lengan_kanan, kutub_r)

	# Orientasi pergelangan tangan kanan (Mixamo RightHand: +X ibu jari, +Y ujung jari, +Z telapak).
	# Agar menggenggam gagang vertikal secara alami: +X = atas, +Y = arah_laras, +Z = kiri/dalam.
	var r_hand := _idx("mixamorig_RightHand")
	var arah_laras: Vector3 = (arah_aktif + atas * (kick_senjata * 0.22 + angkat_rel * 0.16) - kanan * (angkat_rel * 0.28)).normalized()
	var sumbu_kiri: Vector3 = atas.cross(arah_laras).normalized()
	if sumbu_kiri.length_squared() < 0.01:
		sumbu_kiri = -kanan
	var sumbu_atas: Vector3 = arah_laras.cross(sumbu_kiri).normalized()
	if r_hand >= 0:
		var basis_tangan_r := Basis(sumbu_atas, arah_laras, sumbu_kiri).orthonormalized()
		var basis_skel := (skel.global_basis.inverse() * basis_tangan_r).orthonormalized()
		var induk := skel.get_bone_parent(r_hand)
		var lokal := skel.get_bone_global_pose(induk).basis.inverse() * basis_skel
		var q_asal := skel.get_bone_pose_rotation(r_hand)
		skel.set_bone_pose_rotation(r_hand, q_asal.slerp(lokal.get_rotation_quaternion(), w_lengan_kanan))
		# Tekuk jari menggenggam gagang (telunjuk di pelatuk lebih sedikit menekuk).
		_tambah_rot_tulang("mixamorig_RightHandIndex1", Vector3(0.45, 0.0, 0.0), w_lengan_kanan)
		_tambah_rot_tulang("mixamorig_RightHandIndex2", Vector3(0.55, 0.0, 0.0), w_lengan_kanan)
		for jari in ["mixamorig_RightHandMiddle", "mixamorig_RightHandRing", "mixamorig_RightHandPinky"]:
			_tambah_rot_tulang(jari + "1", Vector3(1.15, 0.0, 0.0), w_lengan_kanan)
			_tambah_rot_tulang(jari + "2", Vector3(1.05, 0.0, 0.0), w_lengan_kanan)
		_tambah_rot_tulang("mixamorig_RightHandThumb1", Vector3(0.35, 0.0, -0.45), w_lengan_kanan)
		skel.force_update_bone_child_transform(r_hand)

	# Tangan kiri: menopang grip saat membidik/menembak, atau meraih magasin saat reload.
	# Saat jalan/lari/crouch biasa tanpa membidik, lengan kiri berayun alami.
	var bobot_kiri := maxf(faktor_bidik, 1.0 if sedang_reload else 0.0) * w
	bobot_kiri = maxf(bobot_kiri, w_angkat * jgk)
	if bobot_kiri > 0.02:
		var target_kiri: Vector3 = target_kanan + sumbu_kiri * 0.014 - sumbu_atas * 0.020 - arah_laras * 0.038
		if sedang_reload:
			var turun_tangan := sin(clampf((fase_rel - 0.12) / 0.48, 0.0, 1.0) * PI) if (fase_rel > 0.12 and fase_rel < 0.60) else 0.0
			target_kiri = target_kanan + sumbu_kiri * 0.02 - sumbu_atas * (0.065 + turun_tangan * 0.22) + arah_laras * 0.015
		var kutub_l: Vector3 = (skel.global_basis.inverse() * (-kanan * 0.65 - atas * 0.95 + maju * 0.10)).normalized()
		_ik_lengan("mixamorig_LeftArm", "mixamorig_LeftForeArm", "mixamorig_LeftHand", target_kiri, bobot_kiri, kutub_l)
		var l_hand := _idx("mixamorig_LeftHand")
		if l_hand >= 0:
			# Mixamo LeftHand (cermin RightHand): +X bawah, +Y jari maju-kanan, +Z telapak menghadap kanan/dalam.
			var arah_l := (arah_laras - sumbu_kiri * 0.28).normalized()
			var kanan_l := (-sumbu_kiri).normalized()
			var bawah_l := arah_l.cross(kanan_l).normalized()
			var basis_tangan_l := Basis(bawah_l, arah_l, kanan_l).orthonormalized()
			var basis_skel_l := (skel.global_basis.inverse() * basis_tangan_l).orthonormalized()
			var induk_l := skel.get_bone_parent(l_hand)
			var lokal_l := skel.get_bone_global_pose(induk_l).basis.inverse() * basis_skel_l
			var q_asal_l := skel.get_bone_pose_rotation(l_hand)
			skel.set_bone_pose_rotation(l_hand, q_asal_l.slerp(lokal_l.get_rotation_quaternion(), bobot_kiri))
			for jari_l in ["mixamorig_LeftHandIndex", "mixamorig_LeftHandMiddle", "mixamorig_LeftHandRing", "mixamorig_LeftHandPinky"]:
				_tambah_rot_tulang(jari_l + "1", Vector3(1.28, 0.0, 0.0), bobot_kiri)
				_tambah_rot_tulang(jari_l + "2", Vector3(1.22, 0.0, 0.0), bobot_kiri)
			_tambah_rot_tulang("mixamorig_LeftHandThumb1", Vector3(0.35, 0.0, 0.45), bobot_kiri)

func info_hud() -> Dictionary:
	var rasio_rel := clampf(waktu_reload / float(senjata_aktif["reload_dur"]), 0.0, 1.0) if sedang_reload else 0.0
	var rasio_dash := 1.0 - clampf(cooldown_dash / cooldown_dash_maks, 0.0, 1.0)
	return {
		"nama": str(senjata_aktif["nama"]),
		"jenis": str(senjata_aktif["jenis"]),
		"tier": str(senjata_aktif["tier"]),
		"warna_tier": senjata_aktif["warna_tier"],
		"peluru": int(senjata_aktif["peluru"]),
		"kapasitas": int(senjata_aktif["kapasitas_mag"]),
		"cadangan": int(senjata_aktif["cadangan"]),
		"reload": sedang_reload,
		"rasio_reload": rasio_rel,
		"bidik": membidik,
		"faktor_bidik": faktor_bidik,
		"siaga": bobot_siaga > 0.08,
		"bloom": bloom,
		"hitmarker": hitmarker_sisa > 0.0,
		"hitmarker_krit": hitmarker_krit,
		"rasio_dash": rasio_dash,
		"sedang_dash": sedang_dash,
	}
