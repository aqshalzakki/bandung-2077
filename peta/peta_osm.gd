extends Node3D
## Generator peta blockout berbasis data OpenStreetMap (Braga, Asia Afrika, Alun-alun)
## dengan streaming chunk dinamis berdasarkan posisi pemain/kamera.

const PRESET := preload("res://peta/preset_osm.gd")
const PLAZA := preload("res://peta/plaza_braga.gd")
const FASAD := preload("res://peta/fasad_osm.gd")
const DETAIL := preload("res://peta/detail_osm.gd")
const KIT := preload("res://bentuk.gd")
const KEHIDUPAN := preload("res://peta/kehidupan_osm.gd")
const ANGGARAN_CHUNK_US := 1400
const JALUR_DATA := "res://assets/peta/osm_braga_asiaafrika.json"

@export var radius_muat := 1
@export var radius_lepas := 2
@export var muat_semua_untuk_foto := false

var data_osm: Dictionary = {}
var chunks_data: Dictionary = {}
var gaya_gedung: Dictionary = {}
var chunk_size := 120.0
var chunk_aktif: Dictionary = {} # key String -> Node3D
var chunk_terakhir := Vector2i(999999, 999999)
var mat_jalan_osm: StandardMaterial3D
var mat_gedung_osm: ShaderMaterial
var kurir: Node3D
var lampu_jalan: Array[OmniLight3D] = []
var lampu_toko: Array[OmniLight3D] = []
var isi_pemain: OmniLight3D
var muatan: Array[String] = []
var jeda_lampu := 0.0
var fokus_lalu := Vector3.INF
var chunk_sedang_muat := ""
var posisi_plaza: Dictionary[String, Vector3] = {}
var profil_chunk := false
var jejak_chunk: Array[Dictionary] = []
var warna_marka := Color("cdb47b")

func _ready() -> void:
	mat_jalan_osm = StandardMaterial3D.new()
	mat_jalan_osm.vertex_color_use_as_albedo = true
	mat_jalan_osm.vertex_color_is_srgb = true
	mat_jalan_osm.roughness = 0.52
	mat_jalan_osm.metallic_specular = 0.65
	mat_jalan_osm.cull_mode = BaseMaterial3D.CULL_DISABLED

	mat_gedung_osm = ShaderMaterial.new()
	mat_gedung_osm.shader = preload("res://material/fasad_osm.gdshader")

	buat_pool(lampu_jalan, PRESET.JUMLAH_LAMPU_JALAN, PRESET.LAMPU_JALAN)
	buat_pool(lampu_toko, PRESET.JUMLAH_LAMPU_TOKO, PRESET.LAMPU_TOKO)
	isi_pemain = OmniLight3D.new()
	PRESET.siapkan_lampu(isi_pemain, PRESET.LAMPU_ISI)
	add_child(isi_pemain)
	muat_json()
	siapkan_plaza_tetap()
	siapkan_plang_bandung()
	kurir = get_node_or_null("../../Kurir") as Node3D
	perbarui_streaming(true)
	var kehidupan := KEHIDUPAN.new()
	kehidupan.name = "KehidupanOSM"
	add_child(kehidupan)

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
	gaya_gedung = FASAD.alokasikan_gaya(chunks_data)
	var meta: Dictionary = data_osm.get("meta", {})
	chunk_size = float(meta.get("chunk_size", 120.0))

func siapkan_plaza_tetap() -> void:
	# Hanya dua plaza unik. Tetap hidup lintas chunk agar pembuatan mesh,
	# NPC dan pipeline paving selesai sebelum kontrol berpindah ke pemain.
	for chunk in chunks_data.values():
		for taman in chunk.get("taman", []):
			var nama := str(taman.get("nama", ""))
			if nama not in ["Taman Braga", "Alun-Alun Kota Bandung"] or posisi_plaza.has(nama):
				continue
			var braga := nama == "Taman Braga"
			var pusat: Array = taman.pusat
			var lokasi := Vector3(pusat[0], 0.035, float(pusat[1]) + 1.41)
			posisi_plaza[nama] = lokasi
			var plaza := PLAZA.new()
			plaza.name = "PlazaBraga" if braga else "PlazaAlunAlun"
			plaza.judul = "BRAGA" if braga else "ALUN-ALUN"
			plaza.position = lokasi
			add_child(plaza)

func siapkan_plang_bandung() -> void:
	var tanda_list: Array = data_osm.get("tanda", [])
	if tanda_list.is_empty():
		return
	var wadah := Node3D.new()
	wadah.name = "PlangBandung"
	add_child(wadah)

	var mesh_tiang := CylinderMesh.new()
	mesh_tiang.top_radius = 0.045
	mesh_tiang.bottom_radius = 0.055
	mesh_tiang.height = 3.1
	mesh_tiang.radial_segments = 10
	mesh_tiang.rings = 1

	var mat_tiang := StandardMaterial3D.new()
	mat_tiang.albedo_color = Color("242c38")
	mat_tiang.roughness = 0.45
	mat_tiang.metallic = 0.55

	var mat_papan := StandardMaterial3D.new()
	mat_papan.albedo_color = Color("165c3b")
	mat_papan.roughness = 0.36

	var mat_bingkai := StandardMaterial3D.new()
	mat_bingkai.albedo_color = Color("e8ece8")
	mat_bingkai.roughness = 0.35

	var mat_neon := StandardMaterial3D.new()
	mat_neon.albedo_color = Color("42fff0")
	mat_neon.emission_enabled = true
	mat_neon.emission = Color("42fff0")
	mat_neon.emission_energy_multiplier = 1.6

	for idx in tanda_list.size():
		var item: Dictionary = tanda_list[idx]
		var nama := str(item.get("nama", ""))
		var p_arr: Array = item.get("pos", [0.0, 0.0])
		if nama.is_empty() or p_arr.size() < 2:
			continue
		var p2 := Vector2(float(p_arr[0]), float(p_arr[1]))
		var cx := floori(p2.x / chunk_size)
		var cz := floori(p2.y / chunk_size)

		var jarak_terbaik := INF
		var titik_terbaik := p2 + Vector2(3.0, 0.0)
		var yaw := 0.0
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var chunk: Dictionary = chunks_data.get("%d,%d" % [cx + dx, cz + dz], {})
				for seg in chunk.get("jalan", []):
					var a := Vector2(float(seg.a[0]), float(seg.a[1]))
					var b := Vector2(float(seg.b[0]), float(seg.b[1]))
					var ab := b - a
					if ab.length_squared() < 1.0:
						continue
					var dekat := Geometry2D.get_closest_point_to_segment(p2, a, b)
					var d := p2.distance_to(dekat)
					if d < jarak_terbaik:
						var u := ab.normalized()
						var kanan := Vector2(-u.y, u.x)
						var sisi := 1.0 if (p2 - dekat).dot(kanan) >= 0.0 else -1.0
						var calon := dekat + kanan * (float(seg.lebar) * 0.5 + 0.95) * sisi
						if not DETAIL.INTI.grow(0.5).has_point(calon):
							jarak_terbaik = d
							titik_terbaik = calon
							yaw = atan2(u.x, u.y)
		if jarak_terbaik > 35.0:
			titik_terbaik = p2 + Vector2(3.0, 0.0)
			if DETAIL.INTI.grow(0.5).has_point(titik_terbaik):
				titik_terbaik = p2

		var plang := Node3D.new()
		plang.name = "Plang_%02d" % idx
		plang.position = Vector3(titik_terbaik.x, 0.0, titik_terbaik.y)
		plang.rotation.y = yaw
		wadah.add_child(plang)

		var tiang := MeshInstance3D.new()
		tiang.mesh = mesh_tiang
		tiang.material_override = mat_tiang
		tiang.position = Vector3(0.0, 1.55, 0.0)
		tiang.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tiang.visibility_range_end = 48.0
		tiang.visibility_range_end_margin = 4.0
		plang.add_child(tiang)

		var teks := nama.to_upper()
		var lebar_papan := clampf(teks.length() * 0.11 + 0.44, 1.35, 2.55)
		var mesh_bingkai := BoxMesh.new()
		mesh_bingkai.size = Vector3(lebar_papan + 0.08, 0.44, 0.045)
		var bingkai := MeshInstance3D.new()
		bingkai.mesh = mesh_bingkai
		bingkai.material_override = mat_bingkai
		bingkai.position = Vector3(0.0, 2.66, 0.0)
		bingkai.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bingkai.visibility_range_end = 48.0
		bingkai.visibility_range_end_margin = 4.0
		plang.add_child(bingkai)

		var mesh_papan := BoxMesh.new()
		mesh_papan.size = Vector3(lebar_papan, 0.36, 0.056)
		var papan := MeshInstance3D.new()
		papan.mesh = mesh_papan
		papan.material_override = mat_papan
		papan.position = Vector3(0.0, 2.66, 0.0)
		papan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		papan.visibility_range_end = 48.0
		papan.visibility_range_end_margin = 4.0
		plang.add_child(papan)

		var mesh_strip := BoxMesh.new()
		mesh_strip.size = Vector3(lebar_papan, 0.032, 0.062)
		var strip := MeshInstance3D.new()
		strip.mesh = mesh_strip
		strip.material_override = mat_neon
		strip.position = Vector3(0.0, 2.41, 0.0)
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		strip.visibility_range_end = 48.0
		strip.visibility_range_end_margin = 4.0
		plang.add_child(strip)

		var skala_font := minf(0.16, (lebar_papan - 0.18) / maxf(1.0, teks.length() * 0.58))
		for sisi_z in [-1.0, 1.0]:
			var lbl := Label3D.new()
			lbl.font = KIT.FONT_DECO
			lbl.font_size = 96
			lbl.pixel_size = skala_font / 96.0
			lbl.outline_size = 0
			lbl.text = teks
			lbl.modulate = Color.WHITE
			lbl.double_sided = false
			lbl.position = Vector3(0.0, 2.66, 0.032 * sisi_z)
			if sisi_z < 0.0:
				lbl.rotation.y = PI
			lbl.visibility_range_end = 48.0
			lbl.visibility_range_end_margin = 4.0
			plang.add_child(lbl)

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

func buat_pool(pool: Array[OmniLight3D], jumlah: int, profil: Array) -> void:
	for i in jumlah:
		var lampu := OmniLight3D.new()
		PRESET.siapkan_lampu(lampu, profil)
		add_child(lampu)
		pool.append(lampu)

func _process(dt: float) -> void:
	var fokus := posisi_fokus()
	perbarui_streaming(false)
	antre_chunk_di_depan(fokus, dt)
	if chunk_sedang_muat.is_empty() and not muatan.is_empty():
		var k: String = muatan.pop_front()
		if not chunk_aktif.has(k):
			chunk_sedang_muat = k
			muat_chunk(k, true)
	var kamera := get_viewport().get_camera_3d()
	if kamera != null:
		var posisi := kamera.global_position - kamera.global_basis.z * 3.2
		isi_pemain.visible = not DETAIL.INTI.has_point(Vector2(posisi.x, posisi.z))
		if isi_pemain.visible:
			isi_pemain.global_position = posisi + Vector3.UP * 1.3
	jeda_lampu -= dt
	if jeda_lampu <= 0.0:
		jeda_lampu = 0.16
		isi_pool(lampu_jalan, fokus, false)
		isi_pool(lampu_toko, fokus, true)

func antre_chunk_di_depan(fokus: Vector3, dt: float) -> void:
	var lalu := fokus_lalu
	fokus_lalu = fokus
	if not lalu.is_finite() or not muatan.is_empty() or dt <= 0.0 or radius_lepas <= radius_muat:
		return
	var arah := Vector2(fokus.x - lalu.x, fokus.z - lalu.z)
	if arah.length_squared() < 16.0 * dt * dt or arah.length_squared() > 64.0:
		return
	var pos := Vector2(fokus.x, fokus.z)
	var pusat := Vector2i((pos / chunk_size).floor())
	var offset := pos - Vector2(pusat) * chunk_size
	var x_dominan := absf(arah.x) > absf(arah.y)
	var komponen := arah.x if x_dominan else arah.y
	var posisi := offset.x if x_dominan else offset.y
	var sisa := chunk_size - posisi if komponen > 0.0 else posisi
	if sisa > 54.0:
		return
	var langkah := (radius_muat + 1) * (1 if komponen > 0.0 else -1)
	for i in range(-radius_muat, radius_muat + 1):
		var jarak_chunk := Vector2i(langkah, i) if x_dominan else Vector2i(i, langkah)
		var target := pusat + jarak_chunk
		var k := "%d,%d" % [target.x, target.y]
		if chunks_data.has(k) and not chunk_aktif.has(k):
			muatan.append(k)

func isi_pool(pool: Array[OmniLight3D], fokus: Vector3, toko: bool) -> void:
	var pilihan: Array[Vector3] = []
	var jarak: Array[float] = []
	var warna: Array[Color] = []
	var batas := PRESET.JANGKAUAN_AKTIF if not toko else 22.0
	if not DETAIL.INTI.has_point(Vector2(fokus.x, fokus.z)):
		for chunk in chunk_aktif.values():
			var ornamen = chunk.get_node("DetailOSM")
			var daftar: PackedVector3Array = ornamen.calon_toko if toko else ornamen.calon_jalan
			for titik in daftar:
				var d := fokus.distance_squared_to(titik)
				if d > batas * batas:
					continue
				var i := jarak.bsearch(d)
				if i >= pool.size():
					continue
				pilihan.insert(i, titik)
				jarak.insert(i, d)
				if toko:
					warna.insert(i, ornamen.warna_toko[titik])
				if pilihan.size() > pool.size():
					pilihan.pop_back()
					jarak.pop_back()
					if toko:
						warna.pop_back()
	for i in pool.size():
		var lampu := pool[i]
		lampu.visible = i < pilihan.size()
		if lampu.visible:
			lampu.global_position = pilihan[i]
			if toko:
				lampu.light_color = warna[i]
			var energi: float = PRESET.LAMPU_TOKO[1] if toko else PRESET.LAMPU_JALAN[1]
			lampu.light_energy = energi * (1.0 - smoothstep(batas * 0.65, batas, sqrt(jarak[i])))

func perbarui_streaming(paksa: bool) -> void:
	if chunks_data.is_empty():
		return
	if muat_semua_untuk_foto:
		for k in chunks_data.keys():
			if not chunk_aktif.has(k) and k != chunk_sedang_muat:
				muat_chunk(str(k))
		return

	var pos := posisi_fokus()
	var c_pusat := Vector2i(floori(pos.x / chunk_size), floori(pos.z / chunk_size))
	if not paksa and c_pusat == chunk_terakhir:
		return
	chunk_terakhir = c_pusat

	muatan.clear()
	var pusat := "%d,%d" % [c_pusat.x, c_pusat.y]
	if chunks_data.has(pusat) and not chunk_aktif.has(pusat) and pusat != chunk_sedang_muat:
		muat_chunk(pusat)
	for dx in range(-radius_muat, radius_muat + 1):
		for dz in range(-radius_muat, radius_muat + 1):
			var k := "%d,%d" % [c_pusat.x + dx, c_pusat.y + dz]
			if chunks_data.has(k) and not chunk_aktif.has(k):
				muatan.append(k)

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

func jeda_pembangunan(k: String, bagian: String, mulai: int) -> void:
	if profil_chunk:
		jejak_chunk.append({"k": k, "bagian": bagian, "kerja_us": Time.get_ticks_usec() - mulai})
	await get_tree().process_frame

func muat_chunk(k: String, bertahap := false) -> void:
	if not bertahap and chunk_sedang_muat == k:
		while chunk_sedang_muat == k:
			await get_tree().process_frame
	if chunk_aktif.has(k):
		return
	var mulai := Time.get_ticks_usec()
	var mulai_potongan := mulai
	var raw: Dictionary = chunks_data.get(k, {})
	if raw.is_empty():
		if bertahap:
			chunk_sedang_muat = ""
		return
	var parts := k.split(",")
	var cx := int(parts[0])
	var cz := int(parts[1])

	var root_chunk := Node3D.new()
	root_chunk.name = "ChunkOSM_%s" % k.replace(",", "_")
	# Chunk antrean sudah punya induk, sehingga dibersihkan jika scene ditutup
	# di tengah coroutine. Baru masukkan ke chunk_aktif setelah selesai.
	if bertahap:
		add_child(root_chunk)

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

	var detail := DETAIL.new()
	detail.name = "DetailOSM"
	root_chunk.add_child(detail)
	detail.mulai()
	var tile := Rect2(cx * chunk_size, cz * chunk_size, chunk_size, chunk_size)
	var st_dasar := permukaan()
	var batas_x := [tile.position.x, clampf(DETAIL.INTI.position.x, tile.position.x, tile.end.x),
		clampf(DETAIL.INTI.end.x, tile.position.x, tile.end.x), tile.end.x]
	var batas_z := [tile.position.y, clampf(DETAIL.INTI.position.y, tile.position.y, tile.end.y),
		clampf(DETAIL.INTI.end.y, tile.position.y, tile.end.y), tile.end.y]
	for x in 3:
		for z in 3:
			var area := Rect2(batas_x[x], batas_z[z], batas_x[x + 1] - batas_x[x], batas_z[z + 1] - batas_z[z])
			if area.has_area() and not DETAIL.INTI.has_point(area.get_center()):
				tambah_poligon_datar(st_dasar, [[area.position.x, area.position.y], [area.end.x, area.position.y],
					[area.end.x, area.end.y], [area.position.x, area.end.y]], -0.021, Color("42444f"))
	pasang_mesh(root_chunk, st_dasar, "DasarOSM", mat_jalan_osm)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var tetangga: Dictionary = chunks_data.get("%d,%d" % [cx + dx, cz + dz], {})
			for seg in tetangga.get("jalan", []):
				detail.catat_jalan(titik_jalan(seg.a), titik_jalan(seg.b), float(seg.lebar) * 0.5)
			for b in tetangga.get("gedung", []):
				var tapak := PackedVector2Array()
				for pt in b.pts:
					tapak.append(Vector2(pt[0], pt[1]))
				detail.tapak_gedung.append(tapak)

	if bertahap and Time.get_ticks_usec() - mulai_potongan >= ANGGARAN_CHUNK_US:
		await jeda_pembangunan(k, "data", mulai_potongan)
		mulai_potongan = Time.get_ticks_usec()
	var siap_data := Time.get_ticks_usec() if profil_chunk else 0
	# 1. Jalan & Trotoar
	var jalan_list: Array = raw.get("jalan", [])
	if not jalan_list.is_empty():
		var st_j := permukaan()
		var st_trotoar := permukaan()
		var st_marka := permukaan()
		for seg in jalan_list:
			tambah_segmen_jalan(st_j, st_trotoar, st_marka, seg, detail)
			jembatani_pijakan(sb_lantai, seg)
			if bertahap and Time.get_ticks_usec() - mulai_potongan >= ANGGARAN_CHUNK_US:
				await jeda_pembangunan(k, "jalan", mulai_potongan)
				mulai_potongan = Time.get_ticks_usec()
		var aspal := pasang_mesh(root_chunk, st_j, "JalanOSM", PRESET.ASPAL)
		if aspal != null:
			aspal.set_instance_shader_parameter("lembut_genangan", 1.0)
			aspal.set_instance_shader_parameter("cahaya_dasar", 0.11)
		pasang_mesh(root_chunk, st_trotoar, "TrotoarOSM", PRESET.BETON)
		pasang_mesh(root_chunk, st_marka, "MarkaOSM", mat_jalan_osm)

	# 2. Taman (Alun-alun & Taman Braga)
	var taman_list: Array = raw.get("taman", [])
	if not taman_list.is_empty():
		var st_t := SurfaceTool.new()
		st_t.begin(Mesh.PRIMITIVE_TRIANGLES)
		for pk in taman_list:
			var pts: Array = pk.get("pts", [])
			tambah_poligon_datar(st_t, pts, 0.032, Color("2e6e48"))
			var nama_taman := str(pk.get("nama", ""))
			if posisi_plaza.has(nama_taman):
				var lokasi := posisi_plaza[nama_taman]
				var ruang := Vector2(lokasi.x, lokasi.z)
				if nama_taman != "Taman Braga":
					detail.hijaukan_taman(pts, Rect2(ruang - Vector2(4.6, 9.0), Vector2(9.2, 13.8)))
				for offset in [Vector3(2.65, 0, 5.0), Vector3(-2.35, 0, 5.6)]:
					detail.tanam(lokasi + offset)
			else:
				detail.hijaukan_taman(pts)
		var mesh_t := st_t.commit()
		if mesh_t != null and mesh_t.get_surface_count() > 0:
			var mi_t := MeshInstance3D.new()
			mi_t.name = "TamanOSM"
			mi_t.mesh = mesh_t
			mi_t.material_override = mat_jalan_osm
			mi_t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_chunk.add_child(mi_t)

	var siap_jalan := Time.get_ticks_usec() if profil_chunk else 0
	# 3. Massa dan fasad gedung, dengan satu collision per chunk.
	var gedung_list: Array = raw.get("gedung", [])
	if not gedung_list.is_empty():
		var st_g := SurfaceTool.new()
		st_g.begin(Mesh.PRIMITIVE_TRIANGLES)
		var col_faces := PackedVector3Array()
		for b in gedung_list:
			tambah_gedung_blockout(st_g, col_faces, b, detail)
			if bertahap and Time.get_ticks_usec() - mulai_potongan >= ANGGARAN_CHUNK_US:
				await jeda_pembangunan(k, "gedung", mulai_potongan)
				mulai_potongan = Time.get_ticks_usec()
		if bertahap:
			await jeda_pembangunan(k, "sebelum mesh dan collision", mulai_potongan)
			mulai_potongan = Time.get_ticks_usec()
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

	if bertahap and Time.get_ticks_usec() - mulai_potongan >= ANGGARAN_CHUNK_US:
		await jeda_pembangunan(k, "collision", mulai_potongan)
		mulai_potongan = Time.get_ticks_usec()
	var siap_gedung := Time.get_ticks_usec() if profil_chunk else 0
	detail.selesai()
	var siap_batch := Time.get_ticks_usec() if profil_chunk else 0
	if not bertahap:
		add_child(root_chunk)
	chunk_aktif[k] = root_chunk
	if bertahap:
		chunk_sedang_muat = ""
		var jarak := Vector2i(cx, cz) - chunk_terakhir
		if maxi(absi(jarak.x), absi(jarak.y)) > radius_lepas:
			chunk_aktif.erase(k)
			root_chunk.queue_free()
	if profil_chunk:
		var akhir := Time.get_ticks_usec()
		if bertahap:
			jejak_chunk.append({"k": k, "bagian": "batch", "kerja_us": akhir - mulai_potongan})
		else:
			jejak_chunk.append({"k": k, "data": siap_data - mulai, "jalan": siap_jalan - siap_data,
				"gedung": siap_gedung - siap_jalan, "batch": siap_batch - siap_gedung, "pasang": akhir - siap_batch})


func permukaan() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func pasang_mesh(induk: Node3D, st: SurfaceTool, nama: String, mat: Material) -> MeshInstance3D:
	var mesh := st.commit()
	if mesh == null or mesh.get_surface_count() == 0:
		return null
	var hasil := MeshInstance3D.new()
	hasil.name = nama
	hasil.mesh = mesh
	hasil.material_override = mat
	hasil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	induk.add_child(hasil)
	return hasil

func titik_jalan(xz: Array) -> Vector3:
	return Vector3(xz[0], 0, xz[1])

func jembatani_pijakan(lantai: StaticBody3D, seg: Dictionary) -> void:
	# OSM mengelompokkan segmen berdasarkan titik tengah. Beberapa ruas
	# melintasi petak yang tidak memiliki lantai chunk sendiri.
	var a := titik_jalan(seg.a)
	var b := titik_jalan(seg.b)
	var panjang := a.distance_to(b)
	if panjang < 0.05:
		return
	var sampel := ceili(panjang / 4.0)
	for i in sampel + 1:
		var p := a.lerp(b, float(i) / sampel)
		var k := "%d,%d" % [floori(p.x / chunk_size), floori(p.z / chunk_size)]
		if chunks_data.has(k):
			continue
		var arah := a.direction_to(b)
		var col := CollisionShape3D.new()
		var bentuk := BoxShape3D.new()
		bentuk.size = Vector3(float(seg.lebar), 0.10, panjang + 0.4)
		col.shape = bentuk
		col.position = (a + b) * 0.5 - Vector3.UP * 0.054
		col.rotation.y = atan2(arah.x, arah.z)
		lantai.add_child(col)
		return

func tambah_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, col: Color) -> void:
	# Godot menganggap winding searah jarum jam sebagai muka depan.
	if (p1 - p0).cross(p2 - p0).dot(n) > 0.0:
		var tukar := p1
		p1 = p3
		p3 = tukar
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

func petak_jalan(st: SurfaceTool, a: Vector3, b: Vector3, kanan: Vector3,
		kiri: float, luar: float, y: float, warna: Color) -> void:
	var angkat := Vector3.UP * y
	tambah_quad(st, a + kanan * kiri + angkat, a + kanan * luar + angkat,
		b + kanan * luar + angkat, b + kanan * kiri + angkat, Vector3.UP, warna)

func tambah_segmen_jalan(st: SurfaceTool, trotoar: SurfaceTool, marka: SurfaceTool,
		seg: Dictionary, detail: Node3D) -> void:
	var a0 := titik_jalan(seg.a)
	var b0 := titik_jalan(seg.b)
	var setengah := float(seg.lebar) * 0.5
	for pasangan in keluar_dari_inti(a0, b0):
		var a: Vector3 = pasangan[0]
		var b: Vector3 = pasangan[1]
		var panjang := a.distance_to(b)
		if panjang < 0.05:
			continue
		var u := a.direction_to(b)
		var kanan := Vector3(-u.z, 0.0, u.x)
		var sambung := setengah * 0.24
		var awal := a if DETAIL.INTI.grow(1.0).has_point(Vector2(a.x, a.z)) else a - u * sambung
		var akhir := b if DETAIL.INTI.grow(1.0).has_point(Vector2(b.x, b.z)) else b + u * sambung
		petak_jalan(st, awal, akhir, kanan, -setengah, setengah, 0.002, Color.WHITE)
		var jalan_kendaraan := str(seg.kelas) not in ["footway", "steps", "path", "pedestrian", "cycleway"]
		for sisi in [-1.0, 1.0]:
			var tepi := setengah * float(sisi)
			# Trotoar menyatu dengan lantai collision chunk supaya tidak membuat undakan palsu.
			petak_jalan(trotoar, a, b, kanan, tepi, tepi + float(sisi) * 1.65, 0.0, Color.WHITE)
			if jalan_kendaraan:
				petak_jalan(marka, a, b, kanan, tepi * 0.94 - 0.035, tepi * 0.94 + 0.035, 0.012, Color("b6bdc3"))
		if jalan_kendaraan and setengah >= 2.7:
			for jarak in range(1, floori(panjang), 6):
				petak_jalan(marka, a + u * jarak, a + u * minf(jarak + 2.25, panjang),
					kanan, -0.07, 0.07, 0.013, warna_marka)
		detail.tepi_jalan(a, b, setengah)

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

func tambah_gedung_blockout(st: SurfaceTool, col_faces: PackedVector3Array, b: Dictionary, detail: Node3D) -> void:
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
	var seed_bangunan := absi(hash(Vector2(pusat[0], pusat[1])))
	var gaya: int = gaya_gedung.get(Vector2(pusat[0], pusat[1]), seed_bangunan % 6)
	poly2 = FASAD.bulatkan(poly2, [0.36, 1.25, 0.0, 1.65, 0.0, 0.62][gaya])
	tinggi = maxf(3.65, tinggi + (float(seed_bangunan % 5) - 2.0) * 0.24)
	var warna_dinding := Color(FASAD.WARNA[gaya])
	warna_dinding.a = (gaya + 1.0) / 7.0
	var warna_atap := warna_dinding.lightened(0.14)

	# Hitung orientasi poligon (signed area) untuk normal dinding luar
	var area2 := 0.0
	for i in poly2.size():
		var p0 := poly2[i]
		var p1 := poly2[(i + 1) % poly2.size()]
		area2 += (p0.x * p1.y - p1.x * p0.y)
	var sign_n := 1.0 if area2 >= 0.0 else -1.0

	var fasad := Transform3D.IDENTITY
	var lebar_fasad := 0.0
	var skor_terbaik := -INF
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
		var lebar := edge.length()
		var tengah := (a + c) * 0.5
		var f := Transform3D(Basis(Vector3.UP, atan2(n.x, n.z)), Vector3(tengah.x, 0, tengah.y))
		var skor := skor_fasad(detail, tengah, n2, lebar)
		if skor > skor_terbaik:
			skor_terbaik = skor
			fasad = f
			lebar_fasad = lebar
		FASAD.ornamen(detail, f, lebar, tinggi, gaya)
	var lebar_unit := FASAD.lebar_toko(lebar_fasad, seed_bangunan)
	if lebar_unit.is_empty():
		# Tapak sempit mendapat akses servis dan kaca atas.
		detail.kotak(fasad, "dinding", Vector3(0, 1.09, 0.06), Vector3(minf(lebar_fasad * 0.7, 1.1), 2.18, 0.10), "41545e")
		detail.kotak(fasad, "jendela", Vector3(0, 2.22, 0.13), Vector3(minf(lebar_fasad * 0.65, 0.95), 0.27, 0.05), "d8aa70")
		detail.jumlah_toko += 1
	else:
		var x := -lebar_fasad * 0.5 + 0.095
		for i in lebar_unit.size():
			var w := lebar_unit[i]
			var f := fasad.translated_local(Vector3(x + w * 0.5, 0, 0))
			var nama := "KOPI SELA" if gaya == 0 and i == 0 else ""
			detail.toko(f, w, seed_bangunan + i, nama, gaya)
			x += w + 0.32

	var idx := Geometry2D.triangulate_polygon(poly2)
	if idx.size() >= 3:
		var titik := (poly2[idx[0]] + poly2[idx[1]] + poly2[idx[2]]) / 3.0
		var jarak_tepi := INF
		for i in poly2.size():
			var dekat := Geometry2D.get_closest_point_to_segment(titik, poly2[i], poly2[(i + 1) % poly2.size()])
			jarak_tepi = minf(jarak_tepi, titik.distance_to(dekat))
		var ukuran := minf(jarak_tepi * 1.25, 5.0)
		if ukuran > 0.55:
			FASAD.atap(detail, titik, tinggi, ukuran, gaya)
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

func skor_fasad(detail: Node3D, tengah: Vector2, normal: Vector2, lebar: float) -> float:
	var skor := minf(lebar, 15.0) * 0.25 - 35.0
	if lebar < 1.6:
		return skor - 40.0
	for r in detail.ruas:
		var a := Vector2(r.x, r.y)
		var b := Vector2(r.z, r.w)
		var arah := Geometry2D.get_closest_point_to_segment(tengah, a, b) - tengah
		var jarak := arah.length()
		if jarak < 0.1 or jarak > 70.0:
			continue
		var hadap := normal.dot(arah / jarak)
		skor = maxf(skor, hadap * 12.0 - jarak * 0.65 + minf(lebar, 18.0) * 0.42)
	return skor
