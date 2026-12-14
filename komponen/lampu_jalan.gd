@tool
extends "res://bentuk.gd"
## Tiang lampu jalan dengan lengan ke z+. Sumber cahayanya node anak "Lampu"
## di LampuJalan.tscn (warna, energi, dan jangkauan diatur di sana).

const SHADER_SOROT := preload("res://material/sorot_kabut.gdshader")
static var mat_sorot_j: ShaderMaterial
static var mesh_sorot_j: CylinderMesh

func _ready():
	solid(0, 2.3, 0, 0.22, 4.6, 0.22)
	box(0, 2.3, 0, 0.10, 4.6, 0.11, "506172")
	box(0, 0.25, 0, 0.22, 0.5, 0.22, STEEL)
	box(0, 4.58, 0.46, 0.09, 0.10, 1.02, STEEL)
	box(0, 4.54, 1.04, 0.58, 0.12, 0.56, INK)
	box(0, 4.47, 1.04, 0.47, 0.035, 0.42, IVORY, 3.1)
	if mat_sorot_j == null:
		mat_sorot_j = ShaderMaterial.new()
		mat_sorot_j.shader = SHADER_SOROT
		mat_sorot_j.set_shader_parameter("warna", Color("ffcf99"))
		mat_sorot_j.set_shader_parameter("kuat", 0.09)
		mesh_sorot_j = CylinderMesh.new()
		mesh_sorot_j.top_radius = 0.24
		mesh_sorot_j.bottom_radius = 1.85
		mesh_sorot_j.height = 4.2
		mesh_sorot_j.radial_segments = 12
		mesh_sorot_j.rings = 1
		mesh_sorot_j.cap_top = false
		mesh_sorot_j.cap_bottom = false
	var sorot := MeshInstance3D.new()
	sorot.mesh = mesh_sorot_j
	sorot.material_override = mat_sorot_j
	sorot.position = Vector3(0, 2.35, 1.04)
	sorot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sorot.layers = 2
	sorot.visibility_range_end = 44.0
	add_child(sorot)
	if not Engine.is_editor_hint():
		var tr := Node.new()
		tr.name = "TiangRusak"
		tr.set_script(preload("res://komponen/destructible/tiang_rusak.gd"))
		tr.set("tinggi_lampu", 4.45)
		add_child(tr)
