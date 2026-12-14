extends Node3D
## Elemen suasana hidup Jalan Braga & Gang:
## - Kafe outdoor (Braga Permai & Sumber Hidangan) + NPC duduk
## - Deretan lukisan trotoar khas Braga (De Zon & Pasar Seni)
## - String lights melintang jalan + lampu proyek berkedip ujung selatan
## - Skyline Bandung 2077 + lampu puncak menara merah + 2 hologram atap + 4 drone jauh
## - Celetukan singkat melayang saat pemain melintas dekat

const DETAIL := preload("res://komponen/DetailGang.tscn")
const MODEL_NPC := preload("res://assets/characters/npc_warga.glb")
const SHADER_FASAD := preload("res://material/fasad_jauh.gdshader")
const FONT_CYBER := preload("res://assets/fonts/ChakraPetch-Bold.ttf")
const FONT_POSTER := preload("res://assets/fonts/Oswald-Bold.ttf")

const CELETUKAN := [
	[Vector3(1.15, 2.05, 8.85), "Batagor panas, Neng!"],
	[Vector3(0.28, 1.98, 8.95), "Sambel kacangnya mantap euy"],
	[Vector3(-1.35, 1.98, 3.35), "Hujan terus ya di Braga..."],
	[Vector3(12.85, 2.05, 5.40), "Kopi tubruk dulu, hangat!"],
	[Vector3(12.85, 2.05, -11.8), "Roti kuno 1929 baru matang"],
	[Vector3(23.15, 2.05, 25.4), "Lukisan Braga asli, lihat dulu"],
	[Vector3(0.80, 2.25, -18.2), "Angkot 03 bentar lagi lewat"],
]

var jam := 0.0
var kurir: CharacterBody3D
var drone_jauh: MultiMesh
var beacon_proyek: Array[MeshInstance3D] = []
var beacon_menara: Array[MeshInstance3D] = []
var label_celetuk: Array[Dictionary] = []

func _ready() -> void:
	kurir = get_node_or_null("../../../Kurir") as CharacterBody3D
	bangun_kafe_dan_lukisan()
	bangun_string_lights_dan_proyek()
	bangun_skyline_dan_langit()
	bangun_celetukan()

func bangun_kafe_dan_lukisan() -> void:
	var d = DETAIL.instantiate()
	add_child(d)
	var f := Transform3D.IDENTITY

	# Kafe outdoor mini menempel rapat ke fasad (z_local 0.50..0.95 -> x 12.48..12.88, bebas koridor tengah trotoar!)
	var titik_kafe := [
		Vector3(12.66, 0.08, 3.15),   # depan Braga Permai / Maison Bogerijen
		Vector3(12.66, 0.08, -12.60), # depan Sumber Hidangan 1929
		Vector3(23.34, 0.08, 2.40),   # depan Gedung Merapi / Roti Sari
	]
	for p: Vector3 in titik_kafe:
		# Meja kafe bulat + kaki besi + lampu meja hangat emissive
		d.piece(f, "tabung", p + Vector3(0, 0.36, 0), Vector3(0.07, 0.72, 0.07), "252a32")
		d.piece(f, "tabung", p + Vector3(0, 0.73, 0), Vector3(0.46, 0.04, 0.46), "7a4e32")
		d.piece(f, "led", p + Vector3(0, 0.84, 0), Vector3(0.09, 0.14, 0.09), "ffd488")
		# Dua kursi kecil di sisi utara & selatan meja
		for sz in [-0.46, 0.46]:
			var kp := p + Vector3(0, 0, sz)
			d.piece(f, "benda", kp + Vector3(0, 0.44, 0), Vector3(0.32, 0.04, 0.32), "5a3b27")
			d.piece(f, "tabung", kp + Vector3(0, 0.22, 0), Vector3(0.05, 0.44, 0.05), "252a32")
			d.piece(f, "benda", kp + Vector3(0, 0.66, sz * 0.32), Vector3(0.32, 0.40, 0.04), "5a3b27")

	# Lukisan trotoar khas Braga bersandar di dinding Galeri De Zon & Pasar Seni (tanpa collision)
	var lukisan_pos := [
		[12.50, 9.6, 1.0, "c98448", "3a5a7a"],
		[12.50, 10.45, 1.0, "a84a64", "e0b878"],
		[12.50, 13.6, 1.0, "4a7a6a", "f0cf88"],
		[23.50, 24.4, -1.0, "b85a4a", "4a6a8a"],
		[23.50, 25.3, -1.0, "5a4a7a", "e8a868"],
		[23.50, 27.6, -1.0, "3a6b5a", "d88858"],
	]
	for item in lukisan_pos:
		var x: float = item[0]
		var z: float = item[1]
		var dir: float = item[2]
		var rot := Vector3(0, 0, -0.14 * dir)
		d.piece(f, "benda", Vector3(x, 0.56, z), Vector3(0.06, 0.88, 0.66), "6b482e", rot)
		d.piece(f, "dinding", Vector3(x + 0.032 * dir, 0.56, z), Vector3(0.015, 0.76, 0.54), item[3], rot)
		d.piece(f, "dinding", Vector3(x + 0.041 * dir, 0.68, z - 0.06), Vector3(0.01, 0.28, 0.24), item[4], rot)

	d.build()
	for m in d.get_children():
		if m is GeometryInstance3D:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.visibility_range_end = 36.0

	# Tambah 3 NPC organik duduk di kafe outdoor (memakai mesh Badan & Kepala npc_warga.glb, 2 draw call!)
	var src := MODEL_NPC.instantiate()
	var m_badan := (src.find_child("Badan", true, false) as MeshInstance3D).mesh
	var m_kepala := (src.find_child("Kepala", true, false) as MeshInstance3D).mesh
	src.free()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.78
	var mm_b := MultiMesh.new()
	mm_b.transform_format = MultiMesh.TRANSFORM_3D
	mm_b.use_colors = true
	mm_b.mesh = m_badan
	mm_b.instance_count = titik_kafe.size()
	var mm_k := MultiMesh.new()
	mm_k.transform_format = MultiMesh.TRANSFORM_3D
	mm_k.use_colors = true
	mm_k.mesh = m_kepala
	mm_k.instance_count = titik_kafe.size()
	var warna_duduk := ["9a4e5c", "3e7084", "b88244"]
	var kulit_duduk := ["d6a98b", "b6866a", "e0b89c"]
	for i in titik_kafe.size():
		var p: Vector3 = titik_kafe[i] + Vector3(0, -0.34, 0.44)
		var tf := Transform3D(Basis(Vector3.UP, PI), p)
		mm_b.set_instance_transform(i, tf)
		mm_k.set_instance_transform(i, tf)
		mm_b.set_instance_color(i, Color(warna_duduk[i]))
		mm_k.set_instance_color(i, Color(kulit_duduk[i]))
	for pair in [["DudukBadan", mm_b], ["DudukKepala", mm_k]]:
		var mi := MultiMeshInstance3D.new()
		mi.name = pair[0]
		mi.multimesh = pair[1]
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 36.0
		add_child(mi)

func bangun_string_lights_dan_proyek() -> void:
	var d = DETAIL.instantiate()
	add_child(d)
	var f := Transform3D.IDENTITY
	# Tiga bentangan kabel + bohlam kuning hangat melintang Jalan Braga
	for lz in [-8.0, 5.5, 19.5]:
		var asal := Vector3(12.2, 5.65, lz)
		for seg in 10:
			var t := (seg + 1) / 10.0
			var x := lerpf(12.2, 23.8, t)
			var y := 5.65 - sin(t * PI) * 0.55
			var tujuan := Vector3(x, y, lz)
			d.link(f, "tabung", asal, tujuan, 0.018, "20222a")
			if seg < 9:
				d.piece(f, "led", tujuan - Vector3(0, 0.08, 0), Vector3(0.09, 0.11, 0.09), "ffcf7a")
			asal = tujuan
	d.build()
	for m in d.get_children():
		if m is GeometryInstance3D:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.visibility_range_end = 42.0

	# Dua lampu proyek kuning berkedip di pagar selatan (z = 29.8)
	var bola := SphereMesh.new()
	bola.radius = 0.13
	bola.height = 0.26
	bola.radial_segments = 10
	bola.rings = 5
	for bx in [14.4, 21.6]:
		var mi := MeshInstance3D.new()
		mi.mesh = bola
		mi.position = Vector3(bx, 2.52, 29.82)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("ffaa22")
		mat.emission_enabled = true
		mat.emission = Color("ffaa22")
		mat.emission_energy_multiplier = 3.2
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		beacon_proyek.append(mi)

func bangun_skyline_dan_langit() -> void:
	# Siluet gedung tinggi Bandung 2077 di selatan pagar (z = 42..72) memakai fasad_jauh.gdshader (1 draw call!)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = BoxMesh.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 207706
	var menara := []
	for baris in 2:
		var z_base := 44.0 + baris * 16.0
		for i in 9:
			var x := -8.0 + i * 7.2 + rng.randf_range(-1.2, 1.2)
			var w := rng.randf_range(4.8, 7.6)
			var h := rng.randf_range(26.0, 52.0) + baris * 10.0
			var d := rng.randf_range(5.0, 8.0)
			menara.append([Vector3(x, h * 0.5, z_base + rng.randf_range(-2.0, 2.0)), Vector3(w, h, d), rng.randf(), float(baris)])
	mm.instance_count = menara.size()
	var bola_merah := SphereMesh.new()
	bola_merah.radius = 0.26
	bola_merah.height = 0.52
	bola_merah.radial_segments = 8
	bola_merah.rings = 4
	for i in menara.size():
		var t: Array = menara[i]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(t[1]), t[0]))
		mm.set_instance_custom_data(i, Color(t[2], t[3] * 0.45, 0.0, 0.0))
		if i % 3 == 0:
			var bm := MeshInstance3D.new()
			bm.mesh = bola_merah
			bm.position = Vector3(t[0].x, t[1].y + 0.35, t[0].z)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color("ff2844")
			mat.emission_enabled = true
			mat.emission = Color("ff2844")
			mat.emission_energy_multiplier = 3.5
			bm.material_override = mat
			bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(bm)
			beacon_menara.append(bm)
	var mat_fasad := ShaderMaterial.new()
	mat_fasad.shader = SHADER_FASAD
	var sky := MultiMeshInstance3D.new()
	sky.name = "SkylineSelatan"
	sky.multimesh = mm
	sky.material_override = mat_fasad
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)

	# Dua hologram besar di atas atap Braga (menghadap ke dalam koridor Jalan Braga)
	for h in [
		[Vector3(18.0, 18.8, 33.0), PI, "BANDUNG 2077\nBRAGA HERITAGE", "42fff0"],
		[Vector3(18.0, 17.6, -24.0), 0.0, "KOTA BANDUNG\nSEKTOR BRAGA", "ff4cc2"],
	]:
		var lbl := Label3D.new()
		lbl.font = FONT_CYBER
		lbl.text = h[2]
		lbl.font_size = 96
		lbl.pixel_size = 0.012
		lbl.modulate = Color(h[3])
		lbl.position = h[0]
		lbl.rotation.y = h[1]
		lbl.double_sided = true
		lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lbl)

	# Empat kendaraan/drone udara jauh melintas di langit malam (1 MultiMesh!)
	drone_jauh = MultiMesh.new()
	drone_jauh.transform_format = MultiMesh.TRANSFORM_3D
	drone_jauh.use_colors = true
	var dm := BoxMesh.new()
	dm.size = Vector3(0.9, 0.24, 1.5)
	drone_jauh.mesh = dm
	drone_jauh.instance_count = 4
	var warna_d := ["42fff0", "ff58b8", "ffbe55", "7aa8ff"]
	for i in 4:
		drone_jauh.set_instance_color(i, Color(warna_d[i]))
	var dmat := StandardMaterial3D.new()
	dmat.vertex_color_use_as_albedo = true
	dmat.emission_enabled = true
	dmat.emission = Color.WHITE
	dmat.emission_energy_multiplier = 2.2
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var dnode := MultiMeshInstance3D.new()
	dnode.name = "LaluLintasLangit"
	dnode.multimesh = drone_jauh
	dnode.material_override = dmat
	dnode.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dnode)

func bangun_celetukan() -> void:
	for item in CELETUKAN:
		var lbl := Label3D.new()
		lbl.font = FONT_POSTER
		lbl.text = item[1]
		lbl.font_size = 44
		lbl.pixel_size = 0.0028
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test = false
		lbl.modulate = Color(1.0, 0.96, 0.85, 0.0)
		lbl.outline_size = 6
		lbl.outline_modulate = Color(0.06, 0.09, 0.16, 0.0)
		lbl.position = item[0]
		lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lbl.visible = false
		add_child(lbl)
		label_celetuk.append({"node": lbl, "pos": item[0], "alpha": 0.0})

func _process(dt: float) -> void:
	jam += dt
	# Kedip lampu proyek kuning bergantian
	for i in beacon_proyek.size():
		var nyala := sin(jam * 4.5 + i * PI) > 0.0
		var mat := beacon_proyek[i].material_override as StandardMaterial3D
		mat.emission_energy_multiplier = 3.6 if nyala else 0.25

	# Kedip lampu merah puncak menara skyline
	for i in beacon_menara.size():
		var nyala := sin(jam * 1.8 + i * 1.3) > 0.2
		var mat := beacon_menara[i].material_override as StandardMaterial3D
		mat.emission_energy_multiplier = 3.8 if nyala else 0.15

	# Gerak 4 drone/taksi udara jauh di langit
	for i in 4:
		var arah := 1.0 if i % 2 == 0 else -1.0
		var z := lerpf(-45.0, 55.0, fposmod(jam * (0.045 + i * 0.012) + i * 0.27, 1.0))
		if arah < 0.0:
			z = 10.0 - z
		var x := -10.0 + i * 14.0 + sin(jam * 0.4 + i) * 2.5
		var y := 16.5 + i * 2.8 + sin(jam * 1.1 + i) * 0.4
		drone_jauh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, 0.0 if arah > 0 else PI), Vector3(x, y, z)))

	# Celetukan melayang saat kamera/pemain mendekat (< 4.6 m)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p_cam := cam.global_position
	for c in label_celetuk:
		var dekat: bool = (c["pos"] as Vector3).distance_squared_to(p_cam) < 21.16
		var target := 1.0 if dekat else 0.0
		c["alpha"] = move_toward(float(c["alpha"]), target, dt * 2.6)
		var a: float = c["alpha"]
		var lbl: Label3D = c["node"]
		lbl.visible = a > 0.02
		if lbl.visible:
			lbl.modulate.a = a
			lbl.outline_modulate.a = a * 0.85
			lbl.position.y = (c["pos"] as Vector3).y + sin(jam * 2.4) * 0.03
