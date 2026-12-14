extends VehicleBody3D
## Kendaraan VehicleBody3D yang bisa dinaiki & dikendarai (Mobil Listrik / Motor Listrik)
## dengan suspensi & roda VehicleWheel3D terpisah, kamera otomatis, support Keyboard & Gamepad,
## serta audio mesin dinamis.

const SUARA_MESIN := preload("res://assets/audio/braga/kendaraan.ogg")
const FONT_CYBER := preload("res://assets/fonts/ChakraPetch-Bold.ttf")

@export_enum("Mobil Listrik", "Motor Listrik") var jenis := 0
@export var warna_bodi := "2a6d85"
@export var warna_aksen := "42fff0"

enum Transisi { DIAM, NAIK, TURUN }

var visual := Node3D.new()
var kursi := Node3D.new()
var pintu_kiri: Node3D
var rig_cam := Node3D.new()
var arm_cam := SpringArm3D.new()
var cam := Camera3D.new()
var audio_mesin := AudioStreamPlayer3D.new()
var lampu_rem_mat := StandardMaterial3D.new()
var lampu_depan: OmniLight3D
var kurir: CharacterBody3D
var kurir_col: CollisionShape3D
var kurir_skel: Skeleton3D
var dikendarai := false
var transisi := Transisi.DIAM
var t_transisi := 0.0
var dur_transisi := 0.55
var asal_tf := Transform3D.IDENTITY
var tujuan_tf := Transform3D.IDENTITY
var cam_yaw := 0.0
var cam_pitch := -0.18
var jeda_interaksi := 0.0
var gas_uji := 0.0

static var prompt_layer: CanvasLayer
static var prompt_label: Label
static var pemilik_prompt: Node

func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	kurir = get_node_or_null("../../../Kurir") as CharacterBody3D
	if kurir != null:
		var cols := kurir.find_children("*", "CollisionShape3D", false, false)
		if not cols.is_empty():
			kurir_col = cols[0] as CollisionShape3D
		var skels := kurir.find_children("*", "Skeleton3D", true, false)
		if not skels.is_empty():
			kurir_skel = skels[0] as Skeleton3D
	add_to_group("kendaraan_kendarai")

	visual.name = "Visual"
	add_child(visual)
	kursi.name = "KursiPengendara"
	visual.add_child(kursi)

	if jenis == 0:
		bangun_mobil()
	else:
		bangun_motor()

	# Kamera mengemudi
	rig_cam.name = "RigKamera"
	rig_cam.position = Vector3(0, 1.55 if jenis == 0 else 1.35, 0)
	add_child(rig_cam)
	arm_cam.spring_length = 4.6 if jenis == 0 else 3.4
	arm_cam.rotation.x = cam_pitch
	arm_cam.margin = 0.15
	var s := SphereShape3D.new()
	s.radius = 0.14
	arm_cam.shape = s
	rig_cam.add_child(arm_cam)
	cam.fov = 68
	cam.near = 0.05
	cam.current = false
	arm_cam.add_child(cam)

	# Audio mesin 3D
	audio_mesin.name = "SuaraMesin"
	if SUARA_MESIN is AudioStreamOggVorbis:
		var loop := SUARA_MESIN.duplicate() as AudioStreamOggVorbis
		loop.loop = true
		audio_mesin.stream = loop
	audio_mesin.unit_size = 3.5
	audio_mesin.max_distance = 22.0
	audio_mesin.volume_db = -60.0
	add_child(audio_mesin)

	pastikan_prompt_hud()

func pastikan_prompt_hud() -> void:
	if prompt_layer != null and is_instance_valid(prompt_layer):
		return
	prompt_layer = CanvasLayer.new()
	prompt_layer.name = "PromptKendaraanHUD"
	prompt_label = Label.new()
	prompt_label.add_theme_font_override("font", FONT_CYBER)
	prompt_label.add_theme_font_size_override("font_size", 15)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("101829e0")
	bg.set_corner_radius_all(7)
	bg.border_width_left = 4
	bg.border_color = Color("42fff0")
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		bg.set_content_margin(side, 14 if side < 2 else 9)
	prompt_label.add_theme_stylebox_override("normal", bg)
	prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	prompt_label.offset_top = -124
	prompt_label.offset_bottom = -84
	prompt_label.visible = false
	prompt_layer.add_child(prompt_label)
	get_tree().root.call_deferred("add_child", prompt_layer)

func buat_mat(hex: String, rough := 0.36, metal := 0.35, emisi := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = rough
	m.metallic = metal
	if emisi > 0.0:
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = emisi
	return m

func kotak(induk: Node3D, pos: Vector3, uk: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = uk
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	induk.add_child(mi)
	return mi

func tambah_roda(nama: String, pos: Vector3, radius: float, lebar: float, setir: bool, traksi: bool, stiffness: float) -> void:
	var w := VehicleWheel3D.new()
	w.name = nama
	w.position = pos
	w.use_as_steering = setir
	w.use_as_traction = traksi
	w.wheel_radius = radius
	w.wheel_rest_length = 0.12 if jenis == 0 else 0.09
	w.suspension_travel = 0.16 if jenis == 0 else 0.12
	w.suspension_stiffness = stiffness
	w.damping_compression = 3.2
	w.damping_relaxation = 3.8
	w.wheel_friction_slip = 3.6
	w.wheel_roll_influence = 0.08
	add_child(w)

	var ban := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = lebar
	cyl.radial_segments = 16
	ban.mesh = cyl
	ban.rotation.z = PI * 0.5
	ban.material_override = buat_mat("181b22", 0.85, 0.05)
	ban.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(ban)

	var velg := MeshInstance3D.new()
	var vc := CylinderMesh.new()
	vc.top_radius = radius * 0.58
	vc.bottom_radius = radius * 0.58
	vc.height = lebar + 0.02
	vc.radial_segments = 12
	velg.mesh = vc
	velg.rotation.z = PI * 0.5
	velg.material_override = buat_mat(warna_aksen, 0.25, 0.6, 0.9)
	velg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(velg)

func bangun_mobil() -> void:
	mass = 680.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.35, 0)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.52, 0.82, 3.22)
	col.shape = shape
	col.position = Vector3(0, 0.78, 0)
	add_child(col)

	var m_bodi := buat_mat(warna_bodi, 0.28, 0.45)
	var m_gelap := buat_mat("1b202b", 0.5, 0.25)
	var m_kaca := buat_mat("223247", 0.12, 0.7)
	var m_aksen := buat_mat(warna_aksen, 0.2, 0.2, 2.2)
	var m_depan := buat_mat("fff2d4", 0.1, 0.0, 2.8)
	lampu_rem_mat = buat_mat("ff2844", 0.2, 0.0, 1.2)

	# Bodi cyberpunk compact hatchback (muka ke +Z)
	kotak(visual, Vector3(0, 0.56, 0.0), Vector3(1.56, 0.48, 3.24), m_bodi)
	kotak(visual, Vector3(0, 0.34, 0.0), Vector3(1.50, 0.14, 3.10), m_gelap)
	kotak(visual, Vector3(0, 1.04, -0.18), Vector3(1.36, 0.50, 1.65), m_bodi)
	kotak(visual, Vector3(0, 1.02, 0.68), Vector3(1.28, 0.44, 0.10), m_kaca, Vector3(-0.46, 0, 0))
	kotak(visual, Vector3(0, 1.02, -1.04), Vector3(1.24, 0.40, 0.10), m_kaca, Vector3(0.42, 0, 0))
	kotak(visual, Vector3(0, 1.03, -0.18), Vector3(1.38, 0.36, 1.32), m_kaca)
	# Strip neon samping & lampu depan/belakang
	for s in [-1.0, 1.0]:
		kotak(visual, Vector3(s * 0.79, 0.48, 0.0), Vector3(0.02, 0.04, 2.45), m_aksen)
		kotak(visual, Vector3(s * 0.54, 0.62, 1.62), Vector3(0.32, 0.10, 0.04), m_depan)
		kotak(visual, Vector3(s * 0.54, 0.66, -1.62), Vector3(0.34, 0.10, 0.04), lampu_rem_mat)
	kotak(visual, Vector3(0, 0.62, 1.615), Vector3(1.42, 0.03, 0.02), m_aksen)

	# Pintu kiri mobil berengsel di depan (+Z) agar terbuka mulus saat naik/turun
	pintu_kiri = Node3D.new()
	pintu_kiri.name = "PintuKiri"
	pintu_kiri.position = Vector3(0.77, 0.56, 0.58)
	visual.add_child(pintu_kiri)
	kotak(pintu_kiri, Vector3(0.02, 0.0, -0.58), Vector3(0.06, 0.48, 1.16), m_bodi)
	kotak(pintu_kiri, Vector3(0.02, 0.42, -0.58), Vector3(0.05, 0.36, 1.02), m_kaca)
	kotak(pintu_kiri, Vector3(0.055, -0.06, -0.58), Vector3(0.02, 0.04, 1.08), m_aksen)

	kursi.position = Vector3(0.22, 0.08, -0.10)
	kursi.rotation = Vector3(0, PI, 0)

	lampu_depan = OmniLight3D.new()
	lampu_depan.position = Vector3(0, 0.75, 2.1)
	lampu_depan.light_color = Color("fff0d1")
	lampu_depan.light_energy = 2.0
	lampu_depan.omni_range = 9.0
	lampu_depan.shadow_enabled = false
	lampu_depan.light_volumetric_fog_energy = 0.0
	lampu_depan.visible = false
	add_child(lampu_depan)

	# 4 roda dengan suspensi
	tambah_roda("RodaFL", Vector3(0.76, 0.44, 1.04), 0.32, 0.22, true, true, 55.0)
	tambah_roda("RodaFR", Vector3(-0.76, 0.44, 1.04), 0.32, 0.22, true, true, 55.0)
	tambah_roda("RodaRL", Vector3(0.76, 0.44, -1.04), 0.32, 0.22, false, true, 55.0)
	tambah_roda("RodaRR", Vector3(-0.76, 0.44, -1.04), 0.32, 0.22, false, true, 55.0)

func bangun_motor() -> void:
	mass = 210.0
	angular_damp = 4.5
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.35, 0)
	# Kunci sumbu X & Z dunia agar motor 2 roda selalu tegak di segala arah hadap
	# (kemiringan belok diberikan halus pada node Visual saja).
	axis_lock_angular_x = true
	axis_lock_angular_z = true

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.56, 0.72, 1.72)
	col.shape = shape
	col.position = Vector3(0, 0.72, 0)
	add_child(col)

	var m_bodi := buat_mat(warna_bodi, 0.30, 0.45)
	var m_gelap := buat_mat("1c2028", 0.55, 0.25)
	var m_aksen := buat_mat(warna_aksen, 0.2, 0.2, 2.2)
	var m_depan := buat_mat("fff2d4", 0.1, 0.0, 2.8)
	lampu_rem_mat = buat_mat("ff2844", 0.2, 0.0, 1.2)

	# Bodi motor listrik cyberpunk (muka ke +Z)
	kotak(visual, Vector3(0, 0.52, 0.0), Vector3(0.38, 0.34, 1.32), m_bodi)
	kotak(visual, Vector3(0, 0.72, -0.18), Vector3(0.32, 0.12, 0.68), m_gelap) # jok
	kotak(visual, Vector3(0, 0.86, 0.48), Vector3(0.32, 0.42, 0.26), m_bodi, Vector3(-0.22, 0, 0)) # tameng depan
	kotak(visual, Vector3(0, 1.04, 0.42), Vector3(0.66, 0.05, 0.06), m_gelap) # setang
	kotak(visual, Vector3(0, 0.88, 0.62), Vector3(0.22, 0.10, 0.05), m_depan)
	kotak(visual, Vector3(0, 0.68, -0.68), Vector3(0.22, 0.08, 0.05), lampu_rem_mat)
	for s in [-1.0, 1.0]:
		kotak(visual, Vector3(s * 0.20, 0.52, 0.05), Vector3(0.02, 0.04, 0.92), m_aksen)

	# Posisi duduk MC tepat di atas jok hitam dengan tangan menggapai setang
	kursi.position = Vector3(0, 0.05, -0.12)
	kursi.rotation = Vector3(0, PI, 0)

	lampu_depan = OmniLight3D.new()
	lampu_depan.position = Vector3(0, 0.85, 1.2)
	lampu_depan.light_color = Color("fff0d1")
	lampu_depan.light_energy = 1.8
	lampu_depan.omni_range = 7.5
	lampu_depan.shadow_enabled = false
	lampu_depan.light_volumetric_fog_energy = 0.0
	lampu_depan.visible = false
	add_child(lampu_depan)

	# 2 roda depan & belakang dengan suspensi VehicleWheel3D tegak stabil
	tambah_roda("RodaDepan", Vector3(0, 0.36, 0.62), 0.27, 0.14, true, true, 75.0)
	tambah_roda("RodaBelakang", Vector3(0, 0.36, -0.58), 0.27, 0.16, false, true, 75.0)

func _unhandled_input(e: InputEvent) -> void:
	if not dikendarai:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		cam_yaw -= e.screen_relative.x * 0.0028
		cam_pitch = clampf(cam_pitch - e.screen_relative.y * 0.0022, -0.65, 0.25)

func _physics_process(dt: float) -> void:
	jeda_interaksi = maxf(0.0, jeda_interaksi - dt)
	if kurir == null:
		return

	var tekan_interaksi := false
	if jeda_interaksi <= 0.0:
		if Input.is_physical_key_pressed(KEY_E):
			tekan_interaksi = true
		var joy_id: int = int(kurir.get("joy_id"))
		if joy_id >= 0 and Input.is_joy_button_pressed(joy_id, JOY_BUTTON_X):
			tekan_interaksi = true

	if transisi != Transisi.DIAM:
		proses_transisi(dt)
		return

	if dikendarai:
		proses_mengemudi(dt)
		if tekan_interaksi:
			turun()
		return

	# Mode parkir: tahan rem parkir supaya tidak meluncur sendiri
	engine_force = 0.0
	brake = 18.0
	steering = move_toward(steering, 0.0, dt * 3.0)
	if audio_mesin.playing:
		audio_mesin.volume_db = move_toward(audio_mesin.volume_db, -60.0, dt * 60.0)
		if audio_mesin.volume_db <= -59.0:
			audio_mesin.stop()

	var dekat := not bool(kurir.get("sedang_mengemudi")) and global_position.distance_to(kurir.global_position) < 3.4
	if dekat:
		pemilik_prompt = self
		if prompt_label != null:
			var nama_k := "Mobil Listrik" if jenis == 0 else "Motor Listrik"
			var pakai_gp := bool(kurir.get("pakai_gamepad"))
			prompt_label.text = ("Tekan X untuk naik " if pakai_gp else "Tekan E untuk naik ") + nama_k
			prompt_label.visible = true
		if tekan_interaksi:
			naik()
	elif pemilik_prompt == self:
		pemilik_prompt = null
		if prompt_label != null:
			prompt_label.visible = false

func naik() -> void:
	if dikendarai or transisi != Transisi.DIAM:
		return
	jeda_interaksi = 0.55
	kurir.set("sedang_mengemudi", true)
	if kurir_col != null:
		kurir_col.disabled = true
	kurir.visible = true
	kurir.model.visible = true
	kurir.model.rotation = Vector3.ZERO
	if kurir.tree != null:
		kurir.tree.active = false
	asal_tf = kurir.global_transform
	tujuan_tf = kursi.global_transform
	dur_transisi = 0.68 if jenis == 0 else 0.52
	t_transisi = 0.0
	transisi = Transisi.NAIK
	cam_yaw = 0.0
	cam_pitch = -0.18
	cam.current = true
	lampu_depan.visible = true
	if not audio_mesin.playing:
		audio_mesin.play()
	if prompt_label != null:
		prompt_label.visible = false

func turun() -> void:
	if not dikendarai or transisi != Transisi.DIAM:
		return
	dikendarai = false
	jeda_interaksi = 0.55
	engine_force = 0.0
	brake = 24.0
	visual.rotation.z = 0.0
	lampu_depan.visible = false
	var keluar := global_position + global_transform.basis.x * (1.45 if jenis == 0 else 1.05) + Vector3.UP * 0.05
	asal_tf = kursi.global_transform
	tujuan_tf = Transform3D(Basis(Vector3.UP, rotation.y + PI), keluar)
	kurir.visible = true
	kurir.model.visible = true
	kurir.process_mode = Node.PROCESS_MODE_INHERIT
	if kurir.tree != null:
		kurir.tree.active = false
	dur_transisi = 0.58 if jenis == 0 else 0.45
	t_transisi = 0.0
	transisi = Transisi.TURUN

func proses_transisi(dt: float) -> void:
	engine_force = 0.0
	brake = 24.0
	t_transisi += dt
	var u := clampf(t_transisi / dur_transisi, 0.0, 1.0)
	var s := smoothstep(0.0, 1.0, u)

	if transisi == Transisi.NAIK:
		if jenis == 0:
			# Pintu mobil terbuka lalu menutup setelah MC masuk kabin
			var buka := smoothstep(0.0, 0.35, u) * (1.0 - smoothstep(0.68, 1.0, u))
			if pintu_kiri != null:
				pintu_kiri.rotation.y = -1.08 * buka
			var gerak := smoothstep(0.18, 0.72, u)
			kurir.global_transform = asal_tf.interpolate_with(tujuan_tf, gerak)
			terapkan_pose_duduk(gerak)
			kurir.visible = u < 0.76
		else:
			# MC melangkah & mengayunkan kaki naik ke jok motor
			var tf := asal_tf.interpolate_with(tujuan_tf, s)
			tf.origin.y += sin(s * PI) * 0.24
			kurir.global_transform = tf
			terapkan_pose_duduk(s)
		if u >= 1.0:
			transisi = Transisi.DIAM
			dikendarai = true
			if pintu_kiri != null:
				pintu_kiri.rotation.y = 0.0
			if jenis == 0:
				kurir.visible = false
				kurir.process_mode = Node.PROCESS_MODE_DISABLED
			else:
				kurir.global_transform = kursi.global_transform
				terapkan_pose_duduk(1.0)
	elif transisi == Transisi.TURUN:
		if jenis == 0:
			var buka := smoothstep(0.0, 0.30, u) * (1.0 - smoothstep(0.68, 1.0, u))
			if pintu_kiri != null:
				pintu_kiri.rotation.y = -1.08 * buka
			var gerak := smoothstep(0.22, 0.78, u)
			kurir.visible = u > 0.16
			kurir.global_transform = asal_tf.interpolate_with(tujuan_tf, gerak)
			terapkan_pose_duduk(1.0 - gerak)
		else:
			var tf := asal_tf.interpolate_with(tujuan_tf, s)
			tf.origin.y += sin(s * PI) * 0.20
			kurir.global_transform = tf
			terapkan_pose_duduk(1.0 - s)
		if u >= 1.0:
			transisi = Transisi.DIAM
			if pintu_kiri != null:
				pintu_kiri.rotation.y = 0.0
			kurir.global_transform = Transform3D(Basis.IDENTITY, tujuan_tf.origin)
			kurir.model.rotation = Vector3(0, rotation.y + PI, 0)
			kurir.velocity = Vector3.ZERO
			kurir.visible = true
			kurir.model.visible = true
			if kurir_skel != null:
				kurir_skel.reset_bone_poses()
			if kurir.tree != null:
				kurir.tree.active = true
			if kurir_col != null:
				kurir_col.disabled = false
			kurir.process_mode = Node.PROCESS_MODE_INHERIT
			kurir.set("sedang_mengemudi", false)
			var cam_kurir := kurir.arm.get_child(0) as Camera3D
			if cam_kurir != null:
				cam_kurir.current = true

func putar_tulang(nama: String, euler: Vector3) -> void:
	if kurir_skel == null:
		return
	var idx := kurir_skel.find_bone(nama)
	if idx < 0:
		return
	var rest_q := kurir_skel.get_bone_rest(idx).basis.get_rotation_quaternion()
	kurir_skel.set_bone_pose_rotation(idx, rest_q * Quaternion.from_euler(euler))

func terapkan_pose_duduk(bobot := 1.0) -> void:
	if kurir_skel == null:
		return
	kurir_skel.reset_bone_poses()
	var w := clampf(bobot, 0.0, 1.0)
	if w <= 0.001:
		return
	putar_tulang("mixamorig_Spine", Vector3(0.16, 0.0, 0.0) * w)
	putar_tulang("mixamorig_Spine1", Vector3(0.14, 0.0, 0.0) * w)
	putar_tulang("mixamorig_LeftUpLeg", Vector3(1.18, 0.0, -0.40) * w)
	putar_tulang("mixamorig_RightUpLeg", Vector3(1.18, 0.0, 0.40) * w)
	putar_tulang("mixamorig_LeftLeg", Vector3(-1.26, 0.0, 0.0) * w)
	putar_tulang("mixamorig_RightLeg", Vector3(-1.26, 0.0, 0.0) * w)
	putar_tulang("mixamorig_LeftArm", Vector3(-0.14, 0.0, 1.18) * w)
	putar_tulang("mixamorig_RightArm", Vector3(-0.14, 0.0, -1.18) * w)
	putar_tulang("mixamorig_LeftForeArm", Vector3(0.0, 0.0, 0.16) * w)
	putar_tulang("mixamorig_RightForeArm", Vector3(0.0, 0.0, -0.16) * w)

func proses_mengemudi(dt: float) -> void:
	var gas := gas_uji
	var belok := 0.0
	var rem_tangan := false
	var joy_id: int = int(kurir.get("joy_id"))

	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		gas += 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		gas -= 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		belok += 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		belok -= 1.0
	if Input.is_physical_key_pressed(KEY_SPACE):
		rem_tangan = true

	if joy_id >= 0:
		var rt := Input.get_joy_axis(joy_id, JOY_AXIS_TRIGGER_RIGHT)
		var lt := Input.get_joy_axis(joy_id, JOY_AXIS_TRIGGER_LEFT)
		if rt > 0.08 or lt > 0.08:
			gas = rt - lt
		var lx := Input.get_joy_axis(joy_id, JOY_AXIS_LEFT_X)
		if absf(lx) > 0.15:
			belok = -lx
		var rx := Input.get_joy_axis(joy_id, JOY_AXIS_RIGHT_X)
		var ry := Input.get_joy_axis(joy_id, JOY_AXIS_RIGHT_Y)
		if absf(rx) > 0.15:
			cam_yaw -= rx * 2.2 * dt
		if absf(ry) > 0.15:
			cam_pitch = clampf(cam_pitch - ry * 1.5 * dt, -0.65, 0.25)
		if Input.is_joy_button_pressed(joy_id, JOY_BUTTON_A):
			rem_tangan = true

	var laju_maju := linear_velocity.dot(global_transform.basis.z)
	var laju := linear_velocity.length()
	var batas_laju := 11.5 if jenis == 0 else 10.5
	var daya := 1450.0 if jenis == 0 else 540.0

	if rem_tangan:
		engine_force = 0.0
		brake = 30.0
	elif absf(gas) > 0.05:
		# Rem dulu bila arah gas berlawanan arah gerak
		if gas * laju_maju < -0.6:
			engine_force = 0.0
			brake = 24.0
		else:
			brake = 0.0
			engine_force = gas * daya if laju < batas_laju else 0.0
	else:
		engine_force = 0.0
		brake = 3.5

	var sudut_maks := (0.46 if jenis == 0 else 0.52) / (1.0 + laju * 0.06)
	steering = move_toward(steering, belok * sudut_maks, dt * 3.8)
	if jenis == 1:
		visual.rotation.z = lerpf(visual.rotation.z, -steering * clampf(laju / 6.5, 0.0, 1.0) * 0.36, minf(dt * 8.0, 1.0))

	lampu_rem_mat.emission_energy_multiplier = 3.2 if (brake > 6.0 or gas < -0.1) else 1.1

	# Kamera mengikuti kendaraan secara lembut
	if absf(laju) > 0.5:
		cam_yaw = lerp_angle(cam_yaw, 0.0, minf(dt * 1.6, 1.0))
	rig_cam.rotation.y = PI + cam_yaw
	arm_cam.rotation.x = cam_pitch

	# Jaga posisi kurir tetap ikut kendaraan (di motor: duduk di kursi & ikut miring halus)
	if jenis == 1:
		kurir.global_transform = kursi.global_transform
		kurir.velocity = Vector3.ZERO
	else:
		kurir.global_position = global_position + Vector3.UP * 0.5

	# Audio mesin dinamis
	var pitch_dasar := 0.92 if jenis == 0 else 1.28
	audio_mesin.pitch_scale = pitch_dasar + laju * 0.095 + absf(gas) * 0.12
	audio_mesin.volume_db = move_toward(audio_mesin.volume_db, -18.0 + minf(laju * 0.8, 6.0), dt * 40.0)

	# Update HUD mengemudi
	var kualitas := get_node_or_null("../../../Kualitas")
	var hint: Label = kurir.get("hint")
	if hint != null and kualitas != null:
		var kmh := roundi(laju * 3.6)
		var pakai_gp := bool(kurir.get("pakai_gamepad"))
		var teks_k := "RT/LT Gas-Rem  /  LS Setir  /  A Rem Tangan  /  X Turun" if pakai_gp else "W/S Gas-Rem  /  A/D Setir  /  Spasi Rem  /  E Turun"
		hint.text = "%s  /  %d km/j  /  F3 %s" % [teks_k, kmh, kualitas.indikator]
