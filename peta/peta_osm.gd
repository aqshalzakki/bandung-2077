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
var atmosfer_kota := 0.0  # 0 di inti Braga, 1 di kota OSM; dipakai untuk kabut kedalaman
var fokus_lalu := Vector3.INF
var chunk_sedang_muat := ""
var posisi_plaza: Dictionary[String, Vector3] = {}
var profil_chunk := false
var jejak_chunk: Array[Dictionary] = []
var warna_marka := Color("cdb47b")
const WARNA_ZEBRA := Color("e9edf0")
var derajat_simpul := {}  # titik ujung ruas jalan kendaraan -> jumlah ruas yang bertemu
var zona_larangan_global: Array[Vector3] = []

func _ready() -> void:
	mat_jalan_osm = StandardMaterial3D.new()
	mat_jalan_osm.vertex_color_use_as_albedo = true
	mat_jalan_osm.vertex_color_is_srgb = true
	mat_jalan_osm.roughness = 0.52
	mat_jalan_osm.metallic_specular = 0.65
	mat_jalan_osm.cull_mode = BaseMaterial3D.CULL_DISABLED

	mat_gedung_osm = ShaderMaterial.new()
	mat_gedung_osm.shader = preload("res://material/fasad_osm.gdshader")
	mat_gedung_osm.set_shader_parameter("tekstur_bata", preload("res://textures/brick_wall_001_Diffuse.jpg"))
	mat_gedung_osm.set_shader_parameter("tekstur_beton", preload("res://textures/concrete_wall_001_Diffuse.jpg"))
	mat_gedung_osm.set_shader_parameter("kasar_bata", preload("res://textures/brick_wall_001_Rough.jpg"))
	mat_gedung_osm.set_shader_parameter("kasar_beton", preload("res://textures/concrete_wall_001_Rough.jpg"))
	mat_gedung_osm.set_shader_parameter("normal_bata", preload("res://textures/brick_wall_001_nor_gl.jpg"))
	mat_gedung_osm.set_shader_parameter("normal_beton", preload("res://textures/concrete_wall_001_nor_gl.jpg"))
	mat_gedung_osm.set_shader_parameter("peta_noda", preload("res://material/GenanganNoise.tres"))
	mat_gedung_osm.set_shader_parameter("tekstur_plester", preload("res://textures/red_plaster_weathered_Diffuse.jpg"))
	mat_gedung_osm.set_shader_parameter("kasar_plester", preload("res://textures/red_plaster_weathered_Rough.jpg"))
	mat_gedung_osm.set_shader_parameter("normal_plester", preload("res://textures/red_plaster_weathered_nor_gl.jpg"))

	buat_pool(lampu_jalan, PRESET.JUMLAH_LAMPU_JALAN, PRESET.LAMPU_JALAN)
	buat_pool(lampu_toko, PRESET.JUMLAH_LAMPU_TOKO, PRESET.LAMPU_TOKO)
	isi_pemain = OmniLight3D.new()
	PRESET.siapkan_lampu(isi_pemain, PRESET.LAMPU_ISI)
	add_child(isi_pemain)
	muat_json()
	siapkan_plaza_tetap()
	siapkan_plang_bandung()
	siapkan_landmark_bandung()
	kurir = get_node_or_null("../../MC") as Node3D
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
			zona_larangan_global.append(Vector3(lokasi.x, lokasi.z, 6.2))

func titik_aman_plang(titik: Vector2, cx: int, cz: int) -> bool:
	if DETAIL.INTI.grow(0.5).has_point(titik):
		return false
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var chunk: Dictionary = chunks_data.get("%d,%d" % [cx + dx, cz + dz], {})
			for seg in chunk.get("jalan", []):
				var a := Vector2(float(seg.a[0]), float(seg.a[1]))
				var b := Vector2(float(seg.b[0]), float(seg.b[1]))
				var dekat := Geometry2D.get_closest_point_to_segment(titik, a, b)
				if titik.distance_squared_to(dekat) < pow(float(seg.lebar) * 0.5 + 0.15, 2):
					return false
			for b in chunk.get("gedung", []):
				var poly := PackedVector2Array()
				for pt in b.pts:
					poly.append(Vector2(float(pt[0]), float(pt[1])))
				if Geometry2D.is_point_in_polygon(titik, poly):
					return false
				for off in [Vector2(0.45, 0.0), Vector2(-0.45, 0.0), Vector2(0.0, 0.45), Vector2(0.0, -0.45)]:
					if Geometry2D.is_point_in_polygon(titik + off, poly):
						return false
	return true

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
						var setengah := float(seg.lebar) * 0.5
						for s_coba in [sisi, -sisi]:
							for jarak_tepi in [setengah + 0.95, setengah + 0.65]:
								var calon: Vector2 = dekat + kanan * float(jarak_tepi) * float(s_coba)
								if titik_aman_plang(calon, cx, cz):
									jarak_terbaik = d
									titik_terbaik = calon
									yaw = atan2(u.x, u.y)
									break
							if jarak_terbaik == d:
								break
		if jarak_terbaik > 35.0:
			for off in [Vector2(3.0, 0.0), Vector2(-3.0, 0.0), Vector2(0.0, 3.0), Vector2(0.0, -3.0)]:
				if titik_aman_plang(p2 + off, cx, cz):
					titik_terbaik = p2 + off
					break
		zona_larangan_global.append(Vector3(titik_terbaik.x, titik_terbaik.y, 2.8))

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
			lbl.font = KIT.FONT_PAPAN
			lbl.font_size = 96
			lbl.pixel_size = skala_font / 96.0
			lbl.outline_size = 4
			lbl.outline_modulate = Color("0c2017", 0.65)
			lbl.shaded = true
			lbl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			lbl.text = teks
			lbl.modulate = Color.WHITE
			lbl.double_sided = false
			lbl.position = Vector3(0.0, 2.66, 0.032 * sisi_z)
			if sisi_z < 0.0:
				lbl.rotation.y = PI
			lbl.visibility_range_end = 48.0
			lbl.visibility_range_end_margin = 4.0
			plang.add_child(lbl)

func siapkan_landmark_bandung() -> void:
	var wadah := Node3D.new()
	wadah.name = "LandmarkBandung"
	add_child(wadah)
	buat_bendera_kaa(wadah)
	buat_jpo_kutipan(wadah)
	buat_menara_masjid_raya(wadah, 0, Vector3(-268.0, 0.0, 444.0))
	buat_menara_masjid_raya(wadah, 1, Vector3(-276.0, 0.0, 492.0))
	zona_larangan_global.append(Vector3(-268.0, 444.0, 5.0))
	zona_larangan_global.append(Vector3(-276.0, 492.0, 5.0))
	buat_halte_tmb(wadah, "HalteTMB_AsiaAfrika", Vector3(36.0, 0.0, 444.5), PI + 0.12, "HALTE TMB  •  ASIA AFRIKA")
	zona_larangan_global.append(Vector3(36.0, 444.5, 4.8))
	buat_halte_tmb(wadah, "HalteTMB_Braga", Vector3(108.5, 0.0, 260.0), -PI * 0.5, "HALTE TMB  •  BRAGA - NARIPAN")
	zona_larangan_global.append(Vector3(108.5, 260.0, 4.8))

func buat_mat_landmark(hex: String, roughness := 0.55, metallic := 0.0, emisi := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	if alpha < 1.0:
		m.albedo_color.a = alpha
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = roughness
	m.metallic = metallic
	if emisi > 0.0:
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = emisi
	return m

func buat_kotak_landmark(induk: Node3D, pos: Vector3, ukuran: Vector3, mat: Material, jarak := 90.0, rot := Vector3.ZERO) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = ukuran
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = jarak
	mi.visibility_range_end_margin = 6.0
	induk.add_child(mi)
	return mi

func buat_silinder_landmark(induk: Node3D, pos: Vector3, r_atas: float, r_bawah: float, tinggi: float, mat: Material, segmen := 12, jarak := 90.0) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r_atas
	cm.bottom_radius = r_bawah
	cm.height = tinggi
	cm.radial_segments = segmen
	cm.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = jarak
	mi.visibility_range_end_margin = 6.0
	induk.add_child(mi)
	return mi

func buat_bendera_kaa(induk: Node3D) -> void:
	var grup := Node3D.new()
	grup.name = "BenderaKAA"
	induk.add_child(grup)

	var awal := Vector2(-13.79, 431.78)
	var akhir := Vector2(29.06, 436.66)
	var u := (akhir - awal).normalized()
	var utara := Vector2(u.y, -u.x)
	var yaw := atan2(u.x, u.y)

	var mat_tiang := buat_mat_landmark("d9dfe6", 0.35, 0.7)
	var mat_alas := buat_mat_landmark("2d323b", 0.6)
	var mat_plakat := buat_mat_landmark("1f2630", 0.45)
	var mat_neon := buat_mat_landmark("ffd088", 0.3, 0.0, 1.5)
	var warna_kaa := [
		["d62828", "f4f4f4"],
		["1b7a43", "f4f4f4"],
		["e09f24", "1d6fa5"],
		["1d6fa5", "f4f4f4"],
		["e76f28", "2b8a4e"],
		["22559c", "f2c94c"],
	]

	for i in 6:
		var t := 0.22 + i * 0.11
		var p2 := awal.lerp(akhir, t) + utara * 7.1
		var pos := Vector3(p2.x, 0.0, p2.y)
		zona_larangan_global.append(Vector3(p2.x, p2.y, 2.4))
		var tiang := Node3D.new()
		tiang.position = pos
		tiang.rotation.y = yaw
		grup.add_child(tiang)
		buat_kotak_landmark(tiang, Vector3(0.0, 0.22, 0.0), Vector3(0.32, 0.44, 0.32), mat_alas, 90.0)
		buat_silinder_landmark(tiang, Vector3(0.0, 3.2, 0.0), 0.035, 0.055, 6.0, mat_tiang, 10, 90.0)
		var pasang_w: Array = warna_kaa[i]
		buat_kotak_landmark(tiang, Vector3(0.0, 5.88, 0.56), Vector3(0.04, 0.30, 1.05), buat_mat_landmark(str(pasang_w[0]), 0.65), 90.0)
		buat_kotak_landmark(tiang, Vector3(0.0, 5.58, 0.56), Vector3(0.04, 0.30, 1.05), buat_mat_landmark(str(pasang_w[1]), 0.65), 90.0)

	var p_plakat := awal.lerp(akhir, 0.49) + utara * 7.25
	zona_larangan_global.append(Vector3(p_plakat.x, p_plakat.y, 2.4))
	var plakat := Node3D.new()
	plakat.name = "PlakatGedungMerdeka"
	plakat.position = Vector3(p_plakat.x, 0.0, p_plakat.y)
	plakat.rotation.y = atan2(-utara.x, -utara.y)
	grup.add_child(plakat)
	buat_kotak_landmark(plakat, Vector3(0.0, 0.72, 0.0), Vector3(3.4, 1.44, 0.28), mat_plakat, 90.0)
	buat_kotak_landmark(plakat, Vector3(0.0, 1.47, 0.0), Vector3(3.5, 0.06, 0.32), mat_neon, 90.0)
	var tm_plakat := TextMesh.new()
	tm_plakat.font = KIT.FONT_HERITAGE
	tm_plakat.font_size = 72
	tm_plakat.pixel_size = 0.22 / 72.0
	tm_plakat.depth = 0.032
	tm_plakat.curve_step = 1.8
	tm_plakat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tm_plakat.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tm_plakat.text = "GEDUNG MERDEKA  •  KAA 1955"
	var mat_kuningan := StandardMaterial3D.new()
	mat_kuningan.albedo_color = Color("e5c787")
	mat_kuningan.metallic = 0.78
	mat_kuningan.roughness = 0.28
	var mesh_plakat := MeshInstance3D.new()
	mesh_plakat.mesh = tm_plakat
	mesh_plakat.material_override = mat_kuningan
	mesh_plakat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_plakat.position = Vector3(0.0, 0.95, 0.153)
	mesh_plakat.visibility_range_end = 90.0
	plakat.add_child(mesh_plakat)

func buat_jpo_kutipan(induk: Node3D) -> void:
	var jpo := Node3D.new()
	jpo.name = "JPO_KutipanBandung"
	var u := (Vector2(-102.2, 421.76) - Vector2(-44.76, 428.09)).normalized()
	jpo.position = Vector3(-68.0, 0.0, 425.5)
	jpo.rotation.y = atan2(u.x, u.y)
	induk.add_child(jpo)

	var mat_baja := buat_mat_landmark("252c37", 0.48, 0.55)
	var mat_kaca := buat_mat_landmark("4f7b94", 0.18, 0.2, 0.0, 0.45)
	var mat_lampu := buat_mat_landmark("ffcf86", 0.3, 0.0, 1.8)
	var mat_aksen := buat_mat_landmark("42fff0", 0.3, 0.0, 1.3)

	for sx in [-7.8, 7.8]:
		var kaki_dunia := jpo.transform * Vector3(float(sx), 0.0, 0.0)
		zona_larangan_global.append(Vector3(kaki_dunia.x, kaki_dunia.z, 3.2))
		buat_kotak_landmark(jpo, Vector3(sx, 3.1, 0.0), Vector3(0.55, 6.2, 0.85), mat_baja, 110.0)
		buat_kotak_landmark(jpo, Vector3(sx, 0.35, 0.0), Vector3(0.85, 0.70, 1.15), mat_baja, 110.0)
	buat_kotak_landmark(jpo, Vector3(0.0, 5.40, 0.0), Vector3(16.4, 0.85, 1.50), mat_baja, 110.0)
	buat_kotak_landmark(jpo, Vector3(0.0, 4.95, 0.0), Vector3(15.0, 0.06, 0.28), mat_lampu, 110.0)
	for sz in [-0.68, 0.68]:
		buat_kotak_landmark(jpo, Vector3(0.0, 6.32, sz), Vector3(16.2, 0.92, 0.06), mat_kaca, 110.0)
		buat_kotak_landmark(jpo, Vector3(0.0, 6.80, sz), Vector3(16.4, 0.08, 0.10), mat_baja, 110.0)
		buat_kotak_landmark(jpo, Vector3(0.0, 5.02, sz * 1.12), Vector3(15.6, 0.04, 0.04), mat_aksen, 110.0)

	var tm_jpo := TextMesh.new()
	tm_jpo.font = KIT.FONT_HERITAGE
	tm_jpo.font_size = 72
	tm_jpo.pixel_size = 0.28 / 72.0
	tm_jpo.depth = 0.04
	tm_jpo.curve_step = 1.8
	tm_jpo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tm_jpo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tm_jpo.text = "DAN BANDUNG BAGIKU BUKAN CUMA MASALAH GEOGRAFIS"
	var mat_jpo := StandardMaterial3D.new()
	mat_jpo.albedo_color = Color("fff3d9")
	mat_jpo.emission_enabled = true
	mat_jpo.emission = Color("fff3d9")
	mat_jpo.emission_energy_multiplier = 0.9
	for sisi_z in [-1.0, 1.0]:
		var m_jpo := MeshInstance3D.new()
		m_jpo.mesh = tm_jpo
		m_jpo.material_override = mat_jpo
		m_jpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m_jpo.position = Vector3(0.0, 5.42, 0.768 * sisi_z)
		if sisi_z < 0.0:
			m_jpo.rotation.y = PI
		m_jpo.visibility_range_end = 110.0
		jpo.add_child(m_jpo)

func buat_menara_masjid_raya(induk: Node3D, idx: int, pos: Vector3) -> void:
	var menara := Node3D.new()
	menara.name = "MenaraMasjidRaya_%d" % idx
	menara.position = pos
	induk.add_child(menara)

	var mat_batu := buat_mat_landmark("ded8cc", 0.68)
	var mat_hijau := buat_mat_landmark("2f6e49", 0.45)
	var mat_emas := buat_mat_landmark("d4a94e", 0.28, 0.75, 0.35)
	var mat_jendela := buat_mat_landmark("ffcf86", 0.25, 0.0, 1.35)

	buat_kotak_landmark(menara, Vector3(0.0, 2.5, 0.0), Vector3(6.0, 5.0, 6.0), mat_batu, 420.0)
	buat_kotak_landmark(menara, Vector3(0.0, 5.1, 0.0), Vector3(6.3, 0.45, 6.3), mat_hijau, 420.0)
	buat_kotak_landmark(menara, Vector3(0.0, 22.5, 0.0), Vector3(4.8, 35.0, 4.8), mat_batu, 420.0)
	for tingkat in 7:
		var y := 9.0 + tingkat * 4.4
		buat_kotak_landmark(menara, Vector3(0.0, y, 0.0), Vector3(5.04, 0.24, 5.04), mat_hijau, 420.0)
		buat_kotak_landmark(menara, Vector3(0.0, y + 1.9, 0.0), Vector3(4.96, 1.6, 1.5), mat_jendela, 420.0)
		buat_kotak_landmark(menara, Vector3(0.0, y + 1.9, 0.0), Vector3(1.5, 1.6, 4.96), mat_jendela, 420.0)
	buat_kotak_landmark(menara, Vector3(0.0, 40.4, 0.0), Vector3(5.8, 1.3, 5.8), mat_hijau, 420.0)
	buat_kotak_landmark(menara, Vector3(0.0, 43.0, 0.0), Vector3(4.0, 4.0, 4.0), mat_jendela, 420.0)
	buat_kotak_landmark(menara, Vector3(0.0, 45.2, 0.0), Vector3(4.7, 0.5, 4.7), mat_emas, 420.0)

	var kubah := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 2.2
	sm.height = 4.0
	sm.radial_segments = 14
	sm.rings = 8
	kubah.mesh = sm
	kubah.material_override = mat_emas
	kubah.position = Vector3(0.0, 47.0, 0.0)
	kubah.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kubah.visibility_range_end = 420.0
	menara.add_child(kubah)
	buat_silinder_landmark(menara, Vector3(0.0, 49.6, 0.0), 0.05, 0.16, 2.0, mat_emas, 8, 420.0)

func buat_halte_tmb(induk: Node3D, nama: String, pos: Vector3, yaw: float, teks_rute: String) -> void:
	var halte := Node3D.new()
	halte.name = nama
	halte.position = pos
	halte.rotation.y = yaw
	induk.add_child(halte)

	var mat_biru := buat_mat_landmark("1a4b8c", 0.38, 0.45)
	var mat_kuning := buat_mat_landmark("f2c230", 0.35, 0.25)
	var mat_kaca := buat_mat_landmark("5d8fb0", 0.15, 0.2, 0.0, 0.45)
	var mat_neon := buat_mat_landmark("42fff0", 0.3, 0.0, 1.5)
	var mat_bangku := buat_mat_landmark("775142", 0.65)

	for sx in [-2.1, 2.1]:
		buat_silinder_landmark(halte, Vector3(sx, 1.35, -0.55), 0.07, 0.07, 2.7, mat_biru, 8, 70.0)
	buat_kotak_landmark(halte, Vector3(0.0, 1.25, -0.62), Vector3(4.1, 2.1, 0.06), mat_kaca, 70.0)
	buat_kotak_landmark(halte, Vector3(0.0, 2.72, 0.05), Vector3(4.8, 0.14, 1.65), mat_biru, 70.0, Vector3(-0.08, 0.0, 0.0))
	buat_kotak_landmark(halte, Vector3(0.0, 2.82, 0.72), Vector3(4.85, 0.18, 0.22), mat_kuning, 70.0)
	buat_kotak_landmark(halte, Vector3(0.0, 2.68, 0.85), Vector3(4.6, 0.05, 0.05), mat_neon, 70.0)
	buat_kotak_landmark(halte, Vector3(0.0, 0.46, -0.25), Vector3(2.8, 0.08, 0.45), mat_bangku, 70.0)
	for bx in [-1.1, 1.1]:
		buat_kotak_landmark(halte, Vector3(bx, 0.23, -0.25), Vector3(0.08, 0.46, 0.36), mat_biru, 70.0)

	var lbl := Label3D.new()
	lbl.font = KIT.FONT_MONO
	lbl.font_size = 96
	lbl.pixel_size = 0.16 / 96.0
	lbl.outline_size = 0
	lbl.text = teks_rute
	lbl.modulate = Color("d8f8ff")
	lbl.double_sided = false
	lbl.position = Vector3(0.0, 2.48, 0.86)
	lbl.visibility_range_end = 70.0
	halte.add_child(lbl)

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
		perbarui_atmosfer(kamera, dt)
	jeda_lampu -= dt
	if jeda_lampu <= 0.0:
		jeda_lampu = 0.16
		isi_pool(lampu_jalan, fokus, false)
		isi_pool(lampu_toko, fokus, true)

# Kabut kedalaman ungu gelap hanya di kota: siluet gedung jauh larut, jalan terasa dalam.
func perbarui_atmosfer(kamera: Camera3D, dt: float) -> void:
	var env := kamera.get_world_3d().environment
	if env == null:
		return
	var p := Vector2(kamera.global_position.x, kamera.global_position.z)
	var jarak_inti := maxf(0.0, maxf(absf(p.x - DETAIL.INTI.get_center().x) - DETAIL.INTI.size.x * 0.5, absf(p.y - DETAIL.INTI.get_center().y) - DETAIL.INTI.size.y * 0.5))
	atmosfer_kota = move_toward(atmosfer_kota, clampf(jarak_inti / 25.0, 0.0, 1.0), dt * 0.5)
	env.fog_density = 0.0135 * atmosfer_kota
	env.ambient_light_energy = lerpf(0.10, 0.075, atmosfer_kota)
	# Haze kota lebih tebal & kehijauan-teal; exposure sedikit naik karena dasar gedung kini kusam.
	env.volumetric_fog_density = lerpf(0.011, 0.019, atmosfer_kota)
	env.volumetric_fog_albedo = Color(0.73725, 0.83137, 1.0).lerp(Color(0.55, 0.86, 0.82), atmosfer_kota)
	env.tonemap_exposure = lerpf(0.98, 1.08, atmosfer_kota)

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
	detail.zona_larangan = zona_larangan_global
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

func kunci_simpul(v: Vector3) -> Vector2i:
	return Vector2i(roundi(v.x * 10.0), roundi(v.z * 10.0))

func hitung_derajat_simpul() -> void:
	derajat_simpul.clear()
	for k in chunks_data:
		for seg in chunks_data[k].get("jalan", []):
			if str(seg.kelas) in ["footway", "steps", "path", "pedestrian", "cycleway"]:
				continue
			for ujung in [seg.a, seg.b]:
				var kunci := kunci_simpul(titik_jalan(ujung))
				derajat_simpul[kunci] = int(derajat_simpul.get(kunci, 0)) + 1

# Zebra cross: di mulut tiap persimpangan (>= 3 ruas bertemu) dan di tengah ruas panjang.
func zebra_cross(marka: SurfaceTool, a: Vector3, b: Vector3, u: Vector3, kanan: Vector3, setengah: float, seg: Dictionary, a0: Vector3, b0: Vector3) -> void:
	if str(seg.kelas) in ["footway", "steps", "path", "pedestrian", "cycleway"] or setengah < 2.4:
		return
	if derajat_simpul.is_empty():
		hitung_derajat_simpul()
	var panjang_seg := a0.distance_to(b0)
	var u0 := a0.direction_to(b0)
	var panjang := a.distance_to(b)
	var awal: Array[float] = []
	if panjang_seg >= 16.0:
		if int(derajat_simpul.get(kunci_simpul(a0), 0)) >= 3:
			awal.append(setengah + 3.0)
		if int(derajat_simpul.get(kunci_simpul(b0), 0)) >= 3:
			awal.append(panjang_seg - setengah - 6.0)
	if panjang_seg >= 70.0 and setengah >= 3.0:
		awal.append(panjang_seg * 0.5 - 1.5)
	for jarak in awal:
		var p0 := a0 + u0 * jarak
		# Hanya bila seluruh zebra berada di dalam potongan ruas yang digambar (di luar zona inti).
		var t0 := (p0 - a).dot(u)
		if t0 < 0.0 or t0 + 3.0 > panjang:
			continue
		var x := -setengah + 0.55
		while x <= setengah - 0.55:
			petak_jalan(marka, p0, p0 + u0 * 3.0, kanan, x - 0.24, x + 0.24, 0.014, WARNA_ZEBRA)
			x += 0.95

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
		zebra_cross(marka, a, b, u, kanan, setengah, seg, a0, b0)
		detail.tepi_jalan(a, b, setengah)
		detail.parkir(a, b, setengah)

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
	var warna_hex := FASAD.warna_gedung(gaya, seed_bangunan)
	var warna_dinding := Color(warna_hex)
	# Variasi warna per gedung (hue, saturasi, nilai) di atas warna gaya.
	var j1 := float(seed_bangunan % 97) / 97.0
	var j2 := float(floori(seed_bangunan / 97.0) % 89) / 89.0
	var j3 := float(floori(seed_bangunan / 8633.0) % 83) / 83.0
	warna_dinding = Color.from_hsv(fposmod(warna_dinding.h + (j1 - 0.5) * 0.05, 1.0),
		clampf(warna_dinding.s * (0.7 + j2 * 0.45), 0.0, 1.0), clampf(warna_dinding.v * (0.85 + j3 * 0.35), 0.0, 1.0))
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
	var semua_muka: Array = []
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
		FASAD.ornamen(detail, f, lebar, tinggi, gaya, warna_hex)
		if lebar >= 1.6:
			# Cornice tebal di atas lantai toko: garis bayangan horizontal yang memecah dinding rata.
			detail.kotak(f, "dinding", Vector3(0, 3.55, 0.14), Vector3(lebar + 0.12, 0.2, 0.32), warna_hex)
		detail.dinding_atas(f, lebar, tinggi, seed_bangunan + i * 7, gaya)
		if lebar >= 1.0:
			detail.kaki_dinding(f, lebar)
		semua_muka.append([f, lebar, seed_bangunan + i * 11])
	for muka in semua_muka:
		if not muka[0].origin.is_equal_approx(fasad.origin):
			detail.sisi_polos(muka[0], muka[1], tinggi, muka[2])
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

	var tinggi_atap := tambah_lantai_mundur(st, poly2, tinggi, seed_bangunan, warna_dinding, warna_atap, detail, warna_hex)
	var idx := Geometry2D.triangulate_polygon(poly2)
	if idx.size() >= 3:
		var titik := (poly2[idx[0]] + poly2[idx[1]] + poly2[idx[2]]) / 3.0
		var jarak_tepi := INF
		for i in poly2.size():
			var dekat := Geometry2D.get_closest_point_to_segment(titik, poly2[i], poly2[(i + 1) % poly2.size()])
			jarak_tepi = minf(jarak_tepi, titik.distance_to(dekat))
		var ukuran := minf(jarak_tepi * 1.25, 5.0)
		if ukuran > 0.55:
			if tinggi_atap > tinggi:
				ukuran *= 0.6  # perabot pindah ke atas lantai mundur yang lebih sempit
			FASAD.atap(detail, titik, tinggi_atap, ukuran, gaya, warna_hex)
			detail.perabot_atap(titik, tinggi_atap, ukuran, seed_bangunan, gaya)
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

# Lantai mundur (setback) di sebagian gedung tinggi: puncak bertingkat, siluet tidak lagi kotak rata.
# Mengembalikan tinggi atap teratas.
func tambah_lantai_mundur(st: SurfaceTool, poly2: PackedVector2Array, tinggi: float, seed: int,
		warna: Color, warna_atap: Color, detail: Node3D, warna_hex: String) -> float:
	if tinggi < 8.5 or seed % 5 > 2:
		return tinggi
	var hasil := Geometry2D.offset_polygon(poly2, -(1.2 + float(seed % 3) * 0.35))
	if hasil.size() != 1:
		return tinggi
	var dalam: PackedVector2Array = hasil[0]
	var idx := Geometry2D.triangulate_polygon(dalam)
	if dalam.size() < 3 or idx.size() < 3 or absf(luas_poligon(dalam)) < 14.0:
		return tinggi
	var h := tinggi + 2.9 + float(floori(seed / 5.0) % 3) * 0.55
	var c := warna.darkened(0.12)
	c.a = warna.a
	var sign_n := 1.0 if luas_poligon(dalam) >= 0.0 else -1.0
	for i in dalam.size():
		var a := dalam[i]
		var b := dalam[(i + 1) % dalam.size()]
		var e := b - a
		if e.length_squared() < 0.01:
			continue
		var n2 := Vector2(e.y, -e.x).normalized() * sign_n
		var n := Vector3(n2.x, 0.0, n2.y)
		tambah_quad(st, Vector3(a.x, tinggi, a.y), Vector3(b.x, tinggi, b.y), Vector3(b.x, h, b.y), Vector3(a.x, h, a.y), n, c)
		if e.length() >= 1.05:
			var tengah := (a + b) * 0.5
			var f := Transform3D(Basis(Vector3.UP, atan2(n.x, n.z)), Vector3(tengah.x, 0, tengah.y))
			detail.kotak(f, "dinding", Vector3(0, h + 0.09, -0.05), Vector3(e.length(), 0.2, 0.15), warna_hex)
	for i in range(0, idx.size(), 3):
		for j in 3:
			var p := dalam[idx[i + j]]
			st.set_normal(Vector3.UP)
			st.set_color(warna_atap)
			st.add_vertex(Vector3(p.x, h, p.y))
	return h

func luas_poligon(poly: PackedVector2Array) -> float:
	var a := 0.0
	for i in poly.size():
		var p0 := poly[i]
		var p1 := poly[(i + 1) % poly.size()]
		a += p0.x * p1.y - p1.x * p0.y
	return a * 0.5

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
