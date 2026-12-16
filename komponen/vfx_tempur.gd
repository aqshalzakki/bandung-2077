extends Node3D
## Sistem VFX tempur pooled berbasis GPUParticles3D native Godot 4.8:
## - Percikan impak peluru (standar, EMP, API) mengikuti arah normal pantulan.
## - Ledakan cyber (musuh tumbang / drone meledak / kendaraan rusak tingkat 3)
##   lengkap dengan partikel api/plasma + cincin kejut TorusMesh emissive.

const JUMLAH_PERCIK := 4
const JUMLAH_LEDAK := 3
const JUMLAH_ASAP := 3

var pool_percik: Array[Dictionary] = []
var pool_ledak: Array[Dictionary] = []
var pool_asap: Array[Dictionary] = []
var _idx_percik := 0
var _idx_ledak := 0
var _idx_asap := 0
var _mesh_percik: QuadMesh
var _mesh_ledak: QuadMesh
var _mesh_asap: QuadMesh
var _mesh_cincin: TorusMesh

static func _cari_vfx(pemanggil: Node) -> Node:
	if pemanggil == null or not pemanggil.is_inside_tree():
		return null
	var daftar := pemanggil.get_tree().get_nodes_in_group("vfx_tempur")
	return daftar[0] if not daftar.is_empty() else null

static func percik(pemanggil: Node, pos: Vector3, normal: Vector3, elemen := "") -> void:
	var vfx := _cari_vfx(pemanggil)
	if vfx != null and vfx.has_method("picu_percik"):
		vfx.call("picu_percik", pos, normal, elemen)

static func ledak_cyber(pemanggil: Node, pos: Vector3, kuat := false) -> void:
	var vfx := _cari_vfx(pemanggil)
	if vfx != null and vfx.has_method("picu_ledak"):
		vfx.call("picu_ledak", pos, kuat)

static func asap_laras(pemanggil: Node, pos: Vector3, arah: Vector3) -> void:
	var vfx := _cari_vfx(pemanggil)
	if vfx != null and vfx.has_method("picu_asap"):
		vfx.call("picu_asap", pos, arah)

func _ready() -> void:
	add_to_group("vfx_tempur")
	_siapkan_mesh()
	_siapkan_pool_percik()
	_siapkan_pool_ledak()
	_siapkan_pool_asap()

func _siapkan_mesh() -> void:
	_mesh_percik = QuadMesh.new()
	_mesh_percik.size = Vector2(0.055, 0.055)

	_mesh_ledak = QuadMesh.new()
	_mesh_ledak.size = Vector2(0.09, 0.09)

	_mesh_asap = QuadMesh.new()
	_mesh_asap.size = Vector2(0.11, 0.11)

	_mesh_cincin = TorusMesh.new()
	_mesh_cincin.inner_radius = 0.32
	_mesh_cincin.outer_radius = 0.40
	_mesh_cincin.rings = 20
	_mesh_cincin.ring_segments = 10

func _buat_material_partikel(warna: Color, energi: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = false
	m.albedo_color = warna
	m.emission_enabled = true
	m.emission = warna
	m.emission_energy_multiplier = energi
	return m

func _siapkan_pool_percik() -> void:
	for i in JUMLAH_PERCIK:
		var gpu := GPUParticles3D.new()
		gpu.name = "PercikImpak%d" % i
		gpu.amount = 14
		gpu.lifetime = 0.28
		gpu.explosiveness = 0.92
		gpu.one_shot = true
		gpu.emitting = false
		gpu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gpu.draw_pass_1 = _mesh_percik

		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0.0, 1.0, 0.0)
		pm.spread = 48.0
		pm.initial_velocity_min = 2.8
		pm.initial_velocity_max = 6.5
		pm.gravity = Vector3(0.0, -11.0, 0.0)
		pm.scale_min = 0.6
		pm.scale_max = 1.2
		gpu.process_material = pm

		var mat := _buat_material_partikel(Color("ffb347"), 3.6)
		gpu.material_override = mat
		add_child(gpu)
		pool_percik.append({"gpu": gpu, "pm": pm, "mat": mat})

func _siapkan_pool_ledak() -> void:
	for i in JUMLAH_LEDAK:
		var root := Node3D.new()
		root.name = "LedakCyber%d" % i
		add_child(root)

		var gpu := GPUParticles3D.new()
		gpu.name = "Partikel"
		gpu.amount = 24
		gpu.lifetime = 0.45
		gpu.explosiveness = 0.95
		gpu.one_shot = true
		gpu.emitting = false
		gpu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gpu.draw_pass_1 = _mesh_ledak

		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0.0, 1.0, 0.0)
		pm.spread = 180.0
		pm.initial_velocity_min = 3.2
		pm.initial_velocity_max = 8.0
		pm.gravity = Vector3(0.0, -7.5, 0.0)
		pm.scale_min = 0.8
		pm.scale_max = 1.6
		gpu.process_material = pm

		var mat_p := _buat_material_partikel(Color("ff8a2b"), 4.2)
		gpu.material_override = mat_p
		root.add_child(gpu)

		var cincin := MeshInstance3D.new()
		cincin.name = "CincinKejut"
		cincin.mesh = _mesh_cincin
		cincin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cincin.visible = false
		var mat_c := StandardMaterial3D.new()
		mat_c.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat_c.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat_c.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_c.albedo_color = Color("3ef2ff")
		mat_c.emission_enabled = true
		mat_c.emission = Color("3ef2ff")
		mat_c.emission_energy_multiplier = 4.0
		cincin.material_override = mat_c
		root.add_child(cincin)

		pool_ledak.append({
			"root": root,
			"gpu": gpu,
			"mat_p": mat_p,
			"cincin": cincin,
			"mat_c": mat_c,
			"sisa": 0.0,
			"dur": 0.26,
			"skala_maks": 2.2,
		})

func _siapkan_pool_asap() -> void:
	for i in JUMLAH_ASAP:
		var gpu := GPUParticles3D.new()
		gpu.name = "AsapLaras%d" % i
		gpu.amount = 8
		gpu.lifetime = 0.55
		gpu.explosiveness = 0.82
		gpu.one_shot = true
		gpu.emitting = false
		gpu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gpu.draw_pass_1 = _mesh_asap

		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0.0, 0.35, -1.0)
		pm.spread = 28.0
		pm.initial_velocity_min = 0.45
		pm.initial_velocity_max = 1.25
		pm.gravity = Vector3(0.0, 0.65, 0.0)
		pm.damping_min = 1.2
		pm.damping_max = 2.0
		pm.scale_min = 0.7
		pm.scale_max = 1.6
		gpu.process_material = pm

		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.no_depth_test = false
		mat.albedo_color = Color(0.72, 0.80, 0.88, 0.28)
		gpu.material_override = mat
		add_child(gpu)
		pool_asap.append({"gpu": gpu, "pm": pm})

func _warna_elemen(elemen: String) -> Color:
	if elemen == "EMP":
		return Color("38f4ff")
	if elemen == "API":
		return Color("ff4d1a")
	return Color("ffb347")

func picu_percik(pos: Vector3, normal: Vector3, elemen := "") -> void:
	if pool_percik.is_empty():
		return
	var slot := pool_percik[_idx_percik]
	_idx_percik = (_idx_percik + 1) % pool_percik.size()
	var gpu := slot["gpu"] as GPUParticles3D
	var pm := slot["pm"] as ParticleProcessMaterial
	var mat := slot["mat"] as StandardMaterial3D
	var arah := normal.normalized() if normal.length_squared() > 0.001 else Vector3.UP
	gpu.global_position = pos + arah * 0.02
	pm.direction = arah
	var col := _warna_elemen(elemen)
	mat.albedo_color = col
	mat.emission = col
	gpu.restart()
	gpu.emitting = true

func picu_ledak(pos: Vector3, kuat := false) -> void:
	if pool_ledak.is_empty():
		return
	var slot := pool_ledak[_idx_ledak]
	_idx_ledak = (_idx_ledak + 1) % pool_ledak.size()
	var root := slot["root"] as Node3D
	var gpu := slot["gpu"] as GPUParticles3D
	var mat_p := slot["mat_p"] as StandardMaterial3D
	var cincin := slot["cincin"] as MeshInstance3D
	var mat_c := slot["mat_c"] as StandardMaterial3D

	root.global_position = pos
	var col_p := Color("ff8a2b") if kuat else Color("ff5c8a")
	var col_c := Color("3ef2ff") if kuat else Color("ff3b8d")
	mat_p.albedo_color = col_p
	mat_p.emission = col_p
	mat_c.albedo_color = Color(col_c.r, col_c.g, col_c.b, 0.9)
	mat_c.emission = col_c

	gpu.restart()
	gpu.emitting = true

	cincin.scale = Vector3.ONE * 0.3
	cincin.visible = true
	slot["sisa"] = float(slot["dur"])
	slot["skala_maks"] = 2.8 if kuat else 2.2

func _process(dt: float) -> void:
	for slot in pool_ledak:
		var sisa := float(slot["sisa"])
		if sisa <= 0.0:
			continue
		sisa = maxf(0.0, sisa - dt)
		slot["sisa"] = sisa
		var cincin := slot["cincin"] as MeshInstance3D
		if sisa <= 0.0:
			cincin.visible = false
			continue
		var dur := float(slot["dur"])
		var t := 1.0 - (sisa / dur)
		var sk := lerpf(0.3, float(slot["skala_maks"]), smoothstep(0.0, 1.0, t))
		cincin.scale = Vector3(sk, sk * 0.55, sk)
		var mat_c := slot["mat_c"] as StandardMaterial3D
		mat_c.albedo_color.a = (1.0 - t) * 0.9

func picu_asap(pos: Vector3, arah: Vector3) -> void:
	if pool_asap.is_empty():
		return
	var slot := pool_asap[_idx_asap]
	_idx_asap = (_idx_asap + 1) % pool_asap.size()
	var gpu := slot["gpu"] as GPUParticles3D
	var pm := slot["pm"] as ParticleProcessMaterial
	var d := arah.normalized() if arah.length_squared() > 0.001 else Vector3.FORWARD
	gpu.global_position = pos + d * 0.04
	pm.direction = (d + Vector3(0.0, 0.28, 0.0)).normalized()
	gpu.restart()
	gpu.emitting = true

func info_pool() -> Dictionary:
	return {"percik": pool_percik.size(), "ledak": pool_ledak.size(), "asap": pool_asap.size()}
