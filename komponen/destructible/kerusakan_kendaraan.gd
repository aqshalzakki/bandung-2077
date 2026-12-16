extends Node
## Sistem 3 tingkat kerusakan kendaraan (Mobil & Motor):
## 0 = Utuh, 1 = Penyok, 2 = Lampu & Kaca Pecah, 3 = Asap mesin.

const SUARA_KACA := preload("res://assets/audio/destructible/pecah_kaca.ogg")
const VFX := preload("res://komponen/vfx_tempur.gd")

@export var kelola_sendiri := true

var kend: RigidBody3D
var hp := 100.0
var tingkat := 0
var vel_lalu := Vector3.ZERO
var jeda_rusak := 0.0
var asap: GPUParticles3D
var sfx_kaca: AudioStreamPlayer3D
var mat_bodi: Array[StandardMaterial3D] = []
var warna_bodi_asal: Array[Color] = []
var mat_kaca: Array[StandardMaterial3D] = []
var mat_depan: Array[StandardMaterial3D] = []

func _ready() -> void:
	kend = get_parent() as RigidBody3D
	if kend == null:
		return
	_indeks_material()
	set_physics_process(kelola_sendiri)
	buat_asap_mesin()
	sfx_kaca = AudioStreamPlayer3D.new()
	sfx_kaca.stream = SUARA_KACA
	sfx_kaca.volume_db = -15.0
	sfx_kaca.unit_size = 4.0
	sfx_kaca.max_distance = 22.0
	kend.add_child(sfx_kaca)

func _indeks_material() -> void:
	if kend == null:
		return
	for mi in kend.find_children("*", "MeshInstance3D", true, false):
		var m_inst := mi as MeshInstance3D
		if m_inst == null or m_inst.mesh == null:
			continue
		for s in m_inst.mesh.get_surface_count():
			var base_m := m_inst.mesh.surface_get_material(s)
			if base_m == null:
				continue
			var rname := base_m.resource_name
			var ov := m_inst.get_surface_override_material(s) as StandardMaterial3D
			if ov == null and (rname == "Bodi" or rname == "Kaca" or rname == "Depan"):
				ov = base_m.duplicate() as StandardMaterial3D
				m_inst.set_surface_override_material(s, ov)
			if ov == null:
				continue
			if rname == "Bodi":
				mat_bodi.append(ov)
				warna_bodi_asal.append(ov.albedo_color)
			elif rname == "Kaca":
				mat_kaca.append(ov)
			elif rname == "Depan":
				mat_depan.append(ov)

func buat_asap_mesin() -> void:
	asap = GPUParticles3D.new()
	asap.name = "AsapMesin"
	var jenis := int(kend.get("jenis"))
	asap.position = Vector3(0.0, 0.90, 1.15 if jenis == 0 else 0.45)
	asap.amount = 20
	asap.lifetime = 1.15
	asap.emitting = false
	asap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.22
	pm.direction = Vector3(0, 1.0, -0.15)
	pm.spread = 24.0
	pm.initial_velocity_min = 0.7
	pm.initial_velocity_max = 1.6
	pm.gravity = Vector3(0, 0.35, 0)
	asap.process_material = pm

	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.22, 0.24, 0.28, 0.65), Color(0.15, 0.16, 0.19, 0.0)])
	var tex := GradientTexture2D.new()
	tex.width = 32
	tex.height = 32
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.95, 0.5)
	tex.gradient = grad
	var q := QuadMesh.new()
	q.size = Vector2(0.45, 0.45)
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = tex
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = sm
	asap.draw_pass_1 = q
	kend.add_child(asap)

func _physics_process(dt: float) -> void:
	if kend == null:
		return
	jeda_rusak = maxf(0.0, jeda_rusak - dt)
	var dv := (vel_lalu - kend.linear_velocity).length()
	if dv > 2.6 and jeda_rusak <= 0.0:
		jeda_rusak = 0.30
		terima_rusak(clampf((dv - 2.0) * 6.5, 10.0, 42.0))
	vel_lalu = kend.linear_velocity

func terima_rusak(nilai: float) -> void:
	hp = maxf(0.0, hp - nilai)
	var t_baru := 0
	if hp <= 15.0:
		t_baru = 3
	elif hp <= 40.0:
		t_baru = 2
	elif hp <= 70.0:
		t_baru = 1
	if t_baru > tingkat:
		tingkat = t_baru
		terapkan_tingkat()

func terapkan_tingkat() -> void:
	var vis := kend.get("visual") as Node3D
	if tingkat >= 1 and vis != null:
		# Penyok: kap/bodi memendek sedikit & cat tergores lebih gelap
		vis.scale = Vector3(1.01, 0.98, 0.94)
		for i in mat_bodi.size():
			mat_bodi[i].albedo_color = warna_bodi_asal[i].darkened(0.20)
			mat_bodi[i].roughness = 0.55
	if tingkat >= 2:
		# Lampu & kaca pecah
		var sorot := kend.get("lampu_sorot") as SpotLight3D
		if sorot != null:
			sorot.light_energy = 0.0
		for m in mat_depan:
			m.emission_energy_multiplier = 0.05
			m.albedo_color = Color("282c34")
		for m in mat_kaca:
			m.albedo_color = Color("89a5b5")
			m.roughness = 0.88
			m.metallic = 0.08
		if sfx_kaca != null:
			sfx_kaca.play()
	if tingkat >= 3:
		# Asap mesin mengepul
		if vis != null:
			vis.scale = Vector3(1.02, 0.96, 0.90)
		if asap != null:
			asap.emitting = true
			VFX.ledak_cyber(kend, asap.global_position, true)

func perbaiki() -> void:
	hp = 100.0
	tingkat = 0
	var vis := kend.get("visual") as Node3D
	if vis != null:
		vis.scale = Vector3.ONE
	for i in mat_bodi.size():
		mat_bodi[i].albedo_color = warna_bodi_asal[i]
		mat_bodi[i].roughness = 0.22
	var sorot := kend.get("lampu_sorot") as SpotLight3D
	if sorot != null:
		sorot.light_energy = 3.0 if int(kend.get("jenis")) != 1 else 2.5
	for m in mat_depan:
		m.emission_energy_multiplier = 3.0
		m.albedo_color = Color("fff2d4")
	for m in mat_kaca:
		m.albedo_color = Color("1f334d")
		m.roughness = 0.08
		m.metallic = 0.80
	if asap != null:
		asap.emitting = false

func tingkat_kerusakan() -> int:
	return tingkat

func nama_kondisi() -> String:
	return ["Utuh (100%)", "Penyok", "Lampu & Kaca Pecah", "Asap Mesin"][tingkat]
