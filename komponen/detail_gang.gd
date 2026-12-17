@tool
extends Node3D
# Props gang (tahap 2): meteran, AC, poster, stiker, tempat sampah, peti, pot, motor,
# dan kabel menjuntai. Benda berulang dari semua toko dikumpulkan per jenis lalu
# digambar sebagai satu MultiMesh per jenis lewat build(); motor adalah scene Motor.
# Seed tetap menjaga editor dan game identik. Bingkai toko: x lokal sepanjang
# tembok, z lokal keluar dari tembok.

const Kit = preload("res://bentuk.gd")
const BENDA = preload("res://material/benda.gdshader")
const NOISE_DETAIL = preload("res://material/GenanganNoise.tres")
const INTERIOR = preload("res://material/interior.gdshader")
const POSTER = preload("res://material/poster.gdshader")
const IKLAN = preload("res://material/iklan.gdshader")
const MOTOR = preload("res://komponen/Motor.tscn")
const TINTA = "1b1d26"
const JUDUL = ["LES\nROBOTIK", "SEDOT KABEL\n24 JAM", "KOS PUTRI\n• 6G •", "SERVIS\nMATA BIONIK",
	"JUAL CHIP\nBEKAS", "PIJAT\nSARAF", "SEWA\nEXO-RANGKA", "BIMBEL\nNEURAL"]
const AKSEN = ["ff5a36", "2fd6c4", "f2c230", "b45cff", "ff3d8b", "5ab0ff"]
# Mesh, material key, casts shadow.
const JENIS = {
	"benda": ["kotak", "kusam", true], "pot": ["pot", "kusam", true], "bola": ["bola", "kusam", true],
	"dinding": ["kotak", "kusam", false], "tabung": ["tabung", "kusam", false],
	"led": ["kotak", "nyala", false], "poster": ["kertas", "poster", false],
	"interior": ["kotak", "interior", false], "daun": ["bola_kasar", "kusam", false], "genteng": ["prisma", "kusam", false], "bohlam": ["bola", "nyala", false],
	"jendela": ["kotak", "redup", false],  # jendela menyala gedung Jalan Braga
	"seng": ["kotak", "seng", false], "jeruji": ["kotak", "jeruji", false],  # PBR Poly Haven CC0, triplanar
	"iklan": ["kertas", "iklan", false],  # papan iklan raksasa bercahaya
	"batang": ["batang", "kusam", false],  # tabung tipis (r <= 5 cm) dari link(): 6 sisi tanpa tutup
}
var parts := {}
var rng := RandomNumberGenerator.new()

func put(kind: String, at: Transform3D, hue, info := Color()):
	if not parts.has(kind):
		parts[kind] = []
	parts[kind].append([at, Color(hue), info])

func piece(f: Transform3D, kind: String, p: Vector3, size: Vector3, hue, turn := Vector3.ZERO, info := Color()):
	put(kind, f * Transform3D(Basis.from_euler(turn) * Basis.from_scale(size), p), hue, info)

# Unit box or cylinder stretched from a to b.
func link(f: Transform3D, kind: String, a: Vector3, b: Vector3, width: float, hue):
	if b.y < a.y:  # the arc rotation is undefined for a straight-down direction
		var top := a
		a = b
		b = top
	if kind == "tabung" and width <= 0.05:
		kind = "batang"  # rel/pipa tipis: 12 segitiga, bukan 40 (tutup & 10 sisi tak terlihat di ketebalan ini)
	var turn := Basis(Quaternion(Vector3.UP, (b - a).normalized()))
	put(kind, f * Transform3D(turn * Basis.from_scale(Vector3(width, a.distance_to(b), width)), (a + b) * 0.5), hue)

func shop(g, j: int):
	rng.seed = 2077 + j * 131
	var f: Transform3D = global_transform.affine_inverse() * g.global_transform
	meter(f)
	for y in ([6.0, 9.0] if j % 3 > 0 else [6.0]):
		air_con(f, rng.randf_range(-1.3, 1.1), y)
	posters(g, f, j)
	if j == 3:
		motor(g)
	elif j != 7:  # shop 7 faces the batagor cart
		for n in 2:
			var x: float = [0.05, 1.3][n]
			[bin, crates, pots][(j + n + rng.randi_range(0, 1)) % 3].call(f, x)
			g.solid(x, 0.45, 0.3, 1.04, 0.9, 0.6)

func meter(f: Transform3D):
	piece(f, "dinding", Vector3(-2.2, 1.45, 0.07), Vector3(0.24, 0.34, 0.12), "8d9189")
	piece(f, "dinding", Vector3(-2.2, 1.52, 0.132), Vector3(0.16, 0.1, 0.004), "1d2a2e")
	piece(f, "led", Vector3(-2.17, 1.52, 0.135), Vector3(0.08, 0.026, 0.004), "7dffb0")
	piece(f, "led", Vector3(-2.29, 1.34, 0.132), Vector3(0.014, 0.014, 0.004), "ff4a3a")
	piece(f, "dinding", Vector3(-2.2, 1.13, 0.05), Vector3(0.18, 0.14, 0.08), "3d4248")
	link(f, "tabung", Vector3(-2.3, 1.6, 0.05), Vector3(-2.3, 3.4, 0.05), 0.036, "6c7176")
	link(f, "tabung", Vector3(-2.12, 1.06, 0.05), Vector3(-2.12, 0.8, 0.05), 0.03, "6c7176")

func air_con(f: Transform3D, x: float, y: float):
	var body: String = ["9a9ca6", "b3ad98", "7f8c8f", "a7a9b0"][rng.randi() % 4]
	piece(f, "dinding", Vector3(x, y, 0.2), Vector3(0.8, 0.52, 0.3), body)
	link(f, "tabung", Vector3(x + 0.14, y, 0.34), Vector3(x + 0.14, y, 0.365), 0.4, "1a2230")
	piece(f, "dinding", Vector3(x + 0.14, y, 0.368), Vector3(0.07, 0.07, 0.01), "5b5f66")
	piece(f, "dinding", Vector3(x - 0.26, y, 0.354), Vector3(0.19, 0.42, 0.012), Color(body).darkened(0.25))
	for s in [-1, 1]:
		piece(f, "dinding", Vector3(x + s * 0.3, y - 0.28, 0.2), Vector3(0.04, 0.04, 0.4), "2a2f36")
		link(f, "dinding", Vector3(x + s * 0.3, y - 0.62, 0.01), Vector3(x + s * 0.3, y - 0.3, 0.37), 0.03, "2a2f36")
	var drip := Vector3(x - 0.3 + rng.randf_range(-0.08, 0.08), y - 0.95, 0.3)
	link(f, "tabung", Vector3(x - 0.3, y - 0.27, 0.26), drip, 0.022, "d6d2c4")
	link(f, "tabung", Vector3(x - 0.42, y - 0.12, 0.14), Vector3(x - 0.62, y - 0.12, 0.03), 0.04, "8a5a3c")
	piece(f, "led", Vector3(x + 0.34, y + 0.2, 0.352), Vector3(0.022, 0.022, 0.006), "39ff8a" if rng.randf() < 0.7 else "ff5533")

func posters(g, f: Transform3D, j: int):
	# Wall poster above the meter, one or two on the shop front, then stickers.
	var spots := [[Vector3(-2.1, 2.2, 0.006), Vector2(0.24, 0.34)]]
	var fronts := [-0.2, 1.62]
	if rng.randf() < 0.5:
		fronts.reverse()
	for n in (2 if rng.randf() < 0.4 else 1):
		spots.append([Vector3(fronts[n], rng.randf_range(1.02, 1.12), 0.205), Vector2(0.34, 0.48)])
	for n in spots.size():
		var size: Vector2 = spots[n][1]
		var pg = g.group(spots[n][0])
		pg.rotation.z = rng.randf_range(-0.07, 0.07)
		var layout := rng.randi_range(0, 2)
		var at: Transform3D = f * pg.transform * Transform3D(Basis.from_scale(Vector3(size.x, size.y, 1)), Vector3.ZERO)
		put("poster", at, AKSEN[rng.randi() % AKSEN.size()], Color(layout, rng.randf(), rng.randf() * 0.6, 0))
		if layout == 2:
			pg.words(0, size.y * 0.415, 0.003, "DICARI", size.y * 0.06, "efe2c4", pg.FONT_POSTER).shaded = true
			pg.words(0, -size.y * 0.04, 0.003, "DRONE ABU", size.y * 0.055, "efe2c4", pg.FONT_POSTER).shaded = true
		else:
			var title: String = JUDUL[(j * 3 + n) % JUDUL.size()]
			var longest := 0
			for line in title.split("\n"):
				longest = maxi(longest, line.length())
			# Layout 0: ink on the accent band at the top. Layout 1: light text in the dark bar.
			var room := size.y * (0.22 if layout == 0 else 0.13)
			var em := minf(size.x * 0.84 / (longest * 0.62), room / (title.count("\n") + 1) / 1.15)
			var y := size.y * (0.38 if layout == 0 else -0.01)
			pg.words(0, y, 0.003, title, em, TINTA if layout == 0 else "efe2c4", pg.FONT_POSTER).shaded = true
	var front_z := 0.173 if j % 3 == 0 else 0.158
	for n in 3:
		var d := rng.randf_range(0.07, 0.12)
		var p: Vector3 = [
			Vector3(rng.randf_range(-2.4, -2.0), rng.randf_range(0.9, 1.22), 0.004),
			Vector3(-1.87, rng.randf_range(0.9, 2.1), 0.127),
			Vector3(rng.randf_range(-0.3, 1.75), rng.randf_range(0.74, 0.92), front_z)][n]
		piece(f, "poster", p, Vector3(d, d, 1), AKSEN[rng.randi() % AKSEN.size()], Vector3.ZERO, Color(3, rng.randf(), rng.randf(), 0))

func bin(f: Transform3D, x: float):
	var hue: String = ["2e5d3a", "254a7a", "a8501f", "55606b"][rng.randi() % 4]
	var yaw := rng.randf_range(-0.15, 0.15)
	piece(f, "benda", Vector3(x, 0.38, 0.27), Vector3(0.46, 0.74, 0.44), hue, Vector3(0, yaw, 0))
	piece(f, "benda", Vector3(x, 0.78, 0.27), Vector3(0.5, 0.05, 0.48), Color(hue).darkened(0.35), Vector3(rng.randf_range(-0.12, 0), yaw, 0))
	for b in rng.randi_range(1, 3):
		var side := 1 if b % 2 else -1
		var s := rng.randf_range(0.8, 1.15)
		var p := Vector3(x + side * rng.randf_range(0.34, 0.42), 0.13 * s, rng.randf_range(0.28, 0.4))
		piece(f, "bola", p, Vector3(0.34, 0.28, 0.3) * s, ["141a22", "1d2433", "2a2a2a"][b % 3], Vector3(0, rng.randf() * PI, 0))

func crates(f: Transform3D, x: float):
	var stacks := rng.randi_range(1, 2)
	for s in stacks:
		var cx := x + (s - (stacks - 1) * 0.5) * 0.5
		for level in rng.randi_range(1, 3):
			var c := f * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.15, 0.15)), Vector3(cx, 0.15 + level * 0.3, 0.28))
			piece(c, "benda", Vector3.ZERO, Vector3(0.46, 0.28, 0.36), ["a8322b", "2b5fa8", "c49a22", "2f7a4a"][rng.randi() % 4])
			piece(c, "dinding", Vector3(0, 0.07, 0.182), Vector3(0.14, 0.05, 0.006), "10141a")

func pots(f: Transform3D, x: float):
	for n in rng.randi_range(2, 3):
		var s := rng.randf_range(0.24, 0.34)
		var p := Vector3(x + (n - 1) * 0.32, 0, rng.randf_range(0.26, 0.34))
		piece(f, "pot", p + Vector3(0, s * 0.5, 0), Vector3(s, s, s), ["8a4a2c", "6b6f73", "3c5a7a"][rng.randi() % 3])
		var green: String = ["2f6b3a", "3d7d2f", "2a5a44"][rng.randi() % 3]
		if rng.randf() < 0.5:
			piece(f, "bola", p + Vector3(0, s + 0.12, 0), Vector3(0.44, 0.38, 0.42) * s / 0.3, green)
		else:
			for leaf in 3:
				piece(f, "bola", p + Vector3(0, s + 0.25, 0), Vector3(0.06, 0.62, 0.13), green, Vector3(rng.randf_range(-0.3, 0.3), leaf * 1.1, rng.randf_range(-0.3, 0.3)))

# Satu-satunya motor, di depan toko 3, bersandar pada standar samping.
func motor(g):
	var m = MOTOR.instantiate()
	m.name = "Motor"
	m.position = Vector3(0.72, 0, 0.56)
	m.rotation.x = -0.07
	g.add_child(m)
	g.solid(0.72, 0.6, 0.5, 1.75, 1.2, 0.6)

# Sagging cable bundles across the gang plus one loose end per bundle.
# Loose tips stay inside |x| 1.38 so they clear the old AC units (|x| >= 1.45).
# Dipanggil terpisah dari build(): kabel milik gang, bukan milik toko.
func cables():
	rng.seed = 77
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hues := [Color("11151d"), Color("3a1612"), Color("142238"), Color("2a2d33")]
	for z in [11.0, 3.0, -2.7, -7.6, -13.0]:
		for n in rng.randi_range(3, 4):
			var a := Vector3(-2, rng.randf_range(4.4, 5.9), z + rng.randf_range(-0.35, 0.35))
			var b := Vector3(2, rng.randf_range(4.4, 5.9), z + rng.randf_range(-0.35, 0.35))
			var sag := minf(rng.randf_range(0.5, 1.3), minf(a.y, b.y) - 3.7)
			var path := []
			for i in 25:
				var t := i / 24.0
				path.append(a.lerp(b, t) + Vector3.DOWN * sag * 4 * t * (1 - t))
			strand(st, path, rng.randf_range(0.009, 0.016), hues[rng.randi() % hues.size()])
		var s := -1.0 if rng.randf() < 0.5 else 1.0
		var top := Vector3(s * 2, rng.randf_range(4.3, 5.0), z + rng.randf_range(-0.4, 0.4))
		var bend := Vector3(s * 1.35, top.y + 0.1, top.z + 0.1)
		var tip := Vector3(s * 1.32, 3.25, top.z + 0.25)
		var loose := []
		for i in 21:
			var t := i / 20.0
			loose.append(top.lerp(bend, t).lerp(bend.lerp(tip, t), t))
		loose.append(tip + Vector3(s * 0.06, -0.05, 0.03))
		strand(st, loose, 0.012, hues[0])
	var line := MeshInstance3D.new()
	line.name = "Kabel"
	line.mesh = st.commit()
	line.material_override = material(0.0)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)

# Five-sided tube along a path; normals are carried along the path so it never twists.
func strand(st: SurfaceTool, path: Array, r: float, hue: Color):
	var rings := []
	var normal := Vector3.ZERO
	for i in path.size():
		var t: Vector3 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		if i == 0:
			normal = t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT)
		normal = (normal - t * normal.dot(t)).normalized()
		var ring := []
		for k in 5:
			var a := k * TAU / 5
			ring.append(normal * cos(a) + t.cross(normal) * sin(a))
		rings.append(ring)
	for i in path.size() - 1:
		for k in 5:
			var k1 := (k + 1) % 5
			for v in [[i, k], [i + 1, k], [i, k1], [i, k1], [i + 1, k], [i + 1, k1]]:
				var n: Vector3 = rings[v[0]][v[1]]
				st.set_color(hue)
				st.set_normal(n)
				st.add_vertex(path[v[0]] + n * r)

func material(glow: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = BENDA
	m.set_shader_parameter("nyala", glow)
	m.set_shader_parameter("peta_detail", NOISE_DETAIL)
	return m

# Material PBR triplanar dunia dari set tekstur textures/<nama>_{Diffuse,Rough,nor_gl}.jpg; warna instance mewarnai.
static var cache_pbr := {}
func pbr(nama: String, skala: float) -> StandardMaterial3D:
	if cache_pbr.has(nama):
		return cache_pbr[nama]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://textures/%s_Diffuse.jpg" % nama)
	m.roughness_texture = load("res://textures/%s_Rough.jpg" % nama)
	m.normal_enabled = true
	m.normal_texture = load("res://textures/%s_nor_gl.jpg" % nama)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * skala
	m.metallic = 0.35
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	cache_pbr[nama] = m
	return m

func build():
	var can := CylinderMesh.new()
	can.top_radius = 0.5
	can.bottom_radius = 0.5
	can.height = 1
	can.radial_segments = 10
	can.rings = 0
	var pot: CylinderMesh = can.duplicate()
	pot.bottom_radius = 0.38
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1
	ball.radial_segments = 8
	ball.rings = 4
	var batang: CylinderMesh = can.duplicate()
	batang.radial_segments = 6
	batang.cap_top = false
	batang.cap_bottom = false
	var bola_kasar: SphereMesh = ball.duplicate()  # gumpalan daun: bentuknya sudah tak beraturan, poligon rendah tak terlihat
	bola_kasar.radial_segments = 6
	bola_kasar.rings = 3
	var paper := ShaderMaterial.new()
	paper.shader = POSTER
	var meshes := {"kotak": BoxMesh.new(), "tabung": can, "pot": pot, "bola": ball, "kertas": QuadMesh.new(), "prisma": PrismMesh.new(),
		"batang": batang, "bola_kasar": bola_kasar}
	var mats := {"kusam": material(0.0), "nyala": material(4.0), "redup": material(0.9), "poster": paper}
	if parts.has("seng"):
		mats["seng"] = pbr("rusty_corrugated_iron", 0.55)
	if parts.has("jeruji"):
		mats["jeruji"] = pbr("metal_grate_rusty", 0.9)
	if parts.has("iklan"):
		var iklan := ShaderMaterial.new()
		iklan.shader = IKLAN
		mats["iklan"] = iklan
	if parts.has("interior"):
		var ruang := ShaderMaterial.new()
		ruang.shader = INTERIOR
		ruang.set_shader_parameter("tinggi_ambang", 0.65)
		mats["interior"] = ruang
	for kind in parts:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.use_custom_data = kind in ["poster", "interior", "iklan"]
		batch.mesh = meshes[JENIS[kind][0]]
		batch.instance_count = parts[kind].size()
		for i in batch.instance_count:
			var item: Array = parts[kind][i]
			batch.set_instance_transform(i, item[0])
			batch.set_instance_color(i, item[1])
			if batch.use_custom_data:
				batch.set_instance_custom_data(i, item[2])
		var body := MultiMeshInstance3D.new()
		body.name = kind.capitalize()
		body.multimesh = batch
		body.material_override = mats[JENIS[kind][1]]
		if not JENIS[kind][2]:
			body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(body)
