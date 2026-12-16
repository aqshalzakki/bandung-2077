extends CharacterBody3D
## Musuh Bandung 2077: Geng Cyber (Penembak, Rusher) dan Drone Keamanan.
## Model taktis berlapis dengan animasi langkah/lengan, raycast tembok untuk peluru,
## headshot/crit, hit-flash, stagger, EMP/Api, dan telegraph serangan.

const NAV_RECAST := preload("res://komponen/navigasi_penjaga.gd")
const VFX := preload("res://komponen/vfx_tempur.gd")
const TEX_ARMOR_NOR := preload("res://textures/rusty_metal_06_nor_gl.jpg")
const TEX_ARMOR_ROUGH := preload("res://textures/rusty_metal_06_Rough.jpg")
const TEX_KAIN_NOR := preload("res://textures/concrete_wall_001_nor_gl.jpg")

signal tumbang(musuh: Node3D, posisi: Vector3, tipe: int)
signal kena_tembak(titik: Vector3, damage: int, kritis: bool)

enum Tipe { PENEMBAK, RUSHER, DRONE }

@export var tipe: Tipe = Tipe.PENEMBAK
@export var nama_tampil := "GENG PENEMBAK"
@export var is_elite := false

var hp_maks := 75.0
var hp := 75.0
var hidup := true
var aggro := false
var jarak_deteksi := 22.0
var jarak_serang := 15.0
var laju_gerak := 2.8

var kurir: CharacterBody3D
var visual: Node3D
var badan_mesh: Array[MeshInstance3D] = []
var mat_asli: Array[Material] = []
var mat_flash: StandardMaterial3D
var visor_mesh: MeshInstance3D
var bar_hp_root: Node3D
var bar_hp_isi: MeshInstance3D

# Sendi animasi prosedural
var sendi_kaki_kiri: Node3D
var sendi_kaki_kanan: Node3D
var sendi_lengan_kiri: Node3D
var sendi_lengan_kanan: Node3D
var sendi_badan: Node3D
var rotor_drone: Array[Node3D] = []

var sisa_flash := 0.0
var sisa_stagger := 0.0
var sisa_bakar := 0.0
var tick_bakar := 0.0
var cooldown_serang := 0.8
var waktu_telegraph := 0.0
var arah_strafe := 1.0
var ganti_strafe := 1.4
var fase_gerak := 0.0
var tinggi_drone := 2.45
var waktu_tumbang := 0.0
var arah_jatuh := Vector3.BACK

var proyektil: Array[Dictionary] = []
var _jalur_nav := PackedVector3Array()
var _idx_nav := 1
var _jeda_nav := 0.0

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	add_to_group("musuh_cyber")
	konfigurasi_tipe()
	bangun_visual()
	bangun_bar_hp()
	kurir = get_tree().current_scene.find_child("Kurir", true, false) as CharacterBody3D

func konfigurasi_tipe() -> void:
	match tipe:
		Tipe.PENEMBAK:
			nama_tampil = "GENG PENEMBAK"
			hp_maks = 75.0
			laju_gerak = 2.7
			jarak_serang = 16.5
		Tipe.RUSHER:
			nama_tampil = "GENG RUSHER"
			hp_maks = 65.0
			laju_gerak = 4.6
			jarak_serang = 1.85
		Tipe.DRONE:
			nama_tampil = "DRONE KEAMANAN"
			hp_maks = 55.0
			laju_gerak = 3.8
			jarak_serang = 18.0
	if is_elite:
		nama_tampil = "BOS ELITE " + nama_tampil
		hp_maks = 185.0
		laju_gerak *= 1.08
	hp = hp_maks

func bangun_visual() -> void:
	visual = Node3D.new()
	visual.name = "VisualMusuh"
	add_child(visual)

	mat_flash = StandardMaterial3D.new()
	mat_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_flash.albedo_color = Color("fff3c4")

	var col := CollisionShape3D.new()
	if tipe == Tipe.DRONE:
		var sp := SphereShape3D.new()
		sp.radius = 0.42
		col.shape = sp
		add_child(col)
		_bangun_drone()
	else:
		var cap := CapsuleShape3D.new()
		cap.radius = 0.38 if is_elite else 0.34
		cap.height = 1.98 if is_elite else 1.68
		col.shape = cap
		col.position = Vector3(0.0, 0.99 if is_elite else 0.84, 0.0)
		add_child(col)
		_bangun_geng()
		if is_elite:
			visual.scale = Vector3.ONE * 1.22

func _tambah_bagian(induk: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.rotation = rot
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	induk.add_child(m)
	badan_mesh.append(m)
	mat_asli.append(mat)
	return m

func _buat_mat(warna: Color, emisi := Color.BLACK, energi := 0.0, logam := 0.35, kasar := 0.42) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = warna
	m.metallic = logam
	m.roughness = kasar
	if energi > 0.0:
		m.emission_enabled = true
		m.emission = emisi
		m.emission_energy_multiplier = energi
	else:
		m.rim_enabled = true
		m.rim = 0.58 if logam >= 0.45 else 0.44
		m.rim_tint = 0.55
		if logam >= 0.45:
			m.normal_enabled = true
			m.normal_texture = TEX_ARMOR_NOR
			m.normal_scale = 0.35
			m.roughness_texture = TEX_ARMOR_ROUGH
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(1.8, 1.8, 1.8)
			m.clearcoat_enabled = true
			m.clearcoat = 0.52
			m.clearcoat_roughness = 0.16
		else:
			m.normal_enabled = true
			m.normal_texture = TEX_KAIN_NOR
			m.normal_scale = 0.22
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(4.5, 4.5, 4.5)
	return m

func _buat_kapsul(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 10
	c.rings = 4
	return c

func _bangun_geng() -> void:
	var warna_armor := Color("2a1a2e") if is_elite else (Color("202433") if tipe == Tipe.PENEMBAK else Color("2b1f22"))
	var warna_kain := Color("141821")
	var warna_neon := Color("ffb800") if is_elite else (Color("ff2e7a") if tipe == Tipe.PENEMBAK else Color("ff8a1f"))
	var mat_armor := _buat_mat(warna_armor, Color.BLACK, 0.0, 0.58, 0.34)
	var mat_kain := _buat_mat(warna_kain, Color.BLACK, 0.0, 0.12, 0.72)
	var mat_besi := _buat_mat(Color("283040"), Color.BLACK, 0.0, 0.78, 0.28)
	var mat_neon := _buat_mat(warna_neon, warna_neon, 3.2, 0.4, 0.25)

	# Kaki kiri & kanan bersendi pinggul (kapsul paha + betis + pelindung lutut + sepatu bot)
	for info in [[-1.0, "Kiri"], [1.0, "Kanan"]]:
		var s: float = info[0]
		var sendi := Node3D.new()
		sendi.position = Vector3(s * 0.115, 0.86, 0.0)
		visual.add_child(sendi)
		if s < 0.0:
			sendi_kaki_kiri = sendi
		else:
			sendi_kaki_kanan = sendi
		_tambah_bagian(sendi, _buat_kapsul(0.078, 0.44), mat_kain, Vector3(0.0, -0.21, 0.0))
		_tambah_bagian(sendi, _buat_kapsul(0.064, 0.44), mat_armor, Vector3(0.0, -0.58, 0.01))
		var lutut := BoxMesh.new()
		lutut.size = Vector3(0.11, 0.11, 0.09)
		_tambah_bagian(sendi, lutut, mat_besi, Vector3(0.0, -0.41, -0.045))
		var bot := BoxMesh.new()
		bot.size = Vector3(0.12, 0.10, 0.23)
		_tambah_bagian(sendi, bot, mat_besi, Vector3(0.0, -0.80, -0.04))

	# Badan atas bersendi pinggang
	sendi_badan = Node3D.new()
	sendi_badan.position = Vector3(0.0, 0.88, 0.0)
	visual.add_child(sendi_badan)

	# Pinggang & sabuk taktis
	var pinggang := CylinderMesh.new()
	pinggang.top_radius = 0.175
	pinggang.bottom_radius = 0.155
	pinggang.height = 0.22
	pinggang.radial_segments = 10
	_tambah_bagian(sendi_badan, pinggang, mat_kain, Vector3(0.0, 0.09, 0.0))

	# Rompi taktis dada (berbentuk trapesium berlapis, bukan kotak datar)
	var dada := CylinderMesh.new()
	dada.top_radius = 0.225
	dada.bottom_radius = 0.175
	dada.height = 0.36
	dada.radial_segments = 10
	_tambah_bagian(sendi_badan, dada, mat_armor, Vector3(0.0, 0.34, 0.0))

	var pelat_dada := BoxMesh.new()
	pelat_dada.size = Vector3(0.30, 0.26, 0.24)
	_tambah_bagian(sendi_badan, pelat_dada, mat_besi, Vector3(0.0, 0.36, -0.04))

	# Kerah tinggi cyberpunk + strip neon punggung & dada
	var kerah := CylinderMesh.new()
	kerah.top_radius = 0.145
	kerah.bottom_radius = 0.165
	kerah.height = 0.11
	kerah.radial_segments = 10
	_tambah_bagian(sendi_badan, kerah, mat_armor, Vector3(0.0, 0.53, 0.01))

	var strip_dada := BoxMesh.new()
	strip_dada.size = Vector3(0.24, 0.024, 0.26)
	_tambah_bagian(sendi_badan, strip_dada, mat_neon, Vector3(0.0, 0.43, -0.045))

	# Helm cyber ramping dengan visor melengkung
	var helm := SphereMesh.new()
	helm.radius = 0.135
	helm.height = 0.29
	helm.radial_segments = 12
	helm.rings = 6
	_tambah_bagian(sendi_badan, helm, mat_armor, Vector3(0.0, 0.67, 0.0))

	var rahang := BoxMesh.new()
	rahang.size = Vector3(0.17, 0.11, 0.17)
	_tambah_bagian(sendi_badan, rahang, mat_besi, Vector3(0.0, 0.60, -0.04))

	var visor := CylinderMesh.new()
	visor.top_radius = 0.128
	visor.bottom_radius = 0.128
	visor.height = 0.055
	visor.radial_segments = 12
	visor_mesh = _tambah_bagian(sendi_badan, visor, mat_neon, Vector3(0.0, 0.675, -0.025))

	# Bahu & lengan bersendi
	for s in [-1.0, 1.0]:
		var sendi_l := Node3D.new()
		sendi_l.position = Vector3(s * 0.245, 0.47, 0.0)
		sendi_badan.add_child(sendi_l)
		if s < 0.0:
			sendi_lengan_kiri = sendi_l
		else:
			sendi_lengan_kanan = sendi_l
		# Pelindung bahu (pauldron)
		var pauldron := SphereMesh.new()
		pauldron.radius = 0.088
		pauldron.height = 0.15
		pauldron.radial_segments = 8
		_tambah_bagian(sendi_l, pauldron, mat_besi, Vector3(s * 0.02, 0.01, 0.0))
		_tambah_bagian(sendi_l, _buat_kapsul(0.052, 0.30), mat_kain, Vector3(0.0, -0.15, 0.0))
		_tambah_bagian(sendi_l, _buat_kapsul(0.046, 0.28), mat_armor, Vector3(0.0, -0.36, -0.06), Vector3(-0.45, 0.0, 0.0))

		if s > 0.0:
			if tipe == Tipe.PENEMBAK:
				# Karabin taktis cyber
				var bodi_s := BoxMesh.new()
				bodi_s.size = Vector3(0.055, 0.095, 0.46)
				_tambah_bagian(sendi_l, bodi_s, mat_besi, Vector3(-0.02, -0.44, -0.28))
				var strip_s := BoxMesh.new()
				strip_s.size = Vector3(0.060, 0.016, 0.28)
				_tambah_bagian(sendi_l, strip_s, mat_neon, Vector3(-0.02, -0.41, -0.30))
			else:
				# Bilah cyber katana / baton energi menyala
				var gagang := CylinderMesh.new()
				gagang.top_radius = 0.018
				gagang.bottom_radius = 0.018
				gagang.height = 0.18
				_tambah_bagian(sendi_l, gagang, mat_besi, Vector3(0.0, -0.44, -0.18), Vector3(PI * 0.42, 0.0, 0.0))
				var bilah := BoxMesh.new()
				bilah.size = Vector3(0.016, 0.042, 0.62)
				_tambah_bagian(sendi_l, bilah, mat_neon, Vector3(0.0, -0.42, -0.52), Vector3(-0.18, 0.0, 0.0))

func _bangun_drone() -> void:
	var mat_bodi := _buat_mat(Color("1a2230"), Color.BLACK, 0.0, 0.80, 0.28)
	var mat_pelat := _buat_mat(Color("2c3648"), Color.BLACK, 0.0, 0.72, 0.35)
	var mat_mata := _buat_mat(Color("ff2e55"), Color("ff2e55"), 4.5, 0.3, 0.2)
	var mat_cincin := _buat_mat(Color("00e5ff"), Color("00e5ff"), 2.6, 0.5, 0.25)

	# Rangka inti aerodinamis
	var inti := SphereMesh.new()
	inti.radius = 0.25
	inti.height = 0.34
	inti.radial_segments = 12
	_tambah_bagian(visual, inti, mat_bodi, Vector3.ZERO)

	var pelat_atas := BoxMesh.new()
	pelat_atas.size = Vector3(0.36, 0.07, 0.42)
	_tambah_bagian(visual, pelat_atas, mat_pelat, Vector3(0.0, 0.14, 0.02))

	# Lensa pemindai merah menyala
	var bingkai := CylinderMesh.new()
	bingkai.top_radius = 0.115
	bingkai.bottom_radius = 0.115
	bingkai.height = 0.08
	_tambah_bagian(visual, bingkai, mat_pelat, Vector3(0.0, -0.02, -0.22), Vector3(PI * 0.5, 0.0, 0.0))

	var mata := SphereMesh.new()
	mata.radius = 0.085
	mata.height = 0.17
	visor_mesh = _tambah_bagian(visual, mata, mat_mata, Vector3(0.0, -0.02, -0.25))

	# Laras plasma kembar di bawah
	for s in [-1.0, 1.0]:
		var laras := CylinderMesh.new()
		laras.top_radius = 0.018
		laras.bottom_radius = 0.022
		laras.height = 0.28
		_tambah_bagian(visual, laras, mat_pelat, Vector3(s * 0.11, -0.17, -0.14), Vector3(PI * 0.5, 0.0, 0.0))

	# Dua turbin sayap samping dengan cincin rotor berputar
	rotor_drone.clear()
	for s in [-1.0, 1.0]:
		var lengan := BoxMesh.new()
		lengan.size = Vector3(0.24, 0.045, 0.12)
		_tambah_bagian(visual, lengan, mat_bodi, Vector3(s * 0.26, 0.04, 0.0))
		var turbin := CylinderMesh.new()
		turbin.top_radius = 0.14
		turbin.bottom_radius = 0.12
		turbin.height = 0.07
		turbin.radial_segments = 12
		_tambah_bagian(visual, turbin, mat_pelat, Vector3(s * 0.40, 0.04, 0.0))
		var r_node := Node3D.new()
		r_node.position = Vector3(s * 0.40, 0.075, 0.0)
		visual.add_child(r_node)
		var bilah := BoxMesh.new()
		bilah.size = Vector3(0.24, 0.012, 0.03)
		_tambah_bagian(r_node, bilah, mat_cincin, Vector3.ZERO)
		rotor_drone.append(r_node)

func bangun_bar_hp() -> void:
	bar_hp_root = Node3D.new()
	bar_hp_root.position = Vector3(0.0, 0.58 if tipe == Tipe.DRONE else (2.32 if is_elite else 1.92), 0.0)
	bar_hp_root.visible = is_elite
	add_child(bar_hp_root)

	if is_elite:
		var lbl_bos := Label3D.new()
		lbl_bos.text = "★ " + nama_tampil
		lbl_bos.modulate = Color("FFB800")
		lbl_bos.outline_size = 6
		lbl_bos.pixel_size = 0.005
		lbl_bos.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl_bos.position.y = 0.16
		bar_hp_root.add_child(lbl_bos)

	var bg := MeshInstance3D.new()
	var mbg := BoxMesh.new()
	mbg.size = Vector3(0.68, 0.065, 0.015)
	bg.mesh = mbg
	var mat_bg := StandardMaterial3D.new()
	mat_bg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_bg.albedo_color = Color(0.06, 0.09, 0.14, 0.85)
	bg.material_override = mat_bg
	bar_hp_root.add_child(bg)

	bar_hp_isi = MeshInstance3D.new()
	var misi := BoxMesh.new()
	misi.size = Vector3(0.64, 0.045, 0.022)
	bar_hp_isi.mesh = misi
	var mat_isi := StandardMaterial3D.new()
	mat_isi.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_isi.albedo_color = Color("ff3b6b")
	bar_hp_isi.material_override = mat_isi
	bar_hp_root.add_child(bar_hp_isi)

func terima_tembakan(damage: float, titik: Vector3, _normal: Vector3, arah: Vector3, elemen := "", bonus_crit := 0.0) -> void:
	if not hidup:
		return
	aggro = true
	var kritis := false
	if tipe == Tipe.DRONE:
		kritis = titik.distance_to(global_position) < 0.24
	else:
		kritis = titik.y >= global_position.y + 1.32
	var mult_crit := (1.75 + bonus_crit) if kritis else 1.0
	var mult_elemen := 1.45 if (elemen == "EMP" and tipe == Tipe.DRONE) else 1.0
	var dmg_akhir := roundi(damage * mult_crit * mult_elemen)
	hp = maxf(0.0, hp - float(dmg_akhir))

	sisa_flash = 0.08
	sisa_stagger = 0.60 if elemen == "EMP" else 0.14
	if elemen == "API":
		sisa_bakar = 1.85
		tick_bakar = 0.55
	for m in badan_mesh:
		m.material_override = mat_flash

	if bar_hp_root != null and bar_hp_isi != null:
		bar_hp_root.visible = hp > 0.0
		var r := clampf(hp / hp_maks, 0.01, 1.0)
		bar_hp_isi.scale.x = r
		bar_hp_isi.position.x = -(1.0 - r) * 0.32

	velocity += Vector3(arah.x, 0.0, arah.z).normalized() * (2.6 if kritis else 1.5)
	kena_tembak.emit(titik, dmg_akhir, kritis)

	if kurir != null:
		var st: Node = kurir.get("sistem_tembak") as Node
		if st != null and st.has_method("picu_hitmarker"):
			st.call("picu_hitmarker", kritis)
	for hud in get_tree().get_nodes_in_group("hud_cyber"):
		if hud.has_method("tampilkan_damage"):
			hud.call("tampilkan_damage", titik + Vector3(0.0, 0.18, 0.0), dmg_akhir, kritis)

	if hp <= 0.0:
		mati(arah)

func mati(arah: Vector3) -> void:
	hidup = false
	waktu_tumbang = 0.0
	arah_jatuh = Vector3(arah.x, 0.0, arah.z).normalized()
	if arah_jatuh.length_squared() < 0.01:
		arah_jatuh = Vector3.BACK
	collision_layer = 0
	collision_mask = 1
	if bar_hp_root != null:
		bar_hp_root.visible = false
	for p in proyektil:
		if is_instance_valid(p["node"]):
			p["node"].queue_free()
	proyektil.clear()
	VFX.ledak_cyber(self, global_position + Vector3.UP * (0.0 if tipe == Tipe.DRONE else 0.9), tipe == Tipe.DRONE)
	tumbang.emit(self, global_position, int(tipe))

func _garis_pandang_terbuka(asal: Vector3, tujuan: Vector3) -> bool:
	var ruang := get_world_3d().direct_space_state
	if ruang == null:
		return true
	var q := PhysicsRayQueryParameters3D.create(asal, tujuan, 1)
	var hit := ruang.intersect_ray(q)
	return hit.is_empty()

func _animasi_gerak(dt: float, laju: float) -> void:
	if tipe == Tipe.DRONE:
		for r in rotor_drone:
			r.rotation.y += dt * 24.0
		return
	if laju > 0.25:
		fase_gerak += dt * (10.5 if laju > 3.2 else 7.0)
		var ayun := sin(fase_gerak) * (0.55 if laju > 3.2 else 0.35)
		if sendi_kaki_kiri != null:
			sendi_kaki_kiri.rotation.x = ayun
		if sendi_kaki_kanan != null:
			sendi_kaki_kanan.rotation.x = -ayun
		if sendi_lengan_kiri != null:
			sendi_lengan_kiri.rotation.x = -ayun * 0.7
		if sendi_lengan_kanan != null:
			var angkat := 0.95 if tipe == Tipe.PENEMBAK else (0.55 + ayun * 0.5)
			sendi_lengan_kanan.rotation.x = lerpf(sendi_lengan_kanan.rotation.x, angkat, minf(dt * 10.0, 1.0))
		if sendi_badan != null:
			sendi_badan.position.y = 0.88 + absf(sin(fase_gerak)) * 0.03
			sendi_badan.rotation.x = -0.12 if tipe == Tipe.RUSHER else -0.04
	else:
		if sendi_kaki_kiri != null:
			sendi_kaki_kiri.rotation.x = lerpf(sendi_kaki_kiri.rotation.x, 0.0, minf(dt * 8.0, 1.0))
		if sendi_kaki_kanan != null:
			sendi_kaki_kanan.rotation.x = lerpf(sendi_kaki_kanan.rotation.x, 0.0, minf(dt * 8.0, 1.0))
		if sendi_lengan_kanan != null:
			var angkat := 1.05 if (aggro and tipe == Tipe.PENEMBAK) else 0.15
			sendi_lengan_kanan.rotation.x = lerpf(sendi_lengan_kanan.rotation.x, angkat, minf(dt * 8.0, 1.0))

func perbarui_kewaspadaan(_dt: float, asal_mata: Vector3, target_dada: Vector3, jarak: float) -> bool:
	# Penjaga misi mengoverride persepsi dan gerak noncombat; musuh lama tetap.
	if jarak <= jarak_deteksi and _garis_pandang_terbuka(asal_mata, target_dada):
		aggro = true
	return false

func arah_gerak_tempur(gerak: Vector3, dt: float) -> Vector3:
	if tipe == Tipe.DRONE or gerak.length_squared() < 0.01 or kurir == null:
		return gerak
	_jeda_nav -= dt
	if test_move(global_transform.translated(Vector3.UP * 0.02), gerak.normalized() * 0.85):
		if _jeda_nav <= 0.0 or _idx_nav >= _jalur_nav.size():
			_jalur_nav = NAV_RECAST.rute(self, kurir.global_position)
			_idx_nav = 1
			_jeda_nav = 0.6
		while _idx_nav < _jalur_nav.size() and global_position.distance_to(_jalur_nav[_idx_nav]) < 0.45:
			_idx_nav += 1
		if _idx_nav < _jalur_nav.size():
			var arah_nav := (_jalur_nav[_idx_nav] - global_position).slide(Vector3.UP)
			if arah_nav.length_squared() > 0.001:
				return arah_nav.normalized() * laju_gerak
	return gerak

func titik_bidik_kurir() -> Vector3:
	return kurir.global_position + Vector3.UP * (0.75 if bool(kurir.get("mengendap")) else 1.05)

func _physics_process(dt: float) -> void:
	if sisa_flash > 0.0:
		sisa_flash -= dt
		if sisa_flash <= 0.0:
			for i in badan_mesh.size():
				badan_mesh[i].material_override = mat_asli[i]

	if not hidup:
		waktu_tumbang += dt
		var u := clampf(waktu_tumbang / 0.42, 0.0, 1.0)
		if tipe == Tipe.DRONE:
			velocity.y -= 14.0 * dt
			move_and_slide()
			visual.rotation.x += dt * 7.5
			visual.rotation.z += dt * 5.0
		else:
			visual.rotation.x = lerpf(0.0, -PI * 0.48, smoothstep(0.0, 1.0, u))
			visual.position.y = lerpf(0.0, 0.14, u)
		if waktu_tumbang > 5.5:
			queue_free()
		return

	if kurir == null or not is_instance_valid(kurir):
		kurir = get_tree().current_scene.find_child("Kurir", true, false) as CharacterBody3D
		return

	if sisa_bakar > 0.0:
		sisa_bakar -= dt
		tick_bakar -= dt
		if tick_bakar <= 0.0:
			tick_bakar = 0.60
			hp = maxf(0.0, hp - 6.0)
			for hud in get_tree().get_nodes_in_group("hud_cyber"):
				if hud.has_method("tampilkan_damage"):
					hud.call("tampilkan_damage", global_position + Vector3(0.0, 1.3, 0.0), 6, false)
			if hp <= 0.0:
				mati(Vector3.BACK)
				return

	_perbarui_proyektil(dt)

	if bar_hp_root != null and bar_hp_root.visible:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			bar_hp_root.look_at(cam.global_position, Vector3.UP)

	var ke_kurir := kurir.global_position - global_position
	var jarak := Vector2(ke_kurir.x, ke_kurir.z).length()
	var asal_mata := global_position + (Vector3.ZERO if tipe == Tipe.DRONE else Vector3(0.0, 1.35, 0.0))
	var target_dada := titik_bidik_kurir()
	if perbarui_kewaspadaan(dt, asal_mata, target_dada, jarak):
		return
	if not aggro:
		if tipe == Tipe.DRONE:
			fase_gerak += dt * 2.5
			global_position.y = lerpf(global_position.y, tinggi_drone + sin(fase_gerak) * 0.14, dt * 4.0)
		_animasi_gerak(dt, 0.0)
		return

	var sudut_target := atan2(-ke_kurir.x, -ke_kurir.z)
	visual.rotation.y = lerp_angle(visual.rotation.y, sudut_target, minf(dt * 8.0, 1.0))

	if sisa_stagger > 0.0:
		sisa_stagger -= dt
		velocity.x = move_toward(velocity.x, 0.0, dt * 10.0)
		velocity.z = move_toward(velocity.z, 0.0, dt * 10.0)
		if tipe != Tipe.DRONE:
			velocity.y -= 12.0 * dt
		move_and_slide()
		_animasi_gerak(dt, 0.0)
		return

	var arah_horiz := Vector3(ke_kurir.x, 0.0, ke_kurir.z).normalized()
	var kanan := Vector3(-arah_horiz.z, 0.0, arah_horiz.x)
	ganti_strafe -= dt
	if ganti_strafe <= 0.0:
		ganti_strafe = randf_range(1.2, 2.4)
		arah_strafe = -arah_strafe

	var gerak := Vector3.ZERO
	if tipe == Tipe.RUSHER:
		if jarak > jarak_serang * 0.85:
			gerak = arah_horiz * laju_gerak
	elif tipe == Tipe.PENEMBAK:
		if jarak > 13.0:
			gerak = (arah_horiz * 0.85 + kanan * arah_strafe * 0.35).normalized() * laju_gerak
		elif jarak < 6.5:
			gerak = (-arah_horiz * 0.75 + kanan * arah_strafe * 0.5).normalized() * laju_gerak
		else:
			gerak = kanan * arah_strafe * (laju_gerak * 0.65)
	else:
		fase_gerak += dt * 3.0
		var y_target := kurir.global_position.y + tinggi_drone + sin(fase_gerak) * 0.22
		velocity.y = (y_target - global_position.y) * 4.5
		if jarak > 12.0:
			gerak = (arah_horiz * 0.8 + kanan * arah_strafe * 0.5).normalized() * laju_gerak
		else:
			gerak = kanan * arah_strafe * (laju_gerak * 0.75)

	gerak = arah_gerak_tempur(gerak, dt)
	velocity.x = move_toward(velocity.x, gerak.x, dt * 12.0)
	velocity.z = move_toward(velocity.z, gerak.z, dt * 12.0)
	if tipe != Tipe.DRONE:
		velocity.y -= 12.0 * dt
	move_and_slide()
	_animasi_gerak(dt, Vector2(velocity.x, velocity.z).length())

	# Serangan hanya dilakukan jika garis pandang tidak terhalang tembok/gedung
	cooldown_serang -= dt
	if jarak <= jarak_serang and cooldown_serang <= 0.0 and not bool(kurir.get("sedang_mengemudi")) and _garis_pandang_terbuka(asal_mata, target_dada):
		if waktu_telegraph <= 0.0:
			waktu_telegraph = 0.28
		else:
			waktu_telegraph -= dt
			if visor_mesh != null:
				visor_mesh.scale = Vector3.ONE * (1.0 + sin(waktu_telegraph * 35.0) * 0.25)
			if waktu_telegraph <= 0.0:
				if visor_mesh != null:
					visor_mesh.scale = Vector3.ONE
				_eksekusi_serangan()
	else:
		waktu_telegraph = 0.0
		if visor_mesh != null:
			visor_mesh.scale = Vector3.ONE

func _eksekusi_serangan() -> void:
	if tipe == Tipe.RUSHER:
		cooldown_serang = 1.15
		if global_position.distance_to(kurir.global_position) <= jarak_serang + 0.45:
			if kurir.has_method("terima_damage"):
				kurir.call("terima_damage", 14.0, global_position)
	else:
		cooldown_serang = 1.45 if tipe == Tipe.PENEMBAK else 1.75
		_tembak_proyektil()

func _tembak_proyektil() -> void:
	var asal := global_position + (Vector3(0.0, -0.15, 0.0) if tipe == Tipe.DRONE else Vector3(0.0, 1.24, 0.0))
	var target := titik_bidik_kurir()
	var arah := (target - asal).normalized()
	arah = (arah + Vector3(randf_range(-0.045, 0.045), randf_range(-0.03, 0.03), randf_range(-0.045, 0.045))).normalized()

	var bolt := MeshInstance3D.new()
	var mb := BoxMesh.new()
	mb.size = Vector3(0.055, 0.055, 0.48)
	bolt.mesh = mb
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ff3366")
	mat.emission_enabled = true
	mat.emission = Color("ff1e56")
	mat.emission_energy_multiplier = 5.0
	bolt.material_override = mat
	bolt.top_level = true
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bolt)
	bolt.global_position = asal + arah * 0.45
	var atas := Vector3.UP if absf(arah.y) < 0.95 else Vector3.RIGHT
	bolt.look_at(asal + arah * 2.0, atas)
	proyektil.append({"node": bolt, "arah": arah, "sisa": 1.6, "laju": 22.0, "dmg": 10.0 if tipe == Tipe.PENEMBAK else 9.0})

func _perbarui_proyektil(dt: float) -> void:
	var ruang := get_world_3d().direct_space_state
	for i in range(proyektil.size() - 1, -1, -1):
		var p: Dictionary = proyektil[i]
		var n := p["node"] as Node3D
		if not is_instance_valid(n):
			proyektil.remove_at(i)
			continue
		p["sisa"] = float(p["sisa"]) - dt
		var pos_lalu := n.global_position
		var pos_baru := pos_lalu + (p["arah"] as Vector3) * float(p["laju"]) * dt

		# Cek benturan tembok/gedung/lantai (collision layer 1) agar peluru tidak tembus gedung!
		var kena_dinding := false
		if ruang != null:
			var q := PhysicsRayQueryParameters3D.create(pos_lalu, pos_baru, 1)
			var hit_w := ruang.intersect_ray(q)
			if not hit_w.is_empty():
				kena_dinding = true

		n.global_position = pos_baru
		var kena := kena_dinding
		if not kena_dinding and kurir != null and not bool(kurir.get("sedang_mengemudi")):
			var pusat_k := kurir.global_position + Vector3.UP * (0.60 if bool(kurir.get("mengendap")) else 0.92)
			if pos_baru.distance_to(pusat_k) < 0.58:
				kena = true
				if kurir.has_method("terima_damage"):
					kurir.call("terima_damage", float(p["dmg"]), pos_lalu)
		if kena or float(p["sisa"]) <= 0.0:
			n.queue_free()
			proyektil.remove_at(i)
