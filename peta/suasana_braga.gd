extends Node3D
## Suasana lokal Jalan Braga. Ketiga objek dekoratif bebas collision.

const KUCING_X := 13.66
const KUCING_Z_AWAL := 20.2
const KUCING_Z_AKHIR := 22.2
const LETAK_ROTOR := [Vector3(-0.39, 0.09, -0.35), Vector3(0.39, 0.09, -0.35),
	Vector3(-0.39, 0.09, 0.35), Vector3(0.39, 0.09, 0.35)]
const HOLOGRAF := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;

void fragment() {
	vec2 tepi = min(UV, 1.0 - UV);
	float garis = 1.0 - smoothstep(0.009, 0.018, min(tepi.x, tepi.y));
	float petak = step(0.94, fract(UV.x * 18.0)) * step(0.46, min(tepi.y * 2.4, 1.0));
	float piksel = step(0.64, fract(UV.y * 45.0));
	float sapuan = 1.0 - smoothstep(0.0, 0.10, abs(UV.y - fract(TIME * 0.34)));
	ALBEDO = vec3(0.09, 0.72, 0.93);
	ALPHA = (0.075 + 0.52 * garis + 0.13 * petak + 0.14 * sapuan) * (0.72 + 0.28 * piksel);
}
"""

@export var lokasi_hologram := Vector3(13.1, 4.2, 4.9)
@export_multiline var teks_hologram := "ANGKOT BRAGA\nHALTE  →"
@export var orbit_drone := Vector3(18.0, 6.1, 6.0)
@export var radius_drone := Vector2(1.67, 13.2)

var drone := Node3D.new()
var kucing := Node3D.new()
var hologram := Node3D.new()
var rotor: MultiMesh
var kaki: MultiMesh
var badan_kucing: MeshInstance3D
var ekor: MeshInstance3D
var jam := 0.0
var cat := StandardMaterial3D.new()
var logam := StandardMaterial3D.new()
var bola := SphereMesh.new()
var tabung := CylinderMesh.new()
var kubus := BoxMesh.new()

func _ready() -> void:
	cat.vertex_color_use_as_albedo = true
	cat.vertex_color_is_srgb = true
	cat.roughness = 0.82
	logam.vertex_color_use_as_albedo = true
	logam.vertex_color_is_srgb = true
	logam.roughness = 0.52
	logam.metallic = 0.4
	bola.radius = 0.5
	bola.height = 1.0
	bola.radial_segments = 8
	bola.rings = 4
	tabung.top_radius = 0.46
	tabung.bottom_radius = 0.5
	tabung.height = 1.0
	tabung.radial_segments = 8
	tabung.rings = 0
	drone.name = "Drone"
	kucing.name = "Kucing"
	hologram.name = "Hologram"
	add_child(drone)
	add_child(kucing)
	add_child(hologram)
	bangun_drone()
	bangun_kucing()
	bangun_hologram()
	_process(0.0)

func bangun_drone() -> void:
	var badan := [
		[bola, Vector3(0, 0, 0), Vector3(0.48, 0.22, 0.69), Color("8495a7")],
		[kubus, Vector3(0, -0.05, 0.23), Vector3(0.28, 0.14, 0.29), Color("313e51")],
		[kubus, Vector3(0, 0.01, -0.015), Vector3(0.86, 0.069, 0.14), Color("59667a")],
		[kubus, Vector3(0, -0.135, 0.28), Vector3(0.13, 0.105, 0.14), Color("29303a")],
		[kubus, Vector3(-0.39, 0.015, 0), Vector3(0.081, 0.062, 0.72), Color("536276")],
		[kubus, Vector3(0.39, 0.015, 0), Vector3(0.081, 0.062, 0.72), Color("536276")],
	]
	for p: Vector3 in LETAK_ROTOR:
		badan.append([tabung, p - Vector3.UP * 0.052, Vector3(0.13, 0.09, 0.13), Color("323f4c")])
	visual(drone, rangkai(badan), logam, "Rangka")
	rotor = batch(drone, rangkai([
		[kubus, Vector3.ZERO, Vector3(0.41, 0.023, 0.061), Color("9daebc")],
		[kubus, Vector3.ZERO, Vector3(0.06, 0.025, 0.39), Color("667686")],
		[tabung, Vector3.ZERO, Vector3(0.09, 0.049, 0.09), Color("ccd2d6")],
	]), logam, LETAK_ROTOR.size(), "Rotor")
	var lampu := StandardMaterial3D.new()
	lampu.albedo_color = Color("4be4ee")
	lampu.emission_enabled = true
	lampu.emission = lampu.albedo_color
	lampu.emission_energy_multiplier = 1.8
	visual(drone, rangkai([
		[bola, Vector3(0, -0.138, 0.355), Vector3(0.075, 0.071, 0.04), Color.WHITE],
		[kubus, Vector3(-0.39, -0.015, 0.27), Vector3(0.064, 0.028, 0.08), Color.WHITE],
		[kubus, Vector3(0.39, -0.015, 0.27), Vector3(0.064, 0.028, 0.08), Color.WHITE],
	]), lampu, "Indikator")

func bangun_kucing() -> void:
	var telinga := CylinderMesh.new()
	telinga.top_radius = 0.0
	telinga.bottom_radius = 0.5
	telinga.height = 1.0
	telinga.radial_segments = 4
	telinga.rings = 0
	var bulu := Color("9d694b")
	var putih := Color("cfa780")
	badan_kucing = visual(kucing, rangkai([
		[bola, Vector3(0, 0.245, 0), Vector3(0.23, 0.214, 0.48), bulu],
		[bola, Vector3(0, 0.299, 0.21), Vector3(0.201, 0.179, 0.199), bulu],
		[bola, Vector3(0, 0.261, 0.286), Vector3(0.141, 0.084, 0.092), putih],
		[telinga, Vector3(-0.07, 0.409, 0.206), Vector3(0.09, 0.108, 0.079), bulu],
		[telinga, Vector3(0.07, 0.409, 0.206), Vector3(0.09, 0.108, 0.079), bulu],
		[bola, Vector3(-0.043, 0.315, 0.296), Vector3(0.027, 0.021, 0.01), Color("9aa95e")],
		[bola, Vector3(0.043, 0.315, 0.296), Vector3(0.027, 0.021, 0.01), Color("9aa95e")],
	]), cat, "Badan")
	kaki = batch(kucing, rangkai([
		[tabung, Vector3(0, -0.065, 0), Vector3(0.057, 0.159, 0.06), bulu],
		[bola, Vector3(0, -0.155, 0.016), Vector3(0.071, 0.05, 0.085), putih],
	]), cat, 4, "Kaki")
	ekor = visual(kucing, rangkai([
		[bola, Vector3(0, 0.03, -0.082), Vector3(0.052, 0.055, 0.19), bulu],
		[bola, Vector3(0, 0.061, -0.169), Vector3(0.049, 0.075, 0.175), Color("67472f")],
	]), cat, "Ekor")

func bangun_hologram() -> void:
	hologram.position = lokasi_hologram
	hologram.rotation.y = PI * 0.5
	var layar := QuadMesh.new()
	layar.size = Vector2(1.55, 0.66)
	var shader := Shader.new()
	shader.code = HOLOGRAF
	var proyeksi := ShaderMaterial.new()
	proyeksi.shader = shader
	visual(hologram, layar, proyeksi, "Proyeksi")
	var tulisan := Label3D.new()
	tulisan.name = "Tulisan"
	tulisan.font = preload("res://assets/fonts/ChakraPetch-Bold.ttf")
	tulisan.text = teks_hologram
	tulisan.modulate = Color("a6f7ff")
	tulisan.font_size = 64
	tulisan.pixel_size = 0.0026
	tulisan.line_spacing = 2.0
	tulisan.outline_size = 0
	tulisan.double_sided = false
	tulisan.layers = 2
	tulisan.position.z = 0.015
	tulisan.visibility_range_end = 32.0
	hologram.add_child(tulisan)
	visual(hologram, rangkai([
		[kubus, Vector3(0, -0.435, -0.083), Vector3(0.64, 0.064, 0.23), Color("3b4c5a")],
	]), logam, "Proyektor")

func _process(dt: float) -> void:
	jam += dt
	var kamera := get_viewport().get_camera_3d()
	if kamera != null:
		var p := kamera.global_position
		visible = p.x >= 8.5 or p.z <= -13.0 or p.z >= 14.0

	var fase := jam * 0.27
	drone.position = orbit_drone + Vector3(radius_drone.x * cos(fase), 0.25 * sin(fase * 2.0), radius_drone.y * sin(fase))
	drone.rotation.y = atan2(-radius_drone.x * sin(fase), radius_drone.y * cos(fase))
	drone.rotation.z = 0.15 * cos(fase)
	for i in LETAK_ROTOR.size():
		var putar := jam * (43.0 if i % 2 == 0 else -43.0)
		rotor.set_instance_transform(i, Transform3D(Basis(Vector3.UP, putar), LETAK_ROTOR[i]))

	var waktu := fposmod(jam + 0.8, 12.8)
	var maju := waktu < 5.8
	var berjalan := waktu < 3.05 or (waktu >= 5.8 and waktu < 8.85)
	var langkah := waktu if maju else waktu - 5.8
	var z := clampf(langkah / 3.05, 0.0, 1.0)
	kucing.position = Vector3(KUCING_X, 0.08, lerpf(KUCING_Z_AWAL, KUCING_Z_AKHIR, z if maju else 1.0 - z))
	kucing.rotation.y = lerp_angle(kucing.rotation.y, 0.0 if maju else PI, minf(dt * 10.0, 1.0))
	var ayun := sin(jam * 18.0) if berjalan else 0.0
	badan_kucing.position.y = absf(ayun) * 0.016 if berjalan else -0.021
	ekor.position = Vector3(0, 0.235, -0.179)
	ekor.rotation.y = 0.36 * sin(jam * (4.2 if berjalan else 2.0))
	ekor.rotation.x = -0.52 if berjalan else 0.18
	for i in 4:
		var x := 0.073 if i % 2 == 0 else -0.073
		var z_kaki := 0.155 if i < 2 else -0.155
		var gaya := ayun * (-1.0 if i == 0 or i == 3 else 1.0)
		kaki.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, gaya * 0.46), Vector3(x, 0.181, z_kaki)))

func visual(induk: Node3D, mesh: Mesh, bahan: Material, label: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = bahan
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers = 2
	node.visibility_range_end = 38.0
	induk.add_child(node)
	return node

func batch(induk: Node3D, mesh: Mesh, bahan: Material, jumlah: int, label: String) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = mesh
	m.instance_count = jumlah
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = m
	node.material_override = bahan
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers = 2
	node.visibility_range_end = 34.0
	induk.add_child(node)
	return m

func rangkai(bagian: Array) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for potong in bagian:
		var mesh: Mesh = potong[0]
		var a := mesh.surface_get_arrays(0)
		var warna := PackedColorArray()
		warna.resize(a[Mesh.ARRAY_VERTEX].size())
		warna.fill(potong[3])
		a[Mesh.ARRAY_COLOR] = warna
		var berwarna := ArrayMesh.new()
		berwarna.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		s.append_from(berwarna, 0, Transform3D(Basis.from_scale(potong[2]), potong[1]))
	return s.commit()
