extends Node3D
## Pengelola object-pooling serpihan benda hancur (maks 36 serpihan RigidBody3D aktif),
## partikel sesuai material, dan SFX material. Serpihan otomatis dihapus/dikembalikan
## ke pool setelah 10 detik.

const SUARA := [
	preload("res://assets/audio/destructible/pecah_kayu.ogg"),
	preload("res://assets/audio/destructible/pecah_keramik.ogg"),
	preload("res://assets/audio/destructible/pecah_kaca.ogg"),
]

const MAKS_SERPIHAN := 36
const UMUR_HAPUS := 10.0

var kolam: Array[Dictionary] = []
var indeks_pool := 0
var partikel: Array[GPUParticles3D] = []
var audio: Array[AudioStreamPlayer3D] = []
var indeks_audio := 0

static func dapatkan(asal: Node) -> Node:
	if asal == null or asal.get_tree() == null:
		return null
	var ada := asal.get_tree().get_first_node_in_group("kolam_serpihan")
	if ada != null:
		return ada
	var baru := Node3D.new()
	baru.set_script(preload("res://komponen/destructible/kolam_serpihan.gd"))
	baru.name = "KolamSerpihan"
	var induk := asal.get_tree().current_scene
	if induk == null:
		induk = asal.get_tree().root
	induk.add_child(baru)
	return baru

func _ready() -> void:
	add_to_group("kolam_serpihan")

	# Pool 36 serpihan RigidBody3D (dibatasi, tidak pernah create/free saat tabrakan)
	for i in MAKS_SERPIHAN:
		var rb := RigidBody3D.new()
		rb.name = "Serpihan_%d" % i
		rb.mass = 4.5
		rb.collision_layer = 8
		rb.collision_mask = 1
		rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		rb.freeze = true
		rb.visible = false
		var mi := MeshInstance3D.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rb.add_child(mi)
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.28, 0.24, 0.28)
		col.shape = box
		col.disabled = true
		rb.add_child(col)
		add_child(rb)
		kolam.append({
			"rb": rb,
			"mi": mi,
			"col": col,
			"box": box,
			"aktif": false,
			"umur": 0.0,
		})

	# 3 emitter partikel sesuai material: 0=serpihan kayu, 1=debu terakota, 2=kilau kaca
	var warna_p := [Color("a67442"), Color("b86b4a"), Color("8ef4ff")]
	var skala_p := [Vector2(0.08, 0.03), Vector2(0.11, 0.11), Vector2(0.06, 0.06)]
	for i in 3:
		var gp := GPUParticles3D.new()
		gp.name = "PartikelPecah_%d" % i
		gp.amount = 20
		gp.lifetime = 0.55
		gp.one_shot = true
		gp.explosiveness = 0.90
		gp.emitting = false
		gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0, 0.8, 0.3)
		pm.spread = 65.0
		pm.initial_velocity_min = 2.0
		pm.initial_velocity_max = 6.2
		pm.gravity = Vector3(0, -10.5 if i != 1 else -4.5, 0)
		gp.process_material = pm
		var q := QuadMesh.new()
		q.size = skala_p[i]
		var sm := StandardMaterial3D.new()
		sm.albedo_color = warna_p[i]
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if i == 2:
			sm.emission_enabled = true
			sm.emission = Color("76f0ff")
			sm.emission_energy_multiplier = 2.5
		q.material = sm
		gp.draw_pass_1 = q
		add_child(gp)
		partikel.append(gp)

	for i in 2:
		var ap := AudioStreamPlayer3D.new()
		ap.name = "AudioPecah_%d" % i
		ap.unit_size = 5.0
		ap.max_distance = 26.0
		add_child(ap)
		audio.append(ap)

func pecahkan(
	pos_dunia: Vector3, rot_dunia: Basis,
	daftar_mesh: Array[Mesh], daftar_offset: Array[Vector3],
	vel_tabrak: Vector3, jenis_mat: int
) -> void:
	var n := mini(daftar_mesh.size(), 6)
	var v_dasar := vel_tabrak
	v_dasar.y = 0.0
	var arah_v := v_dasar.normalized() if v_dasar.length_squared() > 0.01 else Vector3.FORWARD

	for i in n:
		var slot := kolam[indeks_pool]
		indeks_pool = (indeks_pool + 1) % MAKS_SERPIHAN
		var rb: RigidBody3D = slot["rb"]
		var mi: MeshInstance3D = slot["mi"]
		var col: CollisionShape3D = slot["col"]
		var box: BoxShape3D = slot["box"]

		var mesh: Mesh = daftar_mesh[i]
		var off: Vector3 = daftar_offset[i] if i < daftar_offset.size() else Vector3.ZERO
		mi.mesh = mesh
		mi.scale = Vector3.ONE
		if mesh != null:
			var aabb := mesh.get_aabb()
			box.size = Vector3(
				maxf(0.10, aabb.size.x),
				maxf(0.08, aabb.size.y),
				maxf(0.10, aabb.size.z)
			)

		rb.freeze = true
		rb.global_transform = Transform3D(rot_dunia, pos_dunia + rot_dunia * off)
		col.disabled = false
		rb.visible = true
		rb.freeze = false
		var dorong_keluar := (rot_dunia * off)
		dorong_keluar.y = 0.0
		if dorong_keluar.length_squared() > 0.001:
			dorong_keluar = dorong_keluar.normalized()
		rb.linear_velocity = v_dasar * 0.72 + dorong_keluar * randf_range(1.6, 3.8) + Vector3.UP * randf_range(1.4, 3.8)
		rb.angular_velocity = Vector3(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0), randf_range(-8.0, 8.0))
		slot["aktif"] = true
		slot["umur"] = 0.0

	var mat_idx := clampi(jenis_mat, 0, 2)
	if mat_idx < partikel.size():
		var gp := partikel[mat_idx]
		gp.global_position = pos_dunia + Vector3.UP * 0.55
		var pm := gp.process_material as ParticleProcessMaterial
		if pm != null:
			pm.direction = (arah_v * 0.65 + Vector3.UP * 0.65).normalized()
		gp.restart()
		gp.emitting = true

	if not audio.is_empty():
		var ap := audio[indeks_audio]
		indeks_audio = (indeks_audio + 1) % audio.size()
		ap.global_position = pos_dunia
		ap.stream = SUARA[mat_idx]
		ap.volume_db = -14.0
		ap.pitch_scale = randf_range(0.92, 1.08)
		ap.play()

func jumlah_aktif() -> int:
	var n := 0
	for slot in kolam:
		if bool(slot["aktif"]):
			n += 1
	return n

func reset_semua() -> void:
	for slot in kolam:
		var rb: RigidBody3D = slot["rb"]
		var col: CollisionShape3D = slot["col"]
		var mi: MeshInstance3D = slot["mi"]
		slot["aktif"] = false
		slot["umur"] = 0.0
		rb.freeze = true
		rb.visible = false
		col.disabled = true
		mi.scale = Vector3.ONE

func _process(dt: float) -> void:
	for slot in kolam:
		if not bool(slot["aktif"]):
			continue
		var umur := float(slot["umur"]) + dt
		slot["umur"] = umur
		var mi: MeshInstance3D = slot["mi"]
		if umur >= 9.0:
			var sisa := clampf(1.0 - (umur - 9.0), 0.0, 1.0)
			mi.scale = Vector3.ONE * maxf(0.05, sisa)
		if umur >= UMUR_HAPUS:
			var rb: RigidBody3D = slot["rb"]
			var col: CollisionShape3D = slot["col"]
			slot["aktif"] = false
			slot["umur"] = 0.0
			rb.freeze = true
			rb.visible = false
			col.disabled = true
			mi.scale = Vector3.ONE
