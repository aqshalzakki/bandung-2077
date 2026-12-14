extends Node3D
## Generator peta blockout berbasis data OpenStreetMap (Braga, Asia Afrika, Alun-alun)
## dengan streaming chunk dinamis berdasarkan posisi pemain/kamera.

const JALUR_DATA := "res://assets/peta/osm_braga_asiaafrika.json"

@export var radius_muat := 1
@export var radius_lepas := 2
@export var muat_semua_untuk_foto := false

var data_osm: Dictionary = {}
var chunks_data: Dictionary = {}
var chunk_size := 120.0
var chunk_aktif: Dictionary = {} # key String -> Node3D
var chunk_terakhir := Vector2i(999999, 999999)
var mat_jalan_osm: StandardMaterial3D
var mat_gedung_osm: StandardMaterial3D
var kurir: Node3D

func _ready() -> void:
	mat_jalan_osm = StandardMaterial3D.new()
	mat_jalan_osm.vertex_color_use_as_albedo = true
	mat_jalan_osm.vertex_color_is_srgb = true
	mat_jalan_osm.roughness = 0.52
	mat_jalan_osm.metallic_specular = 0.65
	mat_jalan_osm.cull_mode = BaseMaterial3D.CULL_DISABLED

	mat_gedung_osm = StandardMaterial3D.new()
	mat_gedung_osm.vertex_color_use_as_albedo = true
	mat_gedung_osm.vertex_color_is_srgb = true
	mat_gedung_osm.roughness = 0.80
	mat_gedung_osm.emission_enabled = true
	mat_gedung_osm.emission = Color("161d2b")
	mat_gedung_osm.emission_energy_multiplier = 0.45
	mat_gedung_osm.cull_mode = BaseMaterial3D.CULL_DISABLED

	muat_json()
	kurir = get_node_or_null("../../Kurir") as Node3D
	perbarui_streaming(true)

func muat_json() -> void:
	var f := FileAccess.open(JALUR_DATA, FileAccess.READ)
	if f == null:
		push_warning("PetaOSM: gagal membuka " + JALUR_DATA)
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("PetaOSM: format JSON tidak valid")
		return
	data_osm = parsed
	chunks_data = data_osm.get("chunks", {})
	var meta: Dictionary = data_osm.get("meta", {})
	chunk_size = float(meta.get("chunk_size", 120.0))

func data_peta() -> Dictionary:
	return data_osm

func jumlah_chunk_aktif() -> int:
	return chunk_aktif.size()

func posisi_fokus() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		return cam.global_position
	if kurir != null and is_instance_valid(kurir):
		return kurir.global_position
	return Vector3(18.0, 0.0, 7.5)

func _process(_dt: float) -> void:
	perbarui_streaming(false)

func perbarui_streaming(paksa: bool) -> void:
	if chunks_data.is_empty():
		return
	if muat_semua_untuk_foto:
		for k in chunks_data.keys():
			if not chunk_aktif.has(k):
				muat_chunk(str(k))
		return

	var pos := posisi_fokus()
	var c_pusat := Vector2i(floori(pos.x / chunk_size), floori(pos.z / chunk_size))
	if not paksa and c_pusat == chunk_terakhir:
		return
	chunk_terakhir = c_pusat

	# Muat chunk di dalam radius_muat
	for dx in range(-radius_muat, radius_muat + 1):
		for dz in range(-radius_muat, radius_muat + 1):
			var k := "%d,%d" % [c_pusat.x + dx, c_pusat.y + dz]
			if chunks_data.has(k) and not chunk_aktif.has(k):
				muat_chunk(k)

	# Lepas chunk di luar radius_lepas (histeresis mencegah bongkar-pasang berulang)
	var untuk_lepas: Array[String] = []
	for k_raw in chunk_aktif.keys():
		var k := str(k_raw)
		var parts := k.split(",")
		if parts.size() != 2:
			continue
		var cx := int(parts[0])
		var cz := int(parts[1])
		if maxi(absi(cx - c_pusat.x), absi(cz - c_pusat.y)) > radius_lepas:
			untuk_lepas.append(k)
	for k in untuk_lepas:
		var node: Node = chunk_aktif[k]
		chunk_aktif.erase(k)
		if is_instance_valid(node):
			node.queue_free()

func muat_chunk(k: String) -> void:
	var raw: Dictionary = chunks_data.get(k, {})
	if raw.is_empty():
		return
	var parts := k.split(",")
	var cx := int(parts[0])
	var cz := int(parts[1])

	var root_chunk := Node3D.new()
	root_chunk.name = "ChunkOSM_%s" % k.replace(",", "_")

	# Lantai dasar berpijak chunk (berada 4 mm di bawah lantai Braga inti agar tidak z-fighting)
	var sb_lantai := StaticBody3D.new()
	sb_lantai.name = "LantaiChunk"
	var col_lantai := CollisionShape3D.new()
	var box_lantai := BoxShape3D.new()
	box_lantai.size = Vector3(chunk_size, 0.2, chunk_size)
	col_lantai.shape = box_lantai
	col_lantai.position = Vector3((cx + 0.5) * chunk_size, -0.104, (cz + 0.5) * chunk_size)
	sb_lantai.add_child(col_lantai)
	root_chunk.add_child(sb_lantai)

	# 1. Jalan & Trotoar
	var jalan_list: Array = raw.get("jalan", [])
	if not jalan_list.is_empty():
		var st_j := SurfaceTool.new()
		st_j.begin(Mesh.PRIMITIVE_TRIANGLES)
		for seg in jalan_list:
			tambah_segmen_jalan(st_j, seg)
		var mesh_j := st_j.commit()
		if mesh_j != null and mesh_j.get_surface_count() > 0:
			var mi_j := MeshInstance3D.new()
			mi_j.name = "JalanOSM"
			mi_j.mesh = mesh_j
			mi_j.material_override = mat_jalan_osm
			mi_j.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_chunk.add_child(mi_j)

	# 2. Taman (Alun-alun & Taman Braga)
	var taman_list: Array = raw.get("taman", [])
	if not taman_list.is_empty():
		var st_t := SurfaceTool.new()
		st_t.begin(Mesh.PRIMITIVE_TRIANGLES)
		for pk in taman_list:
			tambah_poligon_datar(st_t, pk.get("pts", []), 0.032, Color("2e6e48"))
		var mesh_t := st_t.commit()
		if mesh_t != null and mesh_t.get_surface_count() > 0:
			var mi_t := MeshInstance3D.new()
			mi_t.name = "TamanOSM"
			mi_t.mesh = mesh_t
			mi_t.material_override = mat_jalan_osm
			mi_t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_chunk.add_child(mi_t)

	# 3. Gedung Blockout + 1 StaticBody3D ConcavePolygonShape3D
	var gedung_list: Array = raw.get("gedung", [])
	if not gedung_list.is_empty():
		var st_g := SurfaceTool.new()
		st_g.begin(Mesh.PRIMITIVE_TRIANGLES)
		var col_faces := PackedVector3Array()
		for b in gedung_list:
			tambah_gedung_blockout(st_g, col_faces, b)
		var mesh_g := st_g.commit()
		if mesh_g != null and mesh_g.get_surface_count() > 0:
			var mi_g := MeshInstance3D.new()
			mi_g.name = "GedungOSM"
			mi_g.mesh = mesh_g
			mi_g.material_override = mat_gedung_osm
			mi_g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_chunk.add_child(mi_g)
		if not col_faces.is_empty():
			var sb_g := StaticBody3D.new()
			sb_g.name = "CollisionGedungOSM"
			var col_g := CollisionShape3D.new()
			var shape_g := ConcavePolygonShape3D.new()
			shape_g.backface_collision = true
			shape_g.set_faces(col_faces)
			col_g.shape = shape_g
			sb_g.add_child(col_g)
			root_chunk.add_child(sb_g)

	add_child(root_chunk)
	chunk_aktif[k] = root_chunk

func tambah_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, col: Color) -> void:
	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(p0)
	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(p1)
	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(p2)

	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(p0)
	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(p2)
	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(p3)

func keluar_dari_inti(a: Vector3, b: Vector3) -> Array[Array]:
	# Potong segmen agar tidak pernah menembus zona inti (x -18..42, z -34..30.2)
	const IX0 := -18.0
	const IX1 := 42.0
	const IZ0 := -34.0
	const IZ1 := 30.2
	var dx := b.x - a.x
	var dz := b.z - a.z
	var t0 := 0.0
	var t1 := 1.0
	for p_q in [[-dx, a.x - IX0], [dx, IX1 - a.x], [-dz, a.z - IZ0], [dz, IZ1 - a.z]]:
		var p: float = p_q[0]
		var q: float = p_q[1]
		if absf(p) < 0.0001:
			if q < 0.0:
				return [[a, b]]
		else:
			var r := q / p
			if p < 0.0:
				t0 = maxf(t0, r)
			else:
				t1 = minf(t1, r)
			if t0 > t1:
				return [[a, b]]
	var hasil: Array[Array] = []
	if t0 > 0.002:
		hasil.append([a, a.lerp(b, t0)])
	if t1 < 0.998:
		hasil.append([a.lerp(b, t1), b])
	return hasil

func tambah_segmen_jalan(st: SurfaceTool, seg: Dictionary) -> void:
	var a_arr: Array = seg.get("a", [0, 0])
	var b_arr: Array = seg.get("b", [0, 0])
	var a0 := Vector3(float(a_arr[0]), 0.0, float(a_arr[1]))
	var b0 := Vector3(float(b_arr[0]), 0.0, float(b_arr[1]))
	for pasangan in keluar_dari_inti(a0, b0):
		var a: Vector3 = pasangan[0]
		var b: Vector3 = pasangan[1]
		var dir := b - a
		dir.y = 0.0
		var pjg := dir.length()
		if pjg < 0.05:
			continue
		var u := dir / pjg
		var kanan := Vector3(-u.z, 0.0, u.x)
		var setengah := float(seg.get("lebar", 6.0)) * 0.5
		var col_jalan := Color("232833") if bool(seg.get("trotoar", false)) else Color("2c3240")
		var y_j := 0.002
		# Perpanjang sedikit ujung agar sambungan segmen menutup rapi (kecuali di tepi inti)
		var a_ext := a - u * (setengah * 0.25)
		var b_ext := b + u * (setengah * 0.25)
		tambah_quad(
			st,
			Vector3(a_ext.x, y_j, a_ext.z) - kanan * setengah,
			Vector3(a_ext.x, y_j, a_ext.z) + kanan * setengah,
			Vector3(b_ext.x, y_j, b_ext.z) + kanan * setengah,
			Vector3(b_ext.x, y_j, b_ext.z) - kanan * setengah,
			Vector3.UP,
			col_jalan
		)
		if bool(seg.get("trotoar", false)):
			var y_t := 0.065
			var w_t := 1.65
			var col_t := Color("63605b")
			for sisi in [-1.0, 1.0]:
				var s_f := float(sisi)
				var dalam := kanan * (s_f * setengah)
				var luar := kanan * (s_f * (setengah + w_t))
				tambah_quad(
					st,
					Vector3(a.x, y_t, a.z) + dalam,
					Vector3(a.x, y_t, a.z) + luar,
					Vector3(b.x, y_t, b.z) + luar,
					Vector3(b.x, y_t, b.z) + dalam,
					Vector3.UP,
					col_t
				)

func tambah_poligon_datar(st: SurfaceTool, pts_raw: Array, y: float, col: Color) -> void:
	if pts_raw.size() < 3:
		return
	var poly2 := PackedVector2Array()
	for p in pts_raw:
		poly2.append(Vector2(float(p[0]), float(p[1])))
	var idx := Geometry2D.triangulate_polygon(poly2)
	if idx.is_empty():
		return
	for i in range(0, idx.size(), 3):
		var p0 := poly2[idx[i]]
		var p1 := poly2[idx[i + 1]]
		var p2 := poly2[idx[i + 2]]
		st.set_normal(Vector3.UP)
		st.set_color(col)
		st.add_vertex(Vector3(p0.x, y, p0.y))
		st.set_normal(Vector3.UP)
		st.set_color(col)
		st.add_vertex(Vector3(p1.x, y, p1.y))
		st.set_normal(Vector3.UP)
		st.set_color(col)
		st.add_vertex(Vector3(p2.x, y, p2.y))

func tambah_gedung_blockout(st: SurfaceTool, col_faces: PackedVector3Array, b: Dictionary) -> void:
	var pts_raw: Array = b.get("pts", [])
	if pts_raw.size() < 3:
		return
	for p in pts_raw:
		var px := float(p[0])
		var pz := float(p[1])
		if px >= -18.0 and px <= 42.0 and pz >= -34.0 and pz <= 33.0:
			return
	var tinggi := float(b.get("tinggi", 10.0))
	var poly2 := PackedVector2Array()
	for p in pts_raw:
		poly2.append(Vector2(float(p[0]), float(p[1])))

	# Variasi warna blockout netral agar fasad bangunan terbaca jelas
	var pusat: Array = b.get("pusat", [0.0, 0.0])
	var seed_val := absi(int(float(pusat[0]) * 3.0 + float(pusat[1]) * 7.0)) % 4
	var palet: Array[Color] = [Color("495363"), Color("535d6e"), Color("414a59"), Color("5b6575")]
	var warna_dinding := palet[seed_val]
	var warna_atap := warna_dinding.lightened(0.14)

	# Hitung orientasi poligon (signed area) untuk normal dinding luar
	var area2 := 0.0
	for i in poly2.size():
		var p0 := poly2[i]
		var p1 := poly2[(i + 1) % poly2.size()]
		area2 += (p0.x * p1.y - p1.x * p0.y)
	var sign_n := 1.0 if area2 >= 0.0 else -1.0

	for i in poly2.size():
		var a := poly2[i]
		var c := poly2[(i + 1) % poly2.size()]
		var edge := c - a
		if edge.length_squared() < 0.01:
			continue
		var n2 := Vector2(edge.y, -edge.x).normalized() * sign_n
		var n := Vector3(n2.x, 0.0, n2.y)
		var v0 := Vector3(a.x, 0.0, a.y)
		var v1 := Vector3(c.x, 0.0, c.y)
		var v2 := Vector3(c.x, tinggi, c.y)
		var v3 := Vector3(a.x, tinggi, a.y)
		tambah_quad(st, v0, v1, v2, v3, n, warna_dinding)
		col_faces.append_array([v0, v1, v2, v0, v2, v3])

	# Atap datar
	var idx := Geometry2D.triangulate_polygon(poly2)
	for i in range(0, idx.size(), 3):
		var p0 := poly2[idx[i]]
		var p1 := poly2[idx[i + 1]]
		var p2 := poly2[idx[i + 2]]
		st.set_normal(Vector3.UP)
		st.set_color(warna_atap)
		st.add_vertex(Vector3(p0.x, tinggi, p0.y))
		st.set_normal(Vector3.UP)
		st.set_color(warna_atap)
		st.add_vertex(Vector3(p1.x, tinggi, p1.y))
		st.set_normal(Vector3.UP)
		st.set_color(warna_atap)
		st.add_vertex(Vector3(p2.x, tinggi, p2.y))
