@tool
extends Node3D

const INK = "182237"
const STEEL = "435469"
const IVORY = "ffebc5"
const GOLD = "ff9636"
const MINT = "42fff0"
const PINK = "ff365c"

const FONT_DECO := preload("res://assets/fonts/JosefinSans-Bold.ttf")
const FONT_CYBER := preload("res://assets/fonts/ChakraPetch-Bold.ttf")
const FONT_MONO := preload("res://assets/fonts/ShareTechMono-Regular.ttf")
const FONT_POSTER := preload("res://assets/fonts/Oswald-Bold.ttf")
const FONT_HERITAGE := preload("res://assets/fonts/Marcellus-Regular.ttf")
const FONT_PAPAN := preload("res://assets/fonts/BebasNeue-Regular.ttf")
const FONT_NEON := preload("res://assets/fonts/Rajdhani-Bold.ttf")
const TEX_DETAIL_NOR := preload("res://textures/concrete_wall_001_nor_gl.jpg")
const TEX_DETAIL_ROUGH := preload("res://textures/concrete_wall_001_Rough.jpg")

# Dibagi semua Kit dan semua komponen (komponen/*.gd mewarisi skrip ini),
# jadi mesh, material, dan font tidak terduplikasi antar scene.
static var meshes := {}
static var materials := {}
static var font: Font = FONT_CYBER

func group(p: Vector3, yaw := 0.0):
	var g = load("res://bentuk.gd").new()  # bukan get_script(): komponen turunan akan membangun ulang dirinya
	add_child(g)
	g.position = p
	g.rotation.y = yaw
	return g

func paint(hex_color: String, glow := 0.0) -> StandardMaterial3D:
	var key = hex_color + str(glow)
	if not materials.has(key):
		var m = preload("res://material/Neon.tres").duplicate() if glow > 0 else StandardMaterial3D.new()
		m.albedo_color = Color(hex_color)
		if glow == 0:
			m.metallic = 0.14
			m.roughness = 0.76
			m.roughness_texture = TEX_DETAIL_ROUGH
			m.normal_enabled = true
			m.normal_texture = TEX_DETAIL_NOR
			m.normal_scale = 0.28
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3(0.55, 0.55, 0.55)
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if glow > 0:
			m.set_meta("hue",hex_color)
			m.set_meta("energy",glow)
			m.emission_enabled = true
			m.emission = m.albedo_color
			m.emission_energy_multiplier = glow
		materials[key] = m
	return materials[key]

func paint_pbr(hex_color: String, metalik := 0.0, kasar := 0.38) -> StandardMaterial3D:
	var key := "pbr_%s_%.2f_%.2f" % [hex_color, metalik, kasar]
	if not materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(hex_color)
		m.metallic = metalik
		m.roughness = kasar
		materials[key] = m
	return materials[key]

func place(mesh: Mesh, p: Vector3, hue: String, glow := 0.0) -> MeshInstance3D:
	var obj = MeshInstance3D.new()
	obj.mesh = mesh
	obj.material_override = paint(hue, glow)
	add_child(obj)
	obj.position = p
	return obj

# Project six grids onto a smaller box expanded by a sphere.
# Analytic normals agree across the seams and keep the flat areas flat.
func rounded(size: Vector3, radius: float) -> Mesh:
	var h = size * 0.5
	var r = minf(radius, h[h.min_axis_index()] * 0.94)
	var key = Vector4(size.x, size.y, size.z, r)
	if meshes.has(key):
		return meshes[key]
	var inner = h - Vector3.ONE * r
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base = 0
	for a in 3:
		var b = (a + 1) % 3
		var c = (a + 2) % 3
		for side in [-1,1]:
			for i in 6:
				for j in 6:
					var v = Vector3.ZERO
					v[a] = side * h[a]
					v[b] = side * grid(i, h[b], r)
					v[c] = grid(j, h[c], r)
					var core = v.clamp(-inner, inner)
					var n = (v-core).normalized()
					st.set_normal(n)
					st.add_vertex(core+n*r)
			for i in 5:
				for j in 5:
					for offset in [0,1,7,0,7,6]:
						st.add_index(base + i*6 + j + offset)
			base += 36
	meshes[key] = st.commit()
	return meshes[key]

func grid(i: int, h: float, r: float) -> float:
	return [-h,-h+r*0.58,-h+r,h-r,h-r*0.58,h][i]

func box(x,y,z,w,h,d,hue,glow:=0.0,r:=0.04) -> MeshInstance3D:
	return place(rounded(Vector3(w,h,d),r),Vector3(x,y,z),hue,glow)

func solid(x,y,z,w,h,d):
	var body = StaticBody3D.new()
	var collider = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = Vector3(w,h,d)
	collider.shape = shape
	body.add_child(collider)
	add_child(body)
	body.position = Vector3(x,y,z)

func pill(x,y,z,r,h,hue,glow:=0.0) -> MeshInstance3D:
	var key = Vector2(r,h)
	if not meshes.has(key):
		var m = CapsuleMesh.new()
		m.radius = r
		m.height = maxf(2*r,h)
		m.radial_segments = 24
		m.rings = 6
		meshes[key] = m
	return place(meshes[key],Vector3(x,y,z),hue,glow)

func tube(a:Vector3,b:Vector3,r,hue,glow:=0.0):
	var mid = (a+b)*0.5
	var obj = pill(mid.x,mid.y,mid.z,r,a.distance_to(b)+2*r,hue,glow)
	obj.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	return obj

func words(x,y,z,caption,em,hue:=IVORY,gaya_font:Font=null) -> Label3D:
	var l = Label3D.new()
	l.font = gaya_font if gaya_font != null else font
	l.font_size = 96
	l.pixel_size = em/96.0
	l.outline_size = 0
	l.text = caption
	l.set_meta("hue",hue)
	l.modulate = Color(hue)
	l.double_sided = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	add_child(l)
	l.position = Vector3(x,y,z)
	return l

func huruf_timbul(x: float, y: float, z: float, caption: String, em: float, hue := IVORY, gaya_font: Font = null, tebal := 0.035, glow := 0.0, metalik := 0.0, kasar := 0.38) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	if caption.strip_edges().is_empty():
		add_child(obj)
		obj.position = Vector3(x, y, z)
		return obj
	var f: Font = gaya_font if gaya_font != null else font
	var key := ["text", caption, f.resource_path, snappedf(em, 0.005), snappedf(tebal, 0.005)]
	if not meshes.has(key):
		var tm := TextMesh.new()
		tm.text = caption
		tm.font = f
		tm.font_size = 72
		tm.pixel_size = em / 72.0
		tm.depth = tebal
		tm.curve_step = 1.8
		tm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		meshes[key] = tm
	obj.mesh = meshes[key]
	if glow > 0.0:
		obj.material_override = paint(hue, glow)
	else:
		obj.material_override = paint_pbr(hue, metalik, kasar)
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(obj)
	obj.position = Vector3(x, y, z)
	return obj

func shadow(w,d):
	var mesh = PlaneMesh.new()
	mesh.size = Vector2(w,d)
	var mat = ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = "shader_type spatial; render_mode unshaded; void fragment(){ ALBEDO=vec3(0.005,0.002,0.012); ALPHA=0.84*(1.0-smoothstep(0.17,0.5,length(UV-vec2(0.5)))); }"
	var obj = place(mesh,Vector3(0,0.012,0),INK)
	obj.material_override = mat
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
