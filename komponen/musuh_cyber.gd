extends CharacterBody3D
## Musuh Bandung 2077: Geng Cyber (Penembak, Rusher) dan Drone Keamanan.
## Mendukung headshot/crit, hit-flash, stagger, telegraph serangan, dan sinyal drop loot.

signal tumbang(musuh: Node3D, posisi: Vector3, tipe: int)
signal kena_tembak(titik: Vector3, damage: int, kritis: bool)

enum Tipe { PENEMBAK, RUSHER, DRONE }

@export var tipe: Tipe = Tipe.PENEMBAK
@export var nama_tampil := "GENG PENEMBAK"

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
var proyektil_root: Node3D

# Proyektil sederhana (pool kecil per musuh)
var proyektil: Array[Dictionary] = []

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
			laju_gerak = 2.6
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
		col.position = Vector3(0.0, 0.0, 0.0)
		add_child(col)
		_bangun_drone()
	else:
		var cap := CapsuleShape3D.new()
		cap.radius = 0.36
		cap.height = 1.66
		col.shape = cap
		col.position = Vector3(0.0, 0.83, 0.0)
		add_child(col)
		_bangun_geng()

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

func _buat_mat(warna: Color, emisi := Color.BLACK, energi := 0.0, logam := 0.25) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = warna
	m.metallic = logam
	m.roughness = 0.48
	if energi > 0.0:
		m.emission_enabled = true
		m.emission = emisi
		m.emission_energy_multiplier = energi
	return m

func _bangun_geng() -> void:
	var warna_jaket := Color("231c2e") if tipe == Tipe.PENEMBAK else Color("2b1d1c")
	var warna_neon := Color("ff2e7a") if tipe == Tipe.PENEMBAK else Color("ff8822")
	var mat_jaket := _buat_mat(warna_jaket, Color.BLACK, 0.0, 0.22)
	var mat_celana := _buat_mat(Color("151922"), Color.BLACK, 0.0, 0.15)
	var mat_kulit := _buat_mat(Color("c99c80"), Color.BLACK, 0.0, 0.05)
	var mat_neon := _buat_mat(warna_neon, warna_neon, 3.2, 0.4)
	var mat_besi := _buat_mat(Color("1a202c"), Color.BLACK, 0.0, 0.72)

	# Kaki kiri & kanan
	for s in [-1.0, 1.0]:
		var mk := BoxMesh.new()
		mk.size = Vector3(0.16, 0.78, 0.18)
		_tambah_bagian(visual, mk, mat_celana, Vector3(s * 0.12, 0.39, 0.0))

	# Badan / jaket cyber
	var mb := BoxMesh.new()
	mb.size = Vector3(0.44, 0.58, 0.25)
	_tambah_bagian(visual, mb, mat_jaket, Vector3(0.0, 1.04, 0.0))

	# Strip bahu neon
	var ms := BoxMesh.new()
	ms.size = Vector3(0.47, 0.05, 0.27)
	_tambah_bagian(visual, ms, mat_neon, Vector3(0.0, 1.28, 0.0))

	# Kepala + visor cyber
	var mkep := SphereMesh.new()
	mkep.radius = 0.145
	mkep.height = 0.30
	_tambah_bagian(visual, mkep, mat_kulit, Vector3(0.0, 1.49, 0.0))

	var mv := BoxMesh.new()
	mv.size = Vector3(0.24, 0.075, 0.12)
	visor_mesh = _tambah_bagian(visual, mv, mat_neon, Vector3(0.0, 1.50, -0.10))

	# Lengan & senjata
	for s in [-1.0, 1.0]:
		var ml := BoxMesh.new()
		ml.size = Vector3(0.12, 0.48, 0.12)
		var rot_x := -0.85 if (s > 0.0 and tipe == Tipe.PENEMBAK) else (-0.45 if s > 0.0 else 0.0)
		_tambah_bagian(visual, ml, mat_jaket, Vector3(s * 0.29, 1.06, -0.10 if s > 0.0 else 0.0), Vector3(rot_x, 0.0, 0.0))

	if tipe == Tipe.PENEMBAK:
		var msen := BoxMesh.new()
		msen.size = Vector3(0.06, 0.09, 0.42)
		_tambah_bagian(visual, msen, mat_besi, Vector3(0.26, 1.12, -0.44))
	else:
		# Baton cyber menyala untuk Rusher
		var mbat := BoxMesh.new()
		mbat.size = Vector3(0.05, 0.05, 0.56)
		_tambah_bagian(visual, mbat, mat_neon, Vector3(0.30, 1.02, -0.40), Vector3(-0.35, 0.0, 0.0))

func _bangun_drone() -> void:
	var mat_bodi := _buat_mat(Color("1c2331"), Color.BLACK, 0.0, 0.78)
	var mat_mata := _buat_mat(Color("ff2e55"), Color("ff2e55"), 4.2, 0.3)
	var mat_cincin := _buat_mat(Color("00e5ff"), Color("00e5ff"), 2.4, 0.5)

	var inti := SphereMesh.new()
	inti.radius = 0.28
	inti.height = 0.42
	_tambah_bagian(visual, inti, mat_bodi, Vector3.ZERO)

	var mata := SphereMesh.new()
	mata.radius = 0.10
	mata.height = 0.20
	visor_mesh = _tambah_bagian(visual, mata, mat_mata, Vector3(0.0, -0.02, -0.24))

	# Sayap / cincin thruster kiri & kanan
	for s in [-1.0, 1.0]:
		var sayap := BoxMesh.new()
		sayap.size = Vector3(0.28, 0.06, 0.18)
		_tambah_bagian(visual, sayap, mat_bodi, Vector3(s * 0.34, 0.06, 0.0))
		var lampu := BoxMesh.new()
		lampu.size = Vector3(0.22, 0.025, 0.04)
		_tambah_bagian(visual, lampu, mat_cincin, Vector3(s * 0.34, 0.06, -0.09))

func bangun_bar_hp() -> void:
	bar_hp_root = Node3D.new()
	bar_hp_root.position = Vector3(0.0, 0.58 if tipe == Tipe.DRONE else 1.88, 0.0)
	bar_hp_root.visible = false
	add_child(bar_hp_root)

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

	# Hit flash & stagger (EMP menambah stun singkat)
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

	# Laporkan hitmarker & floating damage ke SistemTembak / HUD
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
	tumbang.emit(self, global_position, int(tipe))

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
	if jarak <= jarak_deteksi:
		aggro = true
	if not aggro:
		if tipe == Tipe.DRONE:
			fase_gerak += dt * 2.5
			global_position.y = lerpf(global_position.y, tinggi_drone + sin(fase_gerak) * 0.14, dt * 4.0)
		return

	# Hadap ke arah kurir
	var sudut_target := atan2(-ke_kurir.x, -ke_kurir.z)
	visual.rotation.y = lerp_angle(visual.rotation.y, sudut_target, minf(dt * 8.0, 1.0))

	if sisa_stagger > 0.0:
		sisa_stagger -= dt
		velocity.x = move_toward(velocity.x, 0.0, dt * 10.0)
		velocity.z = move_toward(velocity.z, 0.0, dt * 10.0)
		if tipe != Tipe.DRONE:
			velocity.y -= 12.0 * dt
		move_and_slide()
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
	else: # DRONE
		fase_gerak += dt * 3.0
		var y_target := kurir.global_position.y + tinggi_drone + sin(fase_gerak) * 0.22
		velocity.y = (y_target - global_position.y) * 4.5
		if jarak > 12.0:
			gerak = (arah_horiz * 0.8 + kanan * arah_strafe * 0.5).normalized() * laju_gerak
		else:
			gerak = kanan * arah_strafe * (laju_gerak * 0.75)

	velocity.x = move_toward(velocity.x, gerak.x, dt * 12.0)
	velocity.z = move_toward(velocity.z, gerak.z, dt * 12.0)
	if tipe != Tipe.DRONE:
		velocity.y -= 12.0 * dt
	move_and_slide()

	# Serangan dengan telegraph singkat agar pemain sempat Dash menghindar
	cooldown_serang -= dt
	if jarak <= jarak_serang and cooldown_serang <= 0.0 and not bool(kurir.get("sedang_mengemudi")):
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
	var asal := global_position + (Vector3(0.0, 0.0, 0.0) if tipe == Tipe.DRONE else Vector3(0.0, 1.18, 0.0))
	var target := kurir.global_position + Vector3(0.0, 1.05, 0.0)
	var arah := (target - asal).normalized()
	# Sedikit ketidakakuratan agar gerakan/strafe pemain efektif.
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
	for i in range(proyektil.size() - 1, -1, -1):
		var p: Dictionary = proyektil[i]
		var n := p["node"] as Node3D
		if not is_instance_valid(n):
			proyektil.remove_at(i)
			continue
		p["sisa"] = float(p["sisa"]) - dt
		var pos_lalu := n.global_position
		var pos_baru := pos_lalu + (p["arah"] as Vector3) * float(p["laju"]) * dt
		n.global_position = pos_baru
		var kena := false
		if kurir != null and not bool(kurir.get("sedang_mengemudi")):
			var pusat_k := kurir.global_position + Vector3(0.0, 0.92, 0.0)
			if pos_baru.distance_to(pusat_k) < 0.58:
				kena = true
				if kurir.has_method("terima_damage"):
					kurir.call("terima_damage", float(p["dmg"]), pos_lalu)
		if kena or float(p["sisa"]) <= 0.0:
			n.queue_free()
			proyektil.remove_at(i)
