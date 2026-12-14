extends Node
## Membuat tiang lampu (LampuKlasik / LampuJalan) bisa ditabrak & roboh saat dihantam
## kendaraan >= 2,4 m/s, lengkap dengan pecahan kaca lentera via KolamSerpihan.

const MODEL_PECAHAN := preload("res://assets/props/pecahan_props.glb")
const KOLAM_SCRIPT := preload("res://komponen/destructible/kolam_serpihan.gd")

@export var tinggi_lampu := 3.45
@export var batas_laju := 2.4
@export var pulih_otomatis := 18.0

static var kaca_cache: Array[Mesh] = []
static var kaca_offset: Array[Vector3] = []

var tiang: Node3D
var badan_tiang: StaticBody3D
var lampu: OmniLight3D
var sorot_nodes: Array[MeshInstance3D] = []
var bola_lampu: Array[MeshInstance3D] = []
var asal_tf := Transform3D.IDENTITY
var roboh := false
var waktu_roboh := 0.0
var arah_jatuh := Vector3.FORWARD
var sudut_roboh := 0.0
var vel_sudut := 0.0
var vel_geser := Vector3.ZERO
var energi_asal := 1.0

func _ready() -> void:
	tiang = get_parent() as Node3D
	if tiang == null:
		return
	asal_tf = tiang.transform
	if kaca_cache.is_empty():
		var src := MODEL_PECAHAN.instantiate()
		for i in 4:
			var np := src.find_child("KacaPecah_%d" % i, true, false) as MeshInstance3D
			if np != null and np.mesh != null:
				kaca_cache.append(np.mesh)
				kaca_offset.append(Vector3(randf_range(-0.18, 0.18), 0.0, randf_range(-0.18, 0.18)))
		src.free()

	for c in tiang.get_children():
		if c is StaticBody3D:
			badan_tiang = c as StaticBody3D
		elif c is OmniLight3D:
			lampu = c as OmniLight3D
			energi_asal = lampu.light_energy
		elif c is MeshInstance3D:
			var mi := c as MeshInstance3D
			if mi.mesh is CylinderMesh:
				sorot_nodes.append(mi)
			elif mi.mesh is CapsuleMesh or mi.position.y > 3.2:
				bola_lampu.append(mi)

	call_deferred("_kecualikan_kendaraan")

func _kecualikan_kendaraan() -> void:
	if badan_tiang == null or get_tree() == null:
		return
	for v_item in get_tree().get_nodes_in_group("kendaraan_kendarai"):
		var veh := v_item as PhysicsBody3D
		if veh != null:
			veh.add_collision_exception_with(badan_tiang)
			badan_tiang.add_collision_exception_with(veh)

func _physics_process(dt: float) -> void:
	if tiang == null or get_tree() == null:
		return
	if not roboh:
		for v_item in get_tree().get_nodes_in_group("kendaraan_kendarai"):
			var veh := v_item as RigidBody3D
			if veh == null or not is_instance_valid(veh):
				continue
			var v_veh := veh.linear_velocity
			var laju := v_veh.length()
			if laju < 0.8:
				continue
			# Uji terhadap seluruh tapak kendaraan, termasuk bumper depan/belakang.
			# Jarak pusat saja melewatkan benturan ujung mobil/angkot pada tiang.
			var lokal := veh.global_transform.affine_inverse() * tiang.global_position
			var motor := int(veh.get("jenis")) == 1
			var setengah := Vector2(0.55, 1.12) if motor else Vector2(1.05, 1.88)
			var terdekat := Vector2(lokal.x, lokal.z).clamp(-setengah, setengah)
			var jarak := Vector2(lokal.x, lokal.z).distance_to(terdekat)
			if jarak <= 0.25 and absf(lokal.y) < 1.8:
				if laju >= batas_laju:
					robohkan(v_veh, veh)
				else:
					veh.linear_velocity = v_veh * 0.30
				return
	else:
		waktu_roboh += dt
		if sudut_roboh < PI * 0.48:
			vel_sudut += 9.5 * dt
			sudut_roboh = minf(PI * 0.48, sudut_roboh + vel_sudut * dt)
			var poros := Vector3.UP.cross(arah_jatuh).normalized()
			if poros.length_squared() < 0.01:
				poros = Vector3.RIGHT
			var basis_jatuh := Basis(poros, sudut_roboh) * asal_tf.basis
			tiang.transform = Transform3D(basis_jatuh, tiang.position)
		tiang.position += vel_geser * dt
		vel_geser = vel_geser.move_toward(Vector3.ZERO, 6.5 * dt)

		if pulih_otomatis > 0.0 and waktu_roboh >= pulih_otomatis:
			var cam := get_viewport().get_camera_3d()
			if cam == null or cam.global_position.distance_to(tiang.global_position) > 12.0:
				pulihkan()

func robohkan(vel_tabrak: Vector3, veh: RigidBody3D = null) -> void:
	if roboh:
		return
	roboh = true
	waktu_roboh = 0.0
	sudut_roboh = 0.0
	vel_sudut = clampf(vel_tabrak.length() * 0.45, 2.2, 5.5)
	var v_datar := Vector3(vel_tabrak.x, 0.0, vel_tabrak.z)
	arah_jatuh = v_datar.normalized() if v_datar.length_squared() > 0.01 else Vector3.FORWARD
	vel_geser = v_datar * 0.25

	if badan_tiang != null:
		for ch in badan_tiang.get_children():
			if ch is CollisionShape3D:
				(ch as CollisionShape3D).disabled = true
	if lampu != null:
		lampu.visible = false
	for s in sorot_nodes:
		s.visible = false
	for b in bola_lampu:
		b.visible = false

	var kolam := KOLAM_SCRIPT.dapatkan(self)
	if kolam != null and not kaca_cache.is_empty():
		var pos_lentera := tiang.global_position + Vector3(0.0, tinggi_lampu, 0.0)
		kolam.pecahkan(pos_lentera, Basis.IDENTITY, kaca_cache, kaca_offset, vel_tabrak * 0.65, 2)

	if veh != null:
		veh.linear_velocity = vel_tabrak * 0.84
		if veh.has_method("picu_tabrakan"):
			veh.picu_tabrakan(4.2)

func pulihkan() -> void:
	roboh = false
	waktu_roboh = 0.0
	sudut_roboh = 0.0
	vel_geser = Vector3.ZERO
	tiang.transform = asal_tf
	if badan_tiang != null:
		for ch in badan_tiang.get_children():
			if ch is CollisionShape3D:
				(ch as CollisionShape3D).disabled = false
	if lampu != null:
		lampu.visible = true
		lampu.light_energy = energi_asal
	for s in sorot_nodes:
		s.visible = true
	for b in bola_lampu:
		b.visible = true
