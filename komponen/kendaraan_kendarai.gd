extends VehicleBody3D
## Kendaraan VehicleBody3D (Mobil Listrik / Motor Listrik) dengan mesh Blender 5.3,
## suspensi & roda VehicleWheel3D, animasi naik/turun, lampu sorot depan, cipratan ban,
## klakson, dan umpan balik tabrakan realistis (suara, getar kamera, rumble gamepad).

const KERUSAKAN := preload("res://komponen/destructible/kerusakan_kendaraan.gd")
const KIT := preload("res://bentuk.gd")
const MODEL_KENDARAAN := preload("res://assets/vehicles/kendaraan_cyber.glb")
const SHADER_BODI := preload("res://material/bodi_kendaraan.gdshader")
const NOISE_DETAIL := preload("res://material/GenanganNoise.tres")
const MESIN := preload("res://komponen/suara_mesin.gd")
const SUARA_TABRAK := preload("res://assets/audio/braga/tabrak.ogg")
const SUARA_KLAKSON := preload("res://assets/audio/braga/klakson.ogg")
const SUARA_PINTU := preload("res://assets/audio/braga/pintu.ogg")
const SUARA_REM := preload("res://assets/audio/braga/rem_basah.ogg")
const FONT_CYBER := preload("res://assets/fonts/ChakraPetch-Bold.ttf")
const BATAS_MAJU := [17.0, 18.0, 14.8] # m/s, urutan jenis kendaraan
const DAYA_MOTOR := [2050.0, 900.0, 2350.0]

@export_enum("Mobil Listrik", "Motor Listrik", "Angkot Listrik") var jenis := 0
@export var warna_bodi := "2a6d85"
@export var warna_aksen := "42fff0"
@export var label_trayek := "03  BRAGA"

enum Transisi { DIAM, NAIK, TURUN }

var adalah_bajak := false
var visual := Node3D.new()
var kursi := Node3D.new()
var pintu_kiri: Node3D
var setir_mobil: Node3D
var stang_motor: Node3D
var sudut_stang := 0.0
var belok_uji := 0.0
var rig_cam := Node3D.new()
var arm_cam := SpringArm3D.new()
var cam := Camera3D.new()
var audio_mesin := MESIN.new()
var audio_sfx := AudioStreamPlayer3D.new()
var audio_klakson := AudioStreamPlayer3D.new()
var lampu_rem_mat: StandardMaterial3D
var lampu_sorot: SpotLight3D
var cipratan: GPUParticles3D
var percikan: GPUParticles3D
var jeda_rem_sfx := 0.0
var kurir: CharacterBody3D
var kurir_col: CollisionShape3D
var kurir_skel: Skeleton3D
var cuaca_hujan: GPUParticles3D

var dikendarai := false
var transisi := Transisi.DIAM
var t_transisi := 0.0
var dur_transisi := 0.55
var asal_tf := Transform3D.IDENTITY
var tujuan_tf := Transform3D.IDENTITY
var cam_yaw := 0.0
var cam_pitch := -0.18
var jeda_interaksi := 0.0
var jeda_tabrak := 0.0
var titik_kontak_terakhir := Vector3.INF
var getar_kamera := 0.0
var vel_lalu := Vector3.ZERO
var gas_uji := 0.0
var gas_halus := 0.0
var interaksi_ditahan := false
var minta_turun := false
var waktu_lihat := 0.0
var waktu_pesan_turun := 0.0
var kerusakan: Node
var pintu_bunyi_tutup := false
var indeks_pose: Dictionary = {}
var sisi_naik := 1.0
var pose_mobil_asal: Array[Quaternion] = []
var pose_mobil_duduk: Array[Quaternion] = []
var pose_motor_asal: Array[Quaternion] = []

static var prompt_layer: CanvasLayer
static var prompt_label: Label
static var pemilik_prompt: Node
static var daftar_bajak: Array[Node] = []

static func interaksi_misi_aktif(pemain: Node) -> bool:
	var sistem := pemain.get_tree().get_first_node_in_group("sistem_gig")
	return sistem != null and bool(sistem.call("interaksi_misi_tersedia"))

static func bisa_dijangkau(pemain: CharacterBody3D, kend: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(pemain.global_position + Vector3.UP * 0.85, kend.global_position + Vector3.UP * 0.85, 1, [pemain.get_rid()])
	var hit := kend.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or hit.get("collider") == kend

static func atur_prompt(pemilik: Node, teks: String, tampil: bool) -> void:
	if prompt_label == null or not is_instance_valid(prompt_label):
		return
	if tampil:
		pemilik_prompt = pemilik
		prompt_label.text = teks
		prompt_label.visible = true
	elif pemilik_prompt == pemilik:
		pemilik_prompt = null
		prompt_label.visible = false

static func daftarkan_bajak(kend: Node) -> void:
	daftar_bajak.append(kend)
	while daftar_bajak.size() > 2:
		var lama := daftar_bajak[0]
		if not is_instance_valid(lama):
			daftar_bajak.remove_at(0)
			continue
		if bool(lama.get("dikendarai")) or int(lama.get("transisi")) != Transisi.DIAM:
			if daftar_bajak.size() > 3:
				daftar_bajak.remove_at(0)
			else:
				break
		else:
			daftar_bajak.remove_at(0)
			lama.queue_free()

func _ready() -> void:
	continuous_cd = true
	collision_layer = 1
	collision_mask = 1
	contact_monitor = true
	max_contacts_reported = 6
	body_entered.connect(_on_body_entered)

	kurir = get_node_or_null("../../../MC") as CharacterBody3D
	if kurir == null and get_parent() != null:
		kurir = get_parent().get_node_or_null("MC") as CharacterBody3D
	if kurir == null and get_tree() != null and get_tree().current_scene != null:
		kurir = get_tree().current_scene.get_node_or_null("MC") as CharacterBody3D
	cuaca_hujan = get_node_or_null("../../../Cuaca/Hujan") as GPUParticles3D
	if cuaca_hujan == null and get_tree() != null and get_tree().current_scene != null:
		cuaca_hujan = get_tree().current_scene.get_node_or_null("Cuaca/Hujan") as GPUParticles3D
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

	var bagian := ekstrak_mesh()
	if jenis == 0:
		bangun_mobil(bagian)
	elif jenis == 1:
		bangun_motor(bagian)
	else:
		bangun_angkot(bagian)

	# Kamera mengemudi
	rig_cam.name = "RigKamera"
	rig_cam.position = Vector3(0, 1.55 if jenis == 0 else (1.35 if jenis == 1 else 2.05), 0)
	add_child(rig_cam)
	arm_cam.spring_length = 4.6 if jenis == 0 else (3.4 if jenis == 1 else 5.4)
	arm_cam.rotation.x = cam_pitch
	arm_cam.margin = 0.15
	var s := SphereShape3D.new()
	s.radius = 0.14
	arm_cam.shape = s
	rig_cam.add_child(arm_cam)
	cam.fov = 68.0
	cam.near = 0.05
	cam.current = false
	arm_cam.add_child(cam)

	# Audio mesin & SFX fisik (tabrak, klakson, pintu)
	audio_mesin.name = "SuaraMesin"
	audio_mesin.unit_size = 3.5
	audio_mesin.max_distance = 22.0
	audio_mesin.volume_db = -60.0
	add_child(audio_mesin)
	audio_mesin.atur_jenis(jenis)

	audio_sfx.name = "SuaraFisik"
	audio_sfx.unit_size = 4.0
	audio_sfx.max_distance = 24.0
	add_child(audio_sfx)

	# Pemutar terpisah: klakson panjang tidak dipotong rem atau benturan.
	audio_klakson.name = "SuaraKlakson"
	var horn := SUARA_KLAKSON.duplicate() as AudioStreamOggVorbis
	horn.loop = true
	audio_klakson.stream = horn
	audio_klakson.unit_size = 4.0
	audio_klakson.max_distance = 24.0
	audio_klakson.volume_db = -60.0
	audio_klakson.pitch_scale = 1.0 if jenis == 0 else (1.24 if jenis == 1 else 0.82)
	add_child(audio_klakson)

	buat_cipratan_ban()
	buat_percikan_tabrak()
	var bayangan := KIT.new()
	add_child(bayangan)
	if jenis == 0:
		bayangan.shadow(2.15, 3.95)
	elif jenis == 1:
		bayangan.shadow(0.92, 2.05)
	else:
		bayangan.shadow(2.2, 4.1)
	pastikan_prompt_hud()

func ekstrak_mesh() -> Dictionary:
	var src := MODEL_KENDARAAN.instantiate()
	var hasil := {}
	for nama in ["MobilBodi", "MobilPintuKiri", "MobilInterior", "MobilSetir", "MotorBodi", "MotorStang", "AngkotBodi", "RodaMobil", "RodaMotor"]:
		var node := src.find_child(nama, true, false) as MeshInstance3D
		if node != null and node.mesh != null:
			hasil[nama] = node.mesh
	src.free()
	return hasil

func siapkan_material_mesh(mi: MeshInstance3D) -> void:
	if mi.mesh == null:
		return
	for i in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(i)
		if m == null:
			continue
		var nama := m.resource_name
		var dup := m.duplicate() as StandardMaterial3D
		if dup == null:
			continue
		if nama == "Bodi":
			var sb := ShaderMaterial.new()
			sb.shader = SHADER_BODI
			sb.set_shader_parameter("peta_detail", NOISE_DETAIL)
			sb.set_shader_parameter("warna_bodi", Color(warna_bodi))
			sb.set_shader_parameter("logam", 0.56)
			sb.set_shader_parameter("kasar", 0.18)
			sb.set_shader_parameter("livery_angkot", 1.0 if jenis == 2 else 0.0)
			mi.set_surface_override_material(i, sb)
			continue
		elif nama == "Aksen":
			dup.albedo_color = Color(warna_aksen)
			dup.emission_enabled = true
			dup.emission = Color(warna_aksen)
			dup.emission_energy_multiplier = 2.2
		elif nama == "Kaca" and jenis == 0:
			dup.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			dup.albedo_color = Color(0.10, 0.17, 0.21, 0.38)
			dup.metallic = 0.12
			dup.roughness = 0.12
			dup.metallic_specular = 0.90
			dup.clearcoat_enabled = true
			dup.clearcoat = 0.85
			dup.clearcoat_roughness = 0.06
		elif nama == "Kaca":
			dup.metallic_specular = 0.90
			dup.clearcoat_enabled = true
			dup.clearcoat = 0.85
			dup.clearcoat_roughness = 0.06
		elif nama == "Rem":
			if lampu_rem_mat == null:
				lampu_rem_mat = dup
			dup = lampu_rem_mat
		mi.set_surface_override_material(i, dup)

func pasang_mesh(induk: Node3D, mesh: Mesh, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	siapkan_material_mesh(mi)
	induk.add_child(mi)
	return mi

func tambah_roda(nama: String, pos: Vector3, radius: float, setir: bool, traksi: bool, stiffness: float, mesh_roda: Mesh) -> void:
	var w := VehicleWheel3D.new()
	w.name = nama
	w.position = pos
	w.use_as_steering = setir
	w.use_as_traction = traksi
	w.wheel_radius = radius
	w.wheel_rest_length = 0.13 if jenis == 0 else 0.10
	w.suspension_travel = 0.17 if jenis == 0 else 0.12
	w.suspension_stiffness = stiffness
	w.damping_compression = 3.4
	w.damping_relaxation = 4.0
	w.wheel_friction_slip = 3.8
	w.wheel_roll_influence = 0.06
	add_child(w)
	if mesh_roda != null:
		pasang_mesh(w, mesh_roda)

func buat_lampu_sorot(pos: Vector3, jangkauan: float, energi: float, induk: Node3D = null, rot := Vector3(-0.14, PI, 0)) -> void:
	lampu_sorot = SpotLight3D.new()
	lampu_sorot.position = pos
	lampu_sorot.rotation = rot
	lampu_sorot.light_color = Color("fff0d4")
	lampu_sorot.light_energy = energi
	lampu_sorot.spot_range = jangkauan
	lampu_sorot.spot_angle = 38.0
	lampu_sorot.spot_attenuation = 1.4
	lampu_sorot.shadow_enabled = false
	lampu_sorot.light_volumetric_fog_energy = 0.0
	lampu_sorot.visible = false
	if induk != null:
		induk.add_child(lampu_sorot)
	else:
		add_child(lampu_sorot)

func buat_cipratan_ban() -> void:
	cipratan = GPUParticles3D.new()
	cipratan.name = "CipratanBan"
	cipratan.position = Vector3(0, 0.18, -1.25 if jenis == 0 else (-0.78 if jenis == 1 else -1.30))
	cipratan.amount = 18
	cipratan.lifetime = 0.35
	cipratan.emitting = false
	cipratan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.65 if jenis != 1 else 0.12, 0.05, 0.1)
	pm.direction = Vector3(0, 0.65, -1.0)
	pm.spread = 28.0
	pm.initial_velocity_min = 1.2
	pm.initial_velocity_max = 2.6
	pm.gravity = Vector3(0, -6.0, 0)
	cipratan.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.75, 0.85, 0.95, 0.35)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = sm
	cipratan.draw_pass_1 = q
	add_child(cipratan)

func buat_percikan_tabrak() -> void:
	percikan = GPUParticles3D.new()
	percikan.name = "PercikanTabrak"
	percikan.position = Vector3(0, 0.55 if jenis != 2 else 0.62, 1.35 if jenis == 0 else (0.72 if jenis == 1 else 1.55))
	percikan.amount = 10
	percikan.lifetime = 0.28
	percikan.one_shot = true
	percikan.explosiveness = 0.92
	percikan.emitting = false
	percikan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0.6, 0.3)
	pm.spread = 80.0
	pm.initial_velocity_min = 2.5
	pm.initial_velocity_max = 5.5
	pm.gravity = Vector3(0, -11.0, 0)
	percikan.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.055, 0.055)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color("ffcf66")
	sm.emission_enabled = true
	sm.emission = Color("ff9e33")
	sm.emission_energy_multiplier = 4.0
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = sm
	percikan.draw_pass_1 = q
	add_child(percikan)

func bangun_mobil(bagian: Dictionary) -> void:
	mass = 680.0
	angular_damp = 1.8
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.35, 0)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.56, 0.84, 3.26)
	col.shape = shape
	col.position = Vector3(0, 0.78, 0)
	add_child(col)

	pasang_mesh(visual, bagian.get("MobilBodi"))
	var interior := pasang_mesh(visual, bagian.get("MobilInterior"))
	interior.name = "InteriorMobil"
	interior.visibility_range_end = 24.0
	interior.visibility_range_end_margin = 3.0
	setir_mobil = Node3D.new()
	setir_mobil.name = "PorosSetir"
	setir_mobil.position = Vector3(0.31, 0.84, 0.08)
	setir_mobil.rotation.x = -0.22
	visual.add_child(setir_mobil)
	var mesh_setir := pasang_mesh(setir_mobil, bagian.get("MobilSetir"))
	mesh_setir.visibility_range_end = 24.0
	mesh_setir.visibility_range_end_margin = 3.0
	pintu_kiri = Node3D.new()
	pintu_kiri.name = "PintuKiri"
	pintu_kiri.position = Vector3(0.78, 0.58, 0.58)
	visual.add_child(pintu_kiri)
	pasang_mesh(pintu_kiri, bagian.get("MobilPintuKiri"))

	# Root karakter di bawah bantalan: panggul rig berada 0,865 m dari root.
	kursi.position = Vector3(0.32, -0.365, -0.28)
	kursi.rotation = Vector3(0, PI, 0)
	buat_lampu_sorot(Vector3(0, 0.72, 1.68), 18.0, 3.0)

	var rm: Mesh = bagian.get("RodaMobil")
	tambah_roda("RodaFL", Vector3(0.78, 0.44, 1.04), 0.32, true, true, 56.0, rm)
	tambah_roda("RodaFR", Vector3(-0.78, 0.44, 1.04), 0.32, true, true, 56.0, rm)
	tambah_roda("RodaRL", Vector3(0.78, 0.44, -1.04), 0.32, false, true, 56.0, rm)
	tambah_roda("RodaRR", Vector3(-0.78, 0.44, -1.04), 0.32, false, true, 56.0, rm)

func bangun_motor(bagian: Dictionary) -> void:
	mass = 210.0
	angular_damp = 4.5
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.35, 0)
	axis_lock_angular_x = true
	axis_lock_angular_z = true

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.56, 0.72, 1.72)
	col.shape = shape
	col.position = Vector3(0, 0.72, 0)
	add_child(col)

	pasang_mesh(visual, bagian.get("MotorBodi"))
	var stang_poros := Node3D.new()
	stang_poros.name = "PorosStang"
	stang_poros.position = Vector3(0.0, 0.94, 0.46)
	stang_poros.rotation.x = -0.18
	visual.add_child(stang_poros)
	stang_motor = Node3D.new()
	stang_motor.name = "StangMotor"
	stang_poros.add_child(stang_motor)
	pasang_mesh(stang_motor, bagian.get("MotorStang"))
	kursi.position = Vector3(0, 0.06, -0.14)
	kursi.rotation = Vector3(0, PI, 0)
	buat_lampu_sorot(Vector3(0, -0.04, 0.22), 14.0, 2.5, stang_motor, Vector3(0.04, PI, 0))

	var rm: Mesh = bagian.get("RodaMotor")
	tambah_roda("RodaDepan", Vector3(0, 0.36, 0.62), 0.27, true, true, 75.0, rm)
	tambah_roda("RodaBelakang", Vector3(0, 0.36, -0.58), 0.27, false, true, 75.0, rm)

func bangun_angkot(bagian: Dictionary) -> void:
	mass = 920.0
	angular_damp = 2.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.40, 0)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.66, 1.45, 3.36)
	col.shape = shape
	col.position = Vector3(0, 0.92, 0)
	add_child(col)

	pasang_mesh(visual, bagian.get("AngkotBodi"))
	var papan := KIT.new()
	visual.add_child(papan)
	papan.words(0, 1.62, 1.62, label_trayek, 0.11, "aeffdb", papan.FONT_MONO)
	for sisi in [-1, 1]:
		papan.words(sisi * 0.84, 0.74, -0.45, "ANGKOT  LISTRIK", 0.104, "e5efdd").rotation.y = sisi * PI / 2

	kursi.position = Vector3(0.32, 0.30, 0.72)
	kursi.rotation = Vector3(0, PI, 0)
	buat_lampu_sorot(Vector3(0, 0.78, 1.72), 18.0, 3.0)

	var rm: Mesh = bagian.get("RodaMobil")
	tambah_roda("RodaFL", Vector3(0.76, 0.44, 1.06), 0.32, true, true, 62.0, rm)
	tambah_roda("RodaFR", Vector3(-0.76, 0.44, 1.06), 0.32, true, true, 62.0, rm)
	tambah_roda("RodaRL", Vector3(0.76, 0.44, -1.06), 0.32, false, true, 62.0, rm)
	tambah_roda("RodaRR", Vector3(-0.76, 0.44, -1.06), 0.32, false, true, 62.0, rm)

func pastikan_prompt_hud() -> void:
	if prompt_layer != null and is_instance_valid(prompt_layer):
		return
	prompt_layer = CanvasLayer.new()
	prompt_layer.name = "PromptKendaraanHUD"
	prompt_label = Label.new()
	prompt_label.theme = load("res://ui/tema_cyber.gd").dapatkan_tema()
	prompt_label.theme_type_variation = &"TeksDialog"
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.031, 0.055, 0.106, 0.80)
	bg.set_corner_radius_all(3)
	bg.border_width_left = 2
	bg.border_width_top = 1
	bg.border_width_right = 1
	bg.border_width_bottom = 1
	bg.border_color = Color("00E5FF")
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		bg.set_content_margin(side, 14 if side < 2 else 6)
	prompt_label.add_theme_stylebox_override("normal", bg)
	prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	prompt_label.offset_top = -86
	prompt_label.offset_bottom = -58
	prompt_label.visible = false
	prompt_layer.add_child(prompt_label)
	get_tree().root.call_deferred("add_child", prompt_layer)

func _on_body_entered(body: Node) -> void:
	if jeda_tabrak > 0.0 or body == kurir:
		return
	var lain := body as RigidBody3D
	var kendaraan_lain := lain != null and (lain.get("jenis") != null or lain.has_method("sudah_diam"))
	# Kendaraan yang diam hanya bereaksi bila ditabrak kendaraan lain; kendaraan yang dikendarai juga bereaksi pada dinding.
	if not dikendarai and not kendaraan_lain:
		return
	var dv := (vel_lalu - linear_velocity).length()
	var laju_tabrak := maxf(dv, vel_lalu.length() * 0.45)
	if not dikendarai:
		laju_tabrak = dv
	if laju_tabrak <= 1.25:
		return
	var massa_lain := lain.mass if kendaraan_lain else 0.0
	picu_tabrakan(laju_tabrak, massa_lain, titik_kontak_terakhir)
	if dikendarai and jenis == 1 and laju_tabrak > 7.0 and (kendaraan_lain or laju_tabrak > 9.0):
		lempar_pengemudi(laju_tabrak)

func terima_hentakan_ringan(kuat: float) -> void:
	var k := clampf(kuat, 0.1, 1.0)
	getar_kamera = maxf(getar_kamera, k * 0.075)
	var joy_id: int = int(kurir.get("joy_id")) if kurir != null else -1
	if joy_id >= 0:
		Input.start_joy_vibration(joy_id, k * 0.22, k * 0.35, 0.10)

# massa_lain > 0: tumbukan dengan kendaraan lain, kerusakan menurut perbandingan massa
# (motor yang ditabrak mobil rusak lebih parah dari mobilnya). titik: titik kontak dunia untuk percikan.
func picu_tabrakan(laju_bentur: float, massa_lain := 0.0, titik := Vector3.INF) -> void:
	if laju_bentur > 2.6 and jeda_tabrak <= 0.0:
		if kerusakan == null:
			kerusakan = get_node_or_null("KerusakanKendaraan")
			if kerusakan == null:
				kerusakan = KERUSAKAN.new()
				kerusakan.name = "KerusakanKendaraan"
				kerusakan.kelola_sendiri = false
				add_child(kerusakan)
		if not kerusakan.kelola_sendiri:
			var faktor := clampf(2.0 * massa_lain / (massa_lain + mass), 0.5, 1.8) if massa_lain > 0.0 else 1.0
			kerusakan.terima_rusak(clampf((laju_bentur - 2.0) * 6.5 * faktor, 10.0, 60.0 if massa_lain > 0.0 else 42.0))
	jeda_tabrak = 0.26
	var kuat := clampf((laju_bentur - 1.1) / 7.5, 0.14, 1.0)
	audio_sfx.stream = SUARA_TABRAK
	audio_sfx.volume_db = lerpf(-25.0, -14.5, kuat) # realistis & tidak berlebihan
	audio_sfx.pitch_scale = lerpf(1.06, 0.88, kuat)
	audio_sfx.play()
	getar_kamera = maxf(getar_kamera, kuat * 0.13)
	if laju_bentur > 3.2 and percikan != null:
		if titik.is_finite():
			percikan.global_position = titik
		percikan.restart()
		percikan.emitting = true
	var joy_id: int = int(kurir.get("joy_id")) if kurir != null else -1
	if joy_id >= 0:
		Input.start_joy_vibration(joy_id, kuat * 0.32, kuat * 0.62, 0.16)

# Tabrakan keras di motor: pengendara terlempar dari jok (kecepatan kendaraan terbawa), terluka, lalu bisa bangun.
func lempar_pengemudi(laju: float) -> void:
	if not dikendarai or transisi != Transisi.DIAM or kurir == null:
		return
	dikendarai = false
	minta_turun = false
	perbarui_klakson(false, 1.0)
	atur_prompt(self, "", false)
	engine_force = 0.0
	brake = 24.0
	visual.rotation.z = 0.0
	visual.rotation.x = 0.0
	sudut_stang = 0.0
	if stang_motor != null:
		stang_motor.rotation.y = 0.0
	cam.rotation.z = 0.0
	cipratan.emitting = false
	if lampu_sorot != null:
		lampu_sorot.visible = false
	var samping := global_basis.x * (1.0 if randf() < 0.5 else -1.0)
	var arah := -global_basis.z if linear_velocity.dot(-global_basis.z) >= 0.0 else global_basis.z
	kurir.global_transform = Transform3D(Basis.IDENTITY, global_position + samping * 0.8 + Vector3.UP * 0.9)
	kurir.model.rotation = Vector3(0, rotation.y + PI, 0)
	kurir.visible = true
	kurir.model.visible = true
	kurir.process_mode = Node.PROCESS_MODE_INHERIT
	if kurir.tree != null:
		kurir.tree.active = true
		kurir.tree.advance(0.0)
	elif is_instance_valid(kurir_skel):
		kurir_skel.reset_bone_poses()
	if kurir_col != null:
		kurir_col.disabled = false
	kurir.set("sedang_mengemudi", false)
	kurir.velocity = arah * minf(laju, 9.0) * 0.8 + samping * 2.5 + Vector3.UP * 3.2
	var cam_kurir := kurir.arm.get_child(0) as Camera3D
	if cam_kurir != null:
		cam_kurir.current = true
	kurir.call("terima_damage", clampf((laju - 6.0) * 5.0, 8.0, 55.0))
	jeda_interaksi = 0.8

func bunyikan_sfx(stream: AudioStream, db: float, pitch := 1.0) -> void:
	audio_sfx.stream = stream
	audio_sfx.volume_db = db
	audio_sfx.pitch_scale = pitch
	audio_sfx.play()

func perbarui_klakson(ditahan: bool, dt: float) -> void:
	if ditahan and not audio_klakson.playing:
		audio_klakson.volume_db = -35.0
		audio_klakson.play()
	audio_klakson.volume_db = move_toward(audio_klakson.volume_db, -16.5 if ditahan else -60.0, dt * 700.0)
	if not ditahan and audio_klakson.volume_db <= -59.0:
		audio_klakson.stop()

func _unhandled_input(e: InputEvent) -> void:
	if not dikendarai:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		waktu_lihat = 1.35
		cam_yaw -= e.screen_relative.x * 0.0028
		cam_pitch = clampf(cam_pitch - e.screen_relative.y * 0.0022, -0.65, 0.25)

func _process(_dt: float) -> void:
	if dikendarai and jenis <= 1 and transisi == Transisi.DIAM and kurir != null:
		if jenis == 1:
			var z_dasar := -0.17 if _adalah_male() else -0.14
			kursi.position.z = z_dasar + minf(absf(sudut_stang) * 0.20, 0.135)
		kurir.global_transform = transform_kursi()
		kurir.velocity = Vector3.ZERO
		terapkan_pose_duduk(1.0, clampf(sudut_stang / 0.55, -1.0, 1.0), clampf(-visual.rotation.z / 0.40, -1.0, 1.0))

func _physics_process(dt: float) -> void:
	jeda_interaksi = maxf(0.0, jeda_interaksi - dt)
	jeda_tabrak = maxf(0.0, jeda_tabrak - dt)
	if not dikendarai or transisi != Transisi.DIAM or kurir == null:
		perbarui_klakson(false, dt)
	jeda_rem_sfx = maxf(0.0, jeda_rem_sfx - dt)
	if kurir == null:
		return

	var joy_id: int = int(kurir.get("joy_id"))
	var ditahan := Input.is_physical_key_pressed(KEY_E)
	ditahan = ditahan or (joy_id >= 0 and Input.is_joy_button_pressed(joy_id, JOY_BUTTON_Y))
	var tekan_interaksi := ditahan and not interaksi_ditahan and jeda_interaksi <= 0.0 and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	interaksi_ditahan = ditahan

	if transisi != Transisi.DIAM:
		audio_mesin.perbarui(linear_velocity.length(), 0.0, dikendarai, dt, -12.0)
		proses_transisi(dt)
		vel_lalu = linear_velocity
		return

	if dikendarai:
		# Deteksi benturan mendadak dari perubahan kecepatan (termasuk menabrak dinding/kendaraan lain)
		var dv := (vel_lalu - linear_velocity).length()
		if dv > 2.2 and jeda_tabrak <= 0.0:
			picu_tabrakan(dv)
		if tekan_interaksi:
			minta_turun = not minta_turun
		proses_mengemudi(dt)
		if minta_turun and linear_velocity.length_squared() < 0.36:
			turun()
		elif minta_turun:
			atur_prompt(self, "Kendaraan mengerem untuk turun", true)
		elif waktu_pesan_turun > 0.0:
			waktu_pesan_turun = maxf(0.0, waktu_pesan_turun - dt)
		else:
			atur_prompt(self, "", false)
		vel_lalu = linear_velocity
		return

	# Mode parkir
	engine_force = 0.0
	brake = 4.5
	steering = move_toward(steering, 0.0, dt * 3.0)
	sudut_stang = move_toward(sudut_stang, 0.0, dt * 5.0)
	if stang_motor != null:
		stang_motor.rotation.y = sudut_stang
	visual.rotation.z = lerpf(visual.rotation.z, 0.0, minf(dt * 6.0, 1.0))
	visual.rotation.x = lerpf(visual.rotation.x, 0.0, minf(dt * 6.0, 1.0))
	cam.rotation.z = lerpf(cam.rotation.z, 0.0, minf(dt * 6.0, 1.0))
	cipratan.emitting = false
	audio_mesin.perbarui(0.0, 0.0, false, dt, -60.0)

	var dekat := not bool(kurir.get("sedang_mengemudi")) and global_position.distance_to(kurir.global_position) < 3.4 and not interaksi_misi_aktif(kurir) and bisa_dijangkau(kurir, self)
	if dekat:
		var nama_k := "Mobil Listrik" if jenis == 0 else ("Motor Listrik" if jenis == 1 else "Angkot Listrik")
		var pakai_gp := bool(kurir.get("pakai_gamepad"))
		atur_prompt(self, ("Tekan Y/△ untuk naik " if pakai_gp else "Tekan E untuk naik ") + nama_k, true)
		if tekan_interaksi:
			naik()
	else:
		atur_prompt(self, "", false)
	vel_lalu = linear_velocity

func batas_kecepatan() -> float:
	var batas: float = BATAS_MAJU[jenis]
	if kerusakan != null and kerusakan.tingkat_kerusakan() == 3:
		batas *= 0.72
	return batas

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if state.get_contact_count() > 0:
		titik_kontak_terakhir = state.get_contact_collider_position(0)
	if not dikendarai:
		return
	var v := state.linear_velocity
	var datar := Vector2(v.x, v.z)
	var batas: float = BATAS_MAJU[jenis]
	if datar.length_squared() > batas * batas:
		datar = datar.limit_length(batas)
		state.linear_velocity = Vector3(datar.x, v.y, datar.y)

func naik() -> void:
	if dikendarai or transisi != Transisi.DIAM:
		return
	_pastikan_skel_mc()
	jeda_interaksi = 0.55
	pintu_bunyi_tutup = false
	kurir.set("sedang_mengemudi", true)
	if kurir_col != null:
		kurir_col.disabled = true
	kurir.visible = true
	kurir.model.visible = true
	kurir.model.rotation = Vector3.ZERO
	if kurir.tree != null:
		kurir.tree.active = false
	asal_tf = Transform3D(kurir.global_basis.orthonormalized(), kurir.global_position)
	_sesuaikan_kursi_karakter()
	sisi_naik = 1.0 if to_local(asal_tf.origin).x >= 0.0 else -1.0
	tujuan_tf = transform_kursi()
	if jenis == 0:
		siapkan_pose_mobil()
	elif jenis == 1 and is_instance_valid(kurir_skel):
		pose_motor_asal.clear()
		for i in kurir_skel.get_bone_count():
			pose_motor_asal.append(kurir_skel.get_bone_pose_rotation(i))
	dur_transisi = 0.90 if jenis <= 1 else 0.55
	t_transisi = 0.0
	transisi = Transisi.NAIK
	cam_yaw = 0.0
	waktu_lihat = 0.0
	gas_halus = 0.0
	minta_turun = false
	cam_pitch = -0.18
	cam.current = true
	if lampu_sorot != null:
		lampu_sorot.visible = true
	if jenis != 1:
		bunyikan_sfx(SUARA_PINTU, -21.0, 1.12)
	audio_mesin.perbarui(0.0, 0.0, true, 0.016, -12.0)
	atur_prompt(self, "", false)

func turun() -> void:
	if not dikendarai or transisi != Transisi.DIAM:
		return
	_pastikan_skel_mc()
	if linear_velocity.length_squared() >= 0.36:
		minta_turun = true
		return
	var keluar := cari_tempat_turun()
	minta_turun = false
	if not keluar.is_finite():
		waktu_pesan_turun = 1.7
		atur_prompt(self, "Cari tempat yang lebih lapang untuk turun", true)
		return
	dikendarai = false
	perbarui_klakson(false, 1.0)
	atur_prompt(self, "", false)
	jeda_interaksi = 0.55
	pintu_bunyi_tutup = false
	engine_force = 0.0
	brake = 24.0
	visual.rotation.z = 0.0
	visual.rotation.x = 0.0
	sudut_stang = 0.0
	if stang_motor != null:
		stang_motor.rotation.y = 0.0
	cam.rotation.z = 0.0
	cipratan.emitting = false
	if lampu_sorot != null:
		lampu_sorot.visible = false
	if jenis != 1:
		bunyikan_sfx(SUARA_PINTU, -21.0, 1.12)
	asal_tf = transform_kursi()
	tujuan_tf = Transform3D(Basis(Vector3.UP, rotation.y + PI), keluar)
	kurir.visible = true
	kurir.model.visible = true
	kurir.process_mode = Node.PROCESS_MODE_INHERIT
	if kurir.tree != null:
		kurir.tree.active = false
	sisi_naik = 1.0 if to_local(keluar).x >= 0.0 else -1.0
	if jenis == 0 and is_instance_valid(kurir_skel) and pose_mobil_duduk.size() == kurir_skel.get_bone_count():
		for i in kurir_skel.get_bone_count():
			pose_mobil_duduk[i] = kurir_skel.get_bone_pose_rotation(i)
	dur_transisi = 0.82 if jenis <= 1 else 0.55
	t_transisi = 0.0
	transisi = Transisi.TURUN

func cari_tempat_turun() -> Vector3:
	var ruang := get_world_3d().direct_space_state
	var samping := global_basis.x.normalized()
	var belakang := -global_basis.z.normalized()
	var jarak := 1.05 if jenis == 1 else (1.55 if jenis == 2 else 1.45)
	var kecuali: Array[RID] = [get_rid(), kurir.get_rid()]
	var ruang_kurir := PhysicsShapeQueryParameters3D.new()
	ruang_kurir.shape = kurir_col.shape
	ruang_kurir.exclude = kecuali
	ruang_kurir.collision_mask = kurir.collision_mask
	for geser in [samping * jarak, -samping * jarak, belakang * (jarak + 1.0)]:
		var p: Vector3 = global_position + geser
		var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.8,
			p - Vector3.UP * 0.85, kurir.collision_mask, kecuali)
		var lantai := ruang.intersect_ray(ray)
		if lantai.is_empty() or lantai.normal.y < 0.65:
			continue
		var kaki: Vector3 = lantai.position + Vector3.UP * 0.045
		ruang_kurir.transform = Transform3D(Basis.IDENTITY, kaki + kurir_col.position)
		if ruang.intersect_shape(ruang_kurir, 1).is_empty():
			return kaki
	return Vector3.INF

func proses_transisi(dt: float) -> void:
	engine_force = 0.0
	brake = 24.0
	t_transisi += dt
	var u := clampf(t_transisi / dur_transisi, 0.0, 1.0)

	if transisi == Transisi.NAIK:
		if jenis != 1:
			var buka := smoothstep(0.0, 0.30, u) * (1.0 - smoothstep(0.82 if jenis == 0 else 0.68, 1.0, u))
			if pintu_kiri != null:
				pintu_kiri.rotation.y = -1.08 * buka
			if u >= 0.85 and not pintu_bunyi_tutup:
				pintu_bunyi_tutup = true
				bunyikan_sfx(SUARA_PINTU, -18.5, 0.94)
			if jenis == 0:
				pose_transisi_mobil(u, true)
			else:
				var gerak := smoothstep(0.18, 0.72, u)
				kurir.global_transform = asal_tf.interpolate_with(tujuan_tf, gerak)
				terapkan_pose_duduk(gerak)
			kurir.visible = jenis == 0 or u < 0.76
		else:
			pose_transisi_motor(u, true)
		if u >= 1.0:
			transisi = Transisi.DIAM
			dikendarai = true
			if pintu_kiri != null:
				pintu_kiri.rotation.y = 0.0
			if jenis == 2:
				kurir.visible = false
				kurir.process_mode = Node.PROCESS_MODE_DISABLED
			else:
				kurir.global_transform = transform_kursi()
				terapkan_pose_duduk(1.0)
	elif transisi == Transisi.TURUN:
		if jenis != 1:
			var buka := smoothstep(0.0, 0.30, u) * (1.0 - smoothstep(0.68, 1.0, u))
			if pintu_kiri != null:
				pintu_kiri.rotation.y = -1.08 * buka
			if u >= 0.85 and not pintu_bunyi_tutup:
				pintu_bunyi_tutup = true
				bunyikan_sfx(SUARA_PINTU, -18.5, 0.94)
			kurir.visible = jenis == 0 or u > 0.16
			if jenis == 0:
				pose_transisi_mobil(u, false)
			else:
				var gerak := smoothstep(0.22, 0.78, u)
				kurir.global_transform = asal_tf.interpolate_with(tujuan_tf, gerak)
				terapkan_pose_duduk(1.0 - gerak)
		else:
			pose_transisi_motor(u, false)
		if u >= 1.0:
			transisi = Transisi.DIAM
			if pintu_kiri != null:
				pintu_kiri.rotation.y = 0.0
			kurir.global_transform = Transform3D(Basis.IDENTITY, tujuan_tf.origin)
			kurir.model.rotation = Vector3(0, rotation.y + PI, 0)
			kurir.velocity = Vector3.ZERO
			kurir.visible = true
			kurir.model.visible = true
			if kurir.tree != null:
				kurir.tree.active = true
				kurir.tree.advance(0.0)
			elif is_instance_valid(kurir_skel):
				kurir_skel.reset_bone_poses()
			if kurir_col != null:
				kurir_col.disabled = false
			kurir.process_mode = Node.PROCESS_MODE_INHERIT
			kurir.set("sedang_mengemudi", false)
			var cam_kurir := kurir.arm.get_child(0) as Camera3D
			if cam_kurir != null:
				cam_kurir.current = true

func _adalah_male() -> bool:
	return kurir != null and int(kurir.get("jenis_karakter")) == 1

func _sesuaikan_kursi_karakter() -> void:
	var male := _adalah_male()
	if jenis == 0:
		kursi.position = Vector3(0.32, -0.52 if male else -0.39, -0.30 if male else -0.28)
	elif jenis == 1:
		kursi.position = Vector3(0.0, -0.02 if male else 0.06, -0.17 if male else -0.14)

func _pastikan_skel_mc() -> void:
	if kurir == null:
		return
	var badan := kurir.get("badan_aktif") as Node
	if kurir_skel == null or not is_instance_valid(kurir_skel) or (badan != null and not badan.is_ancestor_of(kurir_skel)):
		kurir_skel = null
		var akar: Node = badan if badan != null else kurir
		var skels := akar.find_children("*", "Skeleton3D", true, false)
		if not skels.is_empty():
			kurir_skel = skels[0] as Skeleton3D
			indeks_pose.clear()

func indeks_tulang(nama: String) -> int:
	_pastikan_skel_mc()
	if kurir_skel == null:
		return -1
	if not indeks_pose.has(nama):
		indeks_pose[nama] = kurir_skel.find_bone(nama)
	return int(indeks_pose[nama])

func transform_kursi() -> Transform3D:
	return Transform3D(kursi.global_basis.orthonormalized(), kursi.global_position)

func siapkan_pose_mobil() -> void:
	_pastikan_skel_mc()
	if kurir_skel == null:
		return
	pose_mobil_asal.clear()
	pose_mobil_duduk.clear()
	for i in kurir_skel.get_bone_count():
		pose_mobil_asal.append(kurir_skel.get_bone_pose_rotation(i))
	var tf := kurir.global_transform
	kurir.global_transform = transform_kursi()
	terapkan_pose_duduk(1.0)
	for i in kurir_skel.get_bone_count():
		pose_mobil_duduk.append(kurir_skel.get_bone_pose_rotation(i))
		kurir_skel.set_bone_pose_rotation(i, pose_mobil_asal[i])
	kurir.global_transform = tf

func interpolasi_basis_pose(a: Basis, b: Basis, bobot: float) -> Basis:
	# Jaga basis selalu orthonormal agar SpringArm3D kurir tidak mengirim skala
	# non-uniform dari bodi rusak ke Jolt Physics cast_motion.
	return a.orthonormalized().slerp(b.orthonormalized(), bobot)

func pose_transisi_mobil(u: float, masuk: bool) -> void:
	_pastikan_skel_mc()
	var t := u if masuk else 1.0 - u
	var luar := asal_tf if masuk else tujuan_tf
	var duduk := transform_kursi()
	# Merendah di luar bukaan, baru bergeser ke dalam setelah kepala muat.
	var samping := visual.to_global(Vector3(sisi_naik * 1.02, kursi.position.y - 0.04, kursi.position.z))
	var rendahkan := smoothstep(0.05, 0.38, t)
	var geser := smoothstep(0.40, 0.80, t)
	var posisi := luar.origin.lerp(samping, rendahkan).lerp(duduk.origin, geser)
	kurir.global_transform = Transform3D(interpolasi_basis_pose(luar.basis, duduk.basis, rendahkan), posisi)
	if is_instance_valid(kurir_skel) and not pose_mobil_duduk.is_empty():
		var bobot := smoothstep(0.04, 0.38, t)
		for i in kurir_skel.get_bone_count():
			kurir_skel.set_bone_pose_rotation(i, pose_mobil_asal[i].slerp(pose_mobil_duduk[i], bobot))

func pose_transisi_motor(u: float, naik_motor: bool) -> void:
	_pastikan_skel_mc()
	var t := u if naik_motor else 1.0 - u
	var lantai := asal_tf.origin if naik_motor else tujuan_tf.origin
	var sadel := transform_kursi()
	var samping := to_global(Vector3(sisi_naik * 0.62, 0.0, -0.14))
	samping.y = lantai.y
	var mendekat := smoothstep(0.0, 0.30, t)
	var menunggang := smoothstep(0.30, 1.0, t)
	var tf := Transform3D(interpolasi_basis_pose(lantai_tf_basis(naik_motor), sadel.basis, smoothstep(0.0, 0.65, t)), lantai.lerp(samping, mendekat).lerp(sadel.origin, menunggang))
	tf.origin.y += sin(menunggang * PI) * 0.13
	kurir.global_transform = tf
	terapkan_pose_duduk(1.0)
	# Kaki di seberang motor melintasi belakang jok, bukan menembus tangki.
	var ayun := sin(smoothstep(0.27, 0.96, t) * PI)
	var idx_upleg := -1
	var idx_leg := -1
	var idx_foot := -1
	if ayun > 0.01:
		var kiri := sisi_naik < 0.0
		var nama := "Left" if kiri else "Right"
		idx_upleg = indeks_tulang("mixamorig_" + nama + "UpLeg")
		idx_leg = indeks_tulang("mixamorig_" + nama + "Leg")
		idx_foot = indeks_tulang("mixamorig_" + nama + "Foot")
		var target := visual.to_global(Vector3(-sisi_naik * lerpf(0.38, 0.25, menunggang), 0.43 + ayun * 0.49, -0.18 - ayun * 0.25))
		var kutub := (kurir_skel.global_basis.inverse() * visual.global_basis * Vector3(-sisi_naik, 0.1, 0.5)).normalized()
		arahkan_lengan_ke_grip("mixamorig_"+nama+"UpLeg", "mixamorig_"+nama+"Leg", "mixamorig_"+nama+"Foot", target, ayun, kutub)
	if is_instance_valid(kurir_skel) and pose_motor_asal.size() == kurir_skel.get_bone_count():
		var w_pose := smoothstep(0.08, 0.88, t)
		for i in kurir_skel.get_bone_count():
			var w_i := maxf(w_pose, ayun) if (ayun > 0.01 and (i == idx_upleg or i == idx_leg or i == idx_foot)) else w_pose
			var q_target := kurir_skel.get_bone_pose_rotation(i)
			kurir_skel.set_bone_pose_rotation(i, pose_motor_asal[i].slerp(q_target, w_i))

func lantai_tf_basis(naik_motor: bool) -> Basis:
	return asal_tf.basis if naik_motor else tujuan_tf.basis

func putar_tulang(nama: String, euler: Vector3) -> void:
	if kurir_skel == null:
		return
	var idx := indeks_tulang(nama)
	if idx < 0:
		return
	var rest_q := kurir_skel.get_bone_rest(idx).basis.get_rotation_quaternion()
	kurir_skel.set_bone_pose_rotation(idx, rest_q * Quaternion.from_euler(euler))

func arahkan_lengan_ke_grip(nama_arm: String, nama_fore: String, nama_hand: String, target_global: Vector3, bobot: float, kutub := Vector3.ZERO) -> void:
	if kurir_skel == null:
		return
	var arm_idx := indeks_tulang(nama_arm)
	var fore_idx := indeks_tulang(nama_fore)
	var hand_idx := indeks_tulang(nama_hand)
	if arm_idx < 0 or fore_idx < 0 or hand_idx < 0:
		return

	var tgt := kurir_skel.to_local(target_global)
	var g_sh := kurir_skel.get_bone_global_pose(arm_idx)
	var g_el := kurir_skel.get_bone_global_pose(fore_idx)
	var g_ha := kurir_skel.get_bone_global_pose(hand_idx)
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

	# Vektor kutub siku: mengarah ke luar, ke bawah, dan ke belakang (-Z lokal skeleton)
	var pole := Vector3((1.0 if p_sh.x >= 0.0 else -1.0) * 0.55, -0.75, -0.40).normalized()
	if kutub != Vector3.ZERO:
		pole = kutub
	var ortho := pole - dir_d * pole.dot(dir_d)
	if ortho.length_squared() < 0.0001:
		ortho = Vector3.DOWN.cross(dir_d)
	ortho = ortho.normalized()

	var cos_a := clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0)
	var sin_a := sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	var p_el_target := p_sh + dir_d * (l1 * cos_a) + ortho * (l1 * sin_a)

	# Putar bahu sehingga lengan atas sejajar ke p_el_target
	var v1 := (p_el - p_sh).normalized()
	var v2 := (p_el_target - p_sh).normalized()
	var q_arm_delta := Quaternion(v1, v2)
	var par_arm := kurir_skel.get_bone_parent(arm_idx)
	var g_par_arm := kurir_skel.get_bone_global_pose(par_arm) if par_arm >= 0 else Transform3D.IDENTITY
	var b_arm_lokal := (g_par_arm.basis.inverse() * Basis(q_arm_delta) * g_sh.basis).orthonormalized()
	var q_arm_target := b_arm_lokal.get_rotation_quaternion()
	var q_arm_rest := kurir_skel.get_bone_rest(arm_idx).basis.get_rotation_quaternion()
	kurir_skel.set_bone_pose_rotation(arm_idx, q_arm_rest.slerp(q_arm_target, bobot) if bobot < 0.999 else q_arm_target)
	kurir_skel.force_update_bone_child_transform(arm_idx)

	# Putar siku sehingga pergelangan tangan tepat mencapai tgt
	var g_el2 := kurir_skel.get_bone_global_pose(fore_idx)
	var g_ha2 := kurir_skel.get_bone_global_pose(hand_idx)
	var vf1 := (g_ha2.origin - g_el2.origin).normalized()
	var vf2 := (tgt - g_el2.origin).normalized()
	var q_fore_delta := Quaternion(vf1, vf2)
	var g_arm2 := kurir_skel.get_bone_global_pose(arm_idx)
	var b_fore_lokal := (g_arm2.basis.inverse() * Basis(q_fore_delta) * g_el2.basis).orthonormalized()
	var q_fore_target := b_fore_lokal.get_rotation_quaternion()
	var q_fore_rest := kurir_skel.get_bone_rest(fore_idx).basis.get_rotation_quaternion()
	kurir_skel.set_bone_pose_rotation(fore_idx, q_fore_rest.slerp(q_fore_target, bobot) if bobot < 0.999 else q_fore_target)
	kurir_skel.force_update_bone_child_transform(fore_idx)

func arahkan_ujung(nama: String, ujung: String, arah_global: Vector3, bobot: float) -> void:
	var idx := indeks_tulang(nama)
	var tip := indeks_tulang(ujung)
	if idx < 0 or tip < 0:
		return
	var g := kurir_skel.get_bone_global_pose(idx)
	var arah := (kurir_skel.get_bone_global_pose(tip).origin - g.origin).normalized()
	var tujuan := (kurir_skel.global_basis.inverse() * arah_global).normalized()
	var induk := kurir_skel.get_bone_parent(idx)
	var lokal := kurir_skel.get_bone_global_pose(induk).basis.inverse() * Basis(Quaternion(arah, tujuan)) * g.basis
	kurir_skel.set_bone_pose_rotation(idx, kurir_skel.get_bone_pose_rotation(idx).slerp(lokal.orthonormalized().get_rotation_quaternion(), bobot))
	kurir_skel.force_update_bone_child_transform(idx)

func putar_tubuh_global(nama: String, sudut: float) -> void:
	var idx := indeks_tulang(nama)
	if idx < 0:
		return
	var g := kurir_skel.get_bone_global_pose(idx)
	var p := kurir_skel.get_bone_global_pose(kurir_skel.get_bone_parent(idx))
	var delta := Basis(Quaternion(visual.global_basis.y.normalized(), sudut))
	var lokal := p.basis.inverse() * kurir_skel.global_basis.inverse() * delta * kurir_skel.global_basis * g.basis
	kurir_skel.set_bone_pose_rotation(idx, lokal.orthonormalized().get_rotation_quaternion())
	kurir_skel.force_update_bone_child_transform(idx)

func tangan_motor(nama: String, sisi: float, bobot: float) -> void:
	var arah := (stang_motor.global_basis * Vector3(0, -0.15, 1)).normalized()
	var pegangan := stang_motor.to_global(Vector3(sisi * 0.26, 0.10, -0.09))
	var pergelangan := pegangan - arah * 0.055 + stang_motor.global_basis.y * 0.012
	var kutub := (kurir_skel.global_basis.inverse() * visual.global_basis * Vector3(sisi, -0.5, -0.25)).normalized()
	arahkan_lengan_ke_grip("mixamorig_"+nama+"Arm", "mixamorig_"+nama+"ForeArm", "mixamorig_"+nama+"Hand", pergelangan, bobot, kutub)
	var hand := indeks_tulang("mixamorig_"+nama+"Hand")
	if hand < 0:
		return
	var x := stang_motor.global_basis.x
	var target := (kurir_skel.global_basis.inverse() * Basis(x, arah, x.cross(arah))).orthonormalized()
	var induk := kurir_skel.get_bone_parent(hand)
	var lokal := kurir_skel.get_bone_global_pose(induk).basis.inverse() * target
	kurir_skel.set_bone_pose_rotation(hand, kurir_skel.get_bone_pose_rotation(hand).slerp(lokal.get_rotation_quaternion(), bobot))
	putar_tulang("mixamorig_"+nama+"HandIndex1", Vector3(0.65 * bobot, 0, 0))

func pose_pengemudi_mobil(w: float) -> void:
	putar_tulang("mixamorig_Spine", Vector3(-0.06, 0, 0) * w)
	putar_tulang("mixamorig_Spine1", Vector3(-0.03, 0, 0) * w)
	putar_tulang("mixamorig_Head", Vector3(0.06, 0, 0) * w)
	for info in [["Left", 1.0], ["Right", -1.0]]:
		var nama: String = info[0]
		var sisi: float = info[1]
		var kutub_kaki := (kurir_skel.global_basis.inverse() * visual.global_basis * Vector3(sisi * 0.15, 1, 0.2)).normalized()
		var kaki := visual.to_global(Vector3(0.32 + sisi * 0.095, 0.46, 0.40))
		arahkan_lengan_ke_grip("mixamorig_"+nama+"UpLeg", "mixamorig_"+nama+"Leg", "mixamorig_"+nama+"Foot", kaki, w, kutub_kaki)
		arahkan_ujung("mixamorig_"+nama+"Foot", "mixamorig_"+nama+"ToeBase", visual.global_basis * Vector3(0, -0.2, 1), w)
		# Posisi pukul 9 dan 3 berputar bersama poros setir; telapak mengitari rim.
		var arah := (setir_mobil.global_basis * Vector3(-sisi * 0.25, -0.15, 1)).normalized()
		var grip := setir_mobil.to_global(Vector3(sisi * 0.145, 0.045, 0))
		var target := grip - arah * 0.055
		var kutub := (kurir_skel.global_basis.inverse() * visual.global_basis * Vector3(sisi, -0.7, -0.2)).normalized()
		arahkan_lengan_ke_grip("mixamorig_"+nama+"Arm", "mixamorig_"+nama+"ForeArm", "mixamorig_"+nama+"Hand", target, w, kutub)
		var hand := indeks_tulang("mixamorig_"+nama+"Hand")
		if hand >= 0:
			var x := setir_mobil.global_basis.y.cross(arah).normalized()
			var basis_target := (kurir_skel.global_basis.inverse() * Basis(x, arah, x.cross(arah))).orthonormalized()
			var induk := kurir_skel.get_bone_parent(hand)
			var lokal := kurir_skel.get_bone_global_pose(induk).basis.inverse() * basis_target
			kurir_skel.set_bone_pose_rotation(hand, kurir_skel.get_bone_pose_rotation(hand).slerp(lokal.get_rotation_quaternion(), w))
		putar_tulang("mixamorig_"+nama+"HandIndex1", Vector3(0.7 * w, 0, 0))

func terapkan_pose_duduk(bobot := 1.0, belok := 0.0, miring := 0.0) -> void:
	_pastikan_skel_mc()
	if not is_instance_valid(kurir_skel):
		return
	kurir_skel.reset_bone_poses()
	var w := clampf(bobot, 0.0, 1.0)
	if w <= 0.001:
		return
	if jenis == 0 and setir_mobil != null:
		pose_pengemudi_mobil(w)
		return
	putar_tulang("mixamorig_Spine", Vector3(0.42 + absf(belok)*.08 if jenis == 1 else 0.16, 0.0 if jenis == 1 else belok * 0.10, -miring * 0.12) * w)
	putar_tulang("mixamorig_Spine1", Vector3(0.30 + absf(belok)*.04 if jenis == 1 else 0.14, 0.0 if jenis == 1 else belok * 0.10, -miring * 0.10) * w)
	putar_tulang("mixamorig_Head", Vector3(-0.14 if jenis == 1 else -0.08, belok * 0.32, -miring * 0.10) * w)
	putar_tulang("mixamorig_LeftUpLeg", Vector3(1.18, 0.0, -0.40) * w)
	putar_tulang("mixamorig_RightUpLeg", Vector3(1.18, 0.0, 0.40) * w)
	putar_tulang("mixamorig_LeftLeg", Vector3(-1.26, 0.0, 0.0) * w)
	putar_tulang("mixamorig_RightLeg", Vector3(-1.26, 0.0, 0.0) * w)
	if jenis == 1 and stang_motor != null:
		putar_tubuh_global("mixamorig_Spine", sudut_stang * .75 * w)
		for info in [["Left", 1.0],["Right", -1.0]]:
			var nama: String = info[0]
			var sisi: float = info[1]
			var kutub := (kurir_skel.global_basis.inverse() * visual.global_basis * Vector3(sisi * 0.8, 0.0, 1.0)).normalized()
			arahkan_lengan_ke_grip("mixamorig_"+nama+"UpLeg", "mixamorig_"+nama+"Leg", "mixamorig_"+nama+"Foot", visual.to_global(Vector3(sisi * 0.255, 0.43, -0.18)), w, kutub)
			arahkan_ujung("mixamorig_"+nama+"Foot", "mixamorig_"+nama+"ToeBase", visual.global_basis * Vector3(0, -0.1, 1), w)
			tangan_motor(nama, sisi, w)
	else:
		putar_tulang("mixamorig_LeftArm", Vector3(-0.14, 0.0, 1.18) * w)
		putar_tulang("mixamorig_RightArm", Vector3(-0.14, 0.0, -1.18) * w)
		putar_tulang("mixamorig_LeftForeArm", Vector3(0.0, 0.0, 0.16) * w)
		putar_tulang("mixamorig_RightForeArm", Vector3(0.0, 0.0, -0.16) * w)

func proses_mengemudi(dt: float) -> void:
	var gas := gas_uji
	var belok := belok_uji
	var rem_tangan := minta_turun
	var tekan_klakson := false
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
	if Input.is_physical_key_pressed(KEY_F):
		tekan_klakson = true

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
			waktu_lihat = 1.35
			cam_yaw -= rx * 2.2 * dt
		if absf(ry) > 0.15:
			cam_pitch = clampf(cam_pitch - ry * 1.5 * dt, -0.65, 0.25)
		if Input.is_joy_button_pressed(joy_id, JOY_BUTTON_A):
			rem_tangan = true
		if Input.is_joy_button_pressed(joy_id, JOY_BUTTON_B):
			tekan_klakson = true

	perbarui_klakson(tekan_klakson, dt)

	gas = clampf(gas, -1.0, 1.0)
	belok = clampf(belok, -1.0, 1.0)
	var laju_maju := linear_velocity.dot(global_transform.basis.z)
	var laju := linear_velocity.length()
	var batas_laju := batas_kecepatan()
	var daya: float = DAYA_MOTOR[jenis]
	if kerusakan != null and kerusakan.tingkat_kerusakan() == 3:
		daya *= 0.66

	if rem_tangan or gas * laju_maju < -0.6:
		gas_halus = 0.0
		engine_force = 0.0
		brake = 32.0 if rem_tangan else 24.0
	else:
		gas_halus = move_toward(gas_halus, gas, dt * (3.6 if absf(gas) > 0.05 else 5.0))
		var batas_arah := 4.2 if gas_halus < 0.0 else batas_laju
		var bobot := 1.0 - smoothstep(batas_arah * 0.80, batas_arah, absf(laju_maju))
		engine_force = gas_halus * daya * bobot
		brake = 1.2 if absf(gas) <= 0.05 else 0.0

	var sudut_maks := (0.48 if jenis == 0 else (0.54 if jenis == 1 else 0.46)) / (1.0 + laju * 0.065)
	steering = move_toward(steering, belok * sudut_maks, dt * 4.2)
	if setir_mobil != null:
		setir_mobil.rotation.z = lerpf(setir_mobil.rotation.z, -steering * 1.6, minf(dt * 9.0, 1.0))
	if jenis == 1:
		sudut_stang = lerpf(sudut_stang, steering * 1.25, minf(dt * 12.0, 1.0))
		if stang_motor != null:
			stang_motor.rotation.y = sudut_stang
		var faktor_laju := clampf(laju / 5.2, 0.0, 1.0)
		var target_roll := -steering * faktor_laju * 0.44
		var target_pitch := 0.045 if (rem_tangan or brake > 10.0) and laju > 2.0 else (-0.032 * gas if laju < 8.5 else 0.0)
		visual.rotation.z = lerpf(visual.rotation.z, target_roll, minf(dt * 8.5, 1.0))
		visual.rotation.x = lerpf(visual.rotation.x, target_pitch, minf(dt * 7.0, 1.0))
		cam.rotation.z = lerpf(cam.rotation.z, -visual.rotation.z * 0.16, minf(dt * 6.0, 1.0))
	else:
		# Body-roll & pitch halus pada mobil saat belok, akselerasi, dan pengereman
		var target_roll := steering * clampf(laju / 9.0, 0.0, 1.0) * 0.065
		var target_pitch := 0.028 if (rem_tangan or brake > 10.0) and laju > 2.0 else (-0.018 * gas if laju < 8.0 else 0.0)
		visual.rotation.z = lerpf(visual.rotation.z, target_roll, minf(dt * 6.0, 1.0))
		visual.rotation.x = lerpf(visual.rotation.x, target_pitch, minf(dt * 6.0, 1.0))
		cam.rotation.z = lerpf(cam.rotation.z, 0.0, minf(dt * 6.0, 1.0))

	if (rem_tangan or brake > 16.0) and laju > 3.2 and jeda_rem_sfx <= 0.0:
		jeda_rem_sfx = 0.55
		bunyikan_sfx(SUARA_REM, -22.0, randf_range(0.95, 1.06))

	if lampu_rem_mat != null:
		lampu_rem_mat.emission_energy_multiplier = 3.5 if (brake > 6.0 or gas < -0.1) else 1.2

	# Cipratan air di aspal basah saat melaju cukup cepat dan hujan aktif
	var hujan_aktif := cuaca_hujan != null and cuaca_hujan.emitting
	cipratan.emitting = hujan_aktif and laju > 2.4

	# Kamera dinamis: FOV melebar halus saat ngebut + micro-shake saat benturan
	cam.fov = lerpf(cam.fov, 68.0 + clampf(laju / batas_laju, 0.0, 1.0) * 7.0, minf(dt * 5.0, 1.0))
	waktu_lihat = maxf(0.0, waktu_lihat - dt)
	if laju > 0.5 and waktu_lihat <= 0.0:
		cam_yaw = lerp_angle(cam_yaw, 0.0, minf(dt * 1.4, 1.0))
	getar_kamera = move_toward(getar_kamera, 0.0, dt * 0.72)
	var g_off := Vector3(
		sin(Time.get_ticks_msec() * 0.07) * getar_kamera,
		cos(Time.get_ticks_msec() * 0.09) * getar_kamera * 0.7,
		0.0
	)
	rig_cam.position = Vector3(0, 1.55 if jenis == 0 else (1.35 if jenis == 1 else 2.05), 0) + g_off
	rig_cam.rotation.y = PI + cam_yaw
	arm_cam.rotation.x = cam_pitch

	if jenis <= 1:
		kurir.global_transform = transform_kursi()
		kurir.velocity = Vector3.ZERO
		terapkan_pose_duduk(1.0, clampf(sudut_stang / 0.55, -1.0, 1.0), clampf(-visual.rotation.z / 0.40, -1.0, 1.0))
	else:
		kurir.global_position = global_position + Vector3.UP * 0.5

	audio_mesin.perbarui(laju, gas_halus, true, dt, -12.0 + minf(laju * 0.8, 6.0))

	var kualitas := get_node_or_null("../../../Kualitas")
	if kualitas == null and get_parent() != null:
		kualitas = get_parent().get_node_or_null("Kualitas")
	var hint: Label = kurir.get("hint")
	if hint != null and kualitas != null:
		var kmh := roundi(Vector2(linear_velocity.x, linear_velocity.z).length() * 3.6)
		var kmh_maks := roundi(BATAS_MAJU[jenis] * 3.6)
		var pakai_gp := bool(kurir.get("pakai_gamepad"))
		var teks_k := "RT/LT Gas-Rem  /  LS Setir  /  A Rem  /  B Klakson  /  Y/△ Turun" if pakai_gp else "W/S Gas-Rem  /  A/D Setir  /  Spasi Rem  /  F Klakson  /  E Turun"
		var kondisi: String = "" if kerusakan == null else "  /  " + kerusakan.nama_kondisi()
		hint.text = "%s  /  %d km/j · maks %d%s  /  F3 %s" % [teks_k, kmh, kmh_maks, kondisi, kualitas.indikator]
