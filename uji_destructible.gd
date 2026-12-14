extends Node3D
## Pengendali scene uji terpisah UjiDestructible.tscn (3 objek pre-fractured,
## 1 gedung kokoh yang tidak bisa hancur, serta kendaraan dengan 3 tingkat kerusakan).

const KERUSAKAN_SCRIPT := preload("res://komponen/destructible/kerusakan_kendaraan.gd")
const KOLAM_SCRIPT := preload("res://komponen/destructible/kolam_serpihan.gd")
const FONT_CYBER := preload("res://assets/fonts/ChakraPetch-Bold.ttf")

var info_label: Label
var mobil: RigidBody3D
var motor: RigidBody3D
var kerusakan_mobil: Node
var kerusakan_motor: Node
var kualitas: Node

func _ready() -> void:
	kualitas = get_node_or_null("Kualitas")
	mobil = get_node_or_null("MobilUji") as RigidBody3D
	motor = get_node_or_null("MotorUji") as RigidBody3D

	if mobil != null:
		kerusakan_mobil = Node.new()
		kerusakan_mobil.name = "KerusakanKendaraan"
		kerusakan_mobil.set_script(KERUSAKAN_SCRIPT)
		mobil.add_child(kerusakan_mobil)
	if motor != null:
		kerusakan_motor = Node.new()
		kerusakan_motor.name = "KerusakanKendaraan"
		kerusakan_motor.set_script(KERUSAKAN_SCRIPT)
		motor.add_child(kerusakan_motor)

	var layer := CanvasLayer.new()
	add_child(layer)
	info_label = Label.new()
	info_label.add_theme_font_override("font", FONT_CYBER)
	info_label.add_theme_font_size_override("font_size", 14)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("101829e0")
	bg.set_corner_radius_all(7)
	bg.border_width_left = 4
	bg.border_color = Color("42fff0")
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		bg.set_content_margin(side, 14 if side < 2 else 10)
	info_label.add_theme_stylebox_override("normal", bg)
	info_label.position = Vector2(24, 72)
	layer.add_child(info_label)

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_R:
		reset_uji()
		get_viewport().set_input_as_handled()

func reset_uji() -> void:
	var kolam := KOLAM_SCRIPT.dapatkan(self)
	if kolam != null:
		kolam.reset_semua()
	for b in get_tree().get_nodes_in_group("benda_destructible"):
		if b.has_method("pulihkan"):
			b.pulihkan()
	if kerusakan_mobil != null:
		kerusakan_mobil.perbaiki()
	if kerusakan_motor != null:
		kerusakan_motor.perbaiki()

func _process(_dt: float) -> void:
	if info_label == null:
		return
	var kolam := get_tree().get_first_node_in_group("kolam_serpihan")
	var j_serpihan := int(kolam.jumlah_aktif()) if kolam != null else 0
	var kondisi := "—"
	if mobil != null and bool(mobil.get("dikendarai")) and kerusakan_mobil != null:
		kondisi = "Mobil: " + str(kerusakan_mobil.nama_kondisi())
	elif motor != null and bool(motor.get("dikendarai")) and kerusakan_motor != null:
		kondisi = "Motor: " + str(kerusakan_motor.nama_kondisi())
	elif kerusakan_mobil != null:
		kondisi = "Mobil: " + str(kerusakan_mobil.nama_kondisi())
	var fps_txt := str(kualitas.indikator) if kualitas != null else ""
	info_label.text = "UJI DESTRUCTIBLE  •  Serpihan Pool: %d / 36  •  %s  •  R Reset\n%s" % [j_serpihan, kondisi, fps_txt]
