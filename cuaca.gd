extends Node3D

const ASPAL := preload("res://material/Aspal.tres")
const FONT_CYBER := preload("res://assets/fonts/ChakraPetch-Bold.ttf")
@onready var hujan: GPUParticles3D = $Hujan
@onready var tombol: Button = $HUD/TombolHujan

func _ready() -> void:
	tombol.add_theme_font_override("font", FONT_CYBER)
	tombol.pressed.connect(ganti_hujan)
	atur_hujan(true)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_H and event.pressed and not event.echo:
		ganti_hujan()
		get_viewport().set_input_as_handled()

func ganti_hujan() -> void:
	atur_hujan(not hujan.emitting)

func atur_hujan(aktif: bool) -> void:
	hujan.visible = aktif
	if aktif:
		hujan.restart()
	hujan.emitting = aktif
	ASPAL.set_shader_parameter("hujan_aktif", aktif)
	tombol.text = "H   Hujan   •   " + ("Nyala" if aktif else "Mati")
