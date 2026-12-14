extends StaticBody3D
## Objek destructible dengan pecahan pre-fracture dari Blender (pecahan_props.glb).
## Saat ditabrak melebihi batas_laju, melepaskan 6 serpihan ke KolamSerpihan tanpa
## membuat kendaraan memantul balik.

const MODEL_PECAHAN := preload("res://assets/props/pecahan_props.glb")
const KOLAM_SCRIPT := preload("res://komponen/destructible/kolam_serpihan.gd")

const AWALAN := ["Peti", "Pot", "Kaca", "Bangku"]
const JENIS_MAT := [0, 1, 2, 0]

@export_enum("Peti Kayu", "Pot Keramik", "Kaca Etalase", "Bangku Trotoar") var jenis := 0
@export var batas_laju := 2.4
@export var pulih_otomatis := 0.0

var visual_utuh: MeshInstance3D
var col: CollisionShape3D
var mesh_pecahan: Array[Mesh] = []
var offset_pecahan: Array[Vector3] = []
var sudah_hancur := false
var waktu_hancur := 0.0
var ukuran_kotak := Vector3(0.9, 0.85, 0.9)

func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	add_to_group("benda_destructible")

	var prefix: String = AWALAN[clampi(jenis, 0, AWALAN.size() - 1)]
	var src := MODEL_PECAHAN.instantiate()
	var n_utuh := src.find_child(prefix + "Utuh", true, false) as MeshInstance3D
	visual_utuh = MeshInstance3D.new()
	visual_utuh.name = "VisualUtuh"
	visual_utuh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if n_utuh != null and n_utuh.mesh != null:
		visual_utuh.mesh = n_utuh.mesh
		var aabb := n_utuh.mesh.get_aabb()
		ukuran_kotak = Vector3(maxf(0.4, aabb.size.x), maxf(0.4, aabb.size.y), maxf(0.28, aabb.size.z))
	add_child(visual_utuh)

	for i in 6:
		var np := src.find_child("%sPecah_%d" % [prefix, i], true, false) as MeshInstance3D
		if np != null and np.mesh != null:
			mesh_pecahan.append(np.mesh)
			offset_pecahan.append(np.position)
	src.free()

	col = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = ukuran_kotak
	col.shape = box
	col.position = Vector3(0.0, ukuran_kotak.y * 0.5, 0.0)
	add_child(col)
	call_deferred("_kecualikan_kendaraan")

func _kecualikan_kendaraan() -> void:
	if get_tree() == null:
		return
	for v_item in get_tree().get_nodes_in_group("kendaraan_kendarai"):
		var veh := v_item as PhysicsBody3D
		if veh != null:
			veh.add_collision_exception_with(self)
			add_collision_exception_with(veh)

func _physics_process(dt: float) -> void:
	if sudah_hancur:
		if pulih_otomatis > 0.0:
			waktu_hancur += dt
			if waktu_hancur >= pulih_otomatis:
				var cam := get_viewport().get_camera_3d()
				if cam == null or cam.global_position.distance_to(global_position) > 12.0:
					pulihkan()
		return
	if get_tree() == null:
		return
	for v_item in get_tree().get_nodes_in_group("kendaraan_kendarai"):
		var veh := v_item as RigidBody3D
		if veh == null or not is_instance_valid(veh):
			continue
		var v_veh := veh.linear_velocity
		var laju := v_veh.length()
		if laju < 0.8:
			continue
		var loc := global_transform.affine_inverse() * veh.global_position
		var jenis_v := int(veh.get("jenis"))
		var hx_v := 0.88 if jenis_v != 1 else 0.36
		var hz_v := 1.72 if jenis_v != 1 else 0.92
		var b_rel := global_transform.basis.inverse() * veh.global_transform.basis
		var lim_x := ukuran_kotak.x * 0.5 + absf(b_rel.x.x) * hx_v + absf(b_rel.z.x) * hz_v
		var lim_z := ukuran_kotak.z * 0.5 + absf(b_rel.x.z) * hx_v + absf(b_rel.z.z) * hz_v
		if absf(loc.x) < lim_x and absf(loc.z) < lim_z and absf(loc.y) < 1.8:
			if laju >= batas_laju:
				hancurkan(v_veh, veh)
			else:
				veh.linear_velocity = v_veh * 0.35
			return

func hancurkan(vel_tabrak: Vector3, veh: RigidBody3D = null) -> void:
	if sudah_hancur:
		return
	sudah_hancur = true
	waktu_hancur = 0.0
	visual_utuh.visible = false
	col.disabled = true

	var kolam := KOLAM_SCRIPT.dapatkan(self)
	if kolam != null:
		var mat_id: int = JENIS_MAT[clampi(jenis, 0, JENIS_MAT.size() - 1)]
		kolam.pecahkan(global_position, global_transform.basis, mesh_pecahan, offset_pecahan, vel_tabrak, mat_id)

	if veh != null:
		veh.linear_velocity = vel_tabrak * 0.86
		if veh.has_method("picu_tabrakan"):
			veh.picu_tabrakan(minf(vel_tabrak.length() * 0.46, 5.3))
		elif veh.has_method("terima_hentakan_ringan"):
			veh.terima_hentakan_ringan(0.45)

func pulihkan() -> void:
	sudah_hancur = false
	visual_utuh.visible = true
	col.disabled = false
