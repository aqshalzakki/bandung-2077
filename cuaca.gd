extends Node3D

const ASPAL := preload("res://material/Aspal.tres")
const BETON := preload("res://material/Beton.tres")
const TROTOAR := preload("res://material/TrotoarBraga.tres")
const FONT_CYBER := preload("res://assets/fonts/ChakraPetch-Bold.ttf")
@onready var hujan: GPUParticles3D = $Hujan
@onready var tombol: Button = $HUD/TombolHujan
var hujan_luar: GPUParticles3D
var aktif_hujan := true
var pos_cam_lalu := Vector3.INF

func _ready() -> void:
	tombol.add_theme_font_override("font", FONT_CYBER)
	tombol.pressed.connect(ganti_hujan)
	tombol.visible = false
	buat_hujan_luar()
	atur_hujan(true)

func buat_hujan_luar() -> void:
	hujan_luar = hujan.duplicate() as GPUParticles3D
	hujan_luar.name = "HujanLuar"
	hujan_luar.amount = 640
	var pm := hujan.process_material.duplicate() as ParticleProcessMaterial
	pm.emission_box_extents = Vector3(11.0, 0.02, 13.0)
	hujan_luar.process_material = pm
	hujan_luar.visibility_aabb = AABB(Vector3(-12.5, -6.8, -14.5), Vector3(25.0, 7.5, 29.0))
	hujan_luar.visible = false
	hujan_luar.emitting = false
	add_child(hujan_luar)

func _process(dt: float) -> void:
	if hujan_luar == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := cam.global_position
	var vel_xz := Vector3.ZERO
	if pos_cam_lalu.is_finite() and dt > 0.0:
		var delta := p - pos_cam_lalu
		delta.y = 0.0
		if delta.length_squared() < 400.0:
			vel_xz = delta / dt
	pos_cam_lalu = p
	var di_luar := absf(p.x) > 3.2 or p.z < -15.2 or p.z > 15.2
	var tampil := aktif_hujan and di_luar
	hujan_luar.visible = tampil
	hujan_luar.emitting = tampil
	if tampil:
		var hadap := -cam.global_basis.z * Vector3(1.0, 0.0, 1.0)
		var lead := (hadap.normalized() * 3.5 if hadap.length_squared() > 0.0001 else Vector3.ZERO) + vel_xz * 0.35
		if lead.length() > 6.5:
			lead = lead.normalized() * 6.5
		hujan_luar.global_position = Vector3(p.x + lead.x, 5.4, p.z + lead.z)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_H and event.pressed and not event.echo:
		ganti_hujan()
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.button_index == JOY_BUTTON_DPAD_UP and event.pressed:
		ganti_hujan()
		get_viewport().set_input_as_handled()

func ganti_hujan() -> void:
	atur_hujan(not aktif_hujan)

func gaya_tombol_hujan(aktif: bool) -> void:
	var batas := Color("42fff070") if aktif else Color("7a8ba055")
	for st in [["normal", Color("0a101dcc")], ["hover", Color("121e33dc")], ["pressed", Color("162640e8")], ["focus", Color("0a101dcc")]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = st[1]
		sb.set_corner_radius_all(5)
		sb.border_width_left = 2
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.border_color = batas
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		tombol.add_theme_stylebox_override(st[0], sb)
	tombol.add_theme_font_size_override("font_size", 11)
	var warna_teks := Color("d8f4ff") if aktif else Color("8d9db0")
	tombol.add_theme_color_override("font_color", warna_teks)
	tombol.add_theme_color_override("font_hover_color", Color("ffffff"))
	tombol.add_theme_color_override("font_pressed_color", Color("42fff0"))

func atur_hujan(aktif: bool) -> void:
	aktif_hujan = aktif
	hujan.visible = aktif
	if aktif:
		hujan.restart()
	hujan.emitting = aktif
	if hujan_luar != null and not aktif:
		hujan_luar.visible = false
		hujan_luar.emitting = false
	ASPAL.set_shader_parameter("hujan_aktif", aktif)
	var beton := BETON as StandardMaterial3D
	if beton != null:
		beton.roughness = 0.26 if aktif else 0.86
		beton.metallic_specular = 0.82 if aktif else 0.35
		beton.clearcoat_enabled = aktif
		beton.clearcoat = 0.45 if aktif else 0.0
		beton.clearcoat_roughness = 0.18
	var trotoar := TROTOAR as StandardMaterial3D
	if trotoar != null:
		trotoar.albedo_color = Color(0.78, 0.82, 0.88, 1) if aktif else Color(0.92, 0.92, 0.92, 1)
		trotoar.roughness = 0.62 if aktif else 1.0
		trotoar.metallic_specular = 0.80 if aktif else 0.42
		trotoar.clearcoat_enabled = aktif
		trotoar.clearcoat = 0.68 if aktif else 0.0
		trotoar.clearcoat_roughness = 0.14
	tombol.text = "H  Hujan · " + ("Nyala" if aktif else "Mati")
	gaya_tombol_hujan(aktif)
