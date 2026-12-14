@tool
extends "res://bentuk.gd"
## Lampu jalan klasik: tiang besi hijau tua beralur, lengan dua lentera bola.
## Sumber cahayanya node "Lampu" di LampuKlasik.tscn (tanpa bayangan, fade jarak).
## Lengan sepanjang x lokal. LOD: ornamen kecil hilang di atas 40 m.

const BESI := "1e332b"
const SHADER_SOROT := preload("res://material/sorot_kabut.gdshader")
static var mat_sorot: ShaderMaterial
static var mesh_sorot: CylinderMesh

func _ready():
	solid(0, 1.8, 0, 0.3, 3.6, 0.3)
	box(0, 0.3, 0, 0.42, 0.6, 0.42, BESI, 0, 0.06)
	tube(Vector3(0, 0.6, 0), Vector3(0, 3.75, 0), 0.06, BESI)
	box(0, 3.78, 0, 1.12, 0.07, 0.07, BESI)
	if mat_sorot == null:
		mat_sorot = ShaderMaterial.new()
		mat_sorot.shader = SHADER_SOROT
		mat_sorot.set_shader_parameter("warna", Color("ffd998"))
		mat_sorot.set_shader_parameter("kuat", 0.085)
		mesh_sorot = CylinderMesh.new()
		mesh_sorot.top_radius = 0.16
		mesh_sorot.bottom_radius = 1.25
		mesh_sorot.height = 3.1
		mesh_sorot.radial_segments = 12
		mesh_sorot.rings = 1
		mesh_sorot.cap_top = false
		mesh_sorot.cap_bottom = false
	for s in [-1, 1]:
		box(s * 0.52, 3.66, 0, 0.26, 0.08, 0.26, BESI)
		pill(s * 0.52, 3.45, 0, 0.13, 0.36, "ffe2a8", 3)
		jauh(box(s * 0.52, 3.24, 0, 0.12, 0.06, 0.12, BESI))
		jauh(tube(Vector3(s * 0.08, 3.3, 0), Vector3(s * 0.45, 3.76, 0), 0.018, BESI))
		var sorot := MeshInstance3D.new()
		sorot.mesh = mesh_sorot
		sorot.material_override = mat_sorot
		sorot.position = Vector3(s * 0.52, 1.88, 0)
		sorot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sorot.layers = 2
		jauh(sorot)
		add_child(sorot)
	jauh(box(0, 0.72, 0, 0.22, 0.12, 0.22, BESI))
	jauh(box(0, 2.6, 0, 0.17, 0.1, 0.17, BESI))
	jauh(pill(0, 3.98, 0, 0.05, 0.36, BESI))
	if not Engine.is_editor_hint():
		var tr := Node.new()
		tr.name = "TiangRusak"
		tr.set_script(preload("res://komponen/destructible/tiang_rusak.gd"))
		tr.set("tinggi_lampu", 3.45)
		add_child(tr)

func jauh(node: GeometryInstance3D) -> GeometryInstance3D:
	node.visibility_range_end = 40.0
	node.visibility_range_end_margin = 2.0
	return node
