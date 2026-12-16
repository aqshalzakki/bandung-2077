extends NavigationRegion3D
## NavMesh Recast bawaan Godot 4 untuk koridor Braga (Gang Pertama, Simpang,
## Jalan Braga, Gang Kedua). Di-bake async di luar 87 chunk OSM luar agar
## cepat dan tidak memicu stutter streaming.

signal bake_selesai

const AABB_BRAGA := AABB(Vector3(-8.0, -0.5, -28.0), Vector3(36.0, 4.5, 60.0))
const CELL_SIZE := 0.125
const CELL_HEIGHT := 0.125

var siap_pakai := false
var _sedang_bake := false
var _antre_ulang := false

func _ready() -> void:
	add_to_group("navigasi_braga")
	if Engine.is_editor_hint():
		return
	call_deferred("_mulai_awal")

func _mulai_awal() -> void:
	# Tunggu dua physics frame agar collider @tool gang/chunk/jalan siap.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	var map_rid: RID = get_world_3d().navigation_map
	if map_rid.is_valid():
		NavigationServer3D.map_set_cell_size(map_rid, CELL_SIZE)
		NavigationServer3D.map_set_cell_height(map_rid, CELL_HEIGHT)
	rebake()

func _buat_konfig_navmesh() -> NavigationMesh:
	var nav := NavigationMesh.new()
	nav.cell_size = CELL_SIZE
	nav.cell_height = CELL_HEIGHT
	nav.agent_radius = 0.375
	nav.agent_height = 1.75
	nav.agent_max_climb = 0.25
	nav.agent_max_slope = 45.0
	nav.filter_baking_aabb = AABB_BRAGA
	nav.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav.geometry_collision_mask = 1
	return nav

func rebake() -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	if _sedang_bake:
		_antre_ulang = true
		return
	_sedang_bake = true
	_antre_ulang = false
	var nav_baru := _buat_konfig_navmesh()
	var sumber := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav_baru, sumber, get_tree().current_scene)
	NavigationServer3D.bake_from_source_geometry_data_async(
		nav_baru,
		sumber,
		_selesai_bake.bind(nav_baru)
	)

func _selesai_bake(nav_baru: NavigationMesh) -> void:
	if not is_inside_tree():
		_sedang_bake = false
		return
	var map_rid: RID = get_world_3d().navigation_map
	var iter_awal := NavigationServer3D.map_get_iteration_id(map_rid) if map_rid.is_valid() else 0
	navigation_mesh = nav_baru
	# Tunggu hingga NavigationServer3D benar-benar menyinkronkan iterasi map baru.
	for _i in 8:
		await get_tree().physics_frame
		if not is_inside_tree():
			_sedang_bake = false
			return
		if map_rid.is_valid() and NavigationServer3D.map_get_iteration_id(map_rid) > iter_awal:
			break
	_sedang_bake = false
	siap_pakai = nav_baru != null and nav_baru.get_polygon_count() > 0
	bake_selesai.emit()
	if _antre_ulang:
		_antre_ulang = false
		rebake()

func siap() -> bool:
	return siap_pakai and not _sedang_bake and navigation_mesh != null and navigation_mesh.get_polygon_count() > 0

func jumlah_poligon() -> int:
	if navigation_mesh == null:
		return 0
	return navigation_mesh.get_polygon_count()
