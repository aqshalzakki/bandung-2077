@tool
extends "res://bentuk.gd"
## Rolling door bercat dengan nama bengkel dan lampu sorot kecil (node anak "Lampu").
## Asal node di tengah bawah bukaan, di muka tembok.

@export var nama := "BUBUT CIKAPUNDUNG"
@export var cat := "789794"

func _ready():
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://material/pintu_lipat.gdshader")
	paint.set_shader_parameter("logam", preload("res://textures/rusty_metal_06_Diffuse.jpg"))
	paint.set_shader_parameter("cat", Color(cat))
	for n in 16:
		var slat = box(0, 0.69 + n * 0.089, 0.14, 2.18, 0.086, 0.06, STEEL)
		slat.material_override = paint
		slat.set_layer_mask_value(3, true)  # hanya lapis 3 yang disorot SpotLight "Lampu"
	var cat_nama := words(0, 1.39, 0.18, nama, 0.157, "d9d2c2", FONT_POSTER)
	cat_nama.shaded = true
	cat_nama.set_layer_mask_value(3, true)
	cat_nama.outline_size = 5
	cat_nama.outline_modulate = Color("1b2226", 0.55)
	# Pelat dan lengan lampu saling tumpang di tiap sambungan.
	box(0, 2.17, 0.012, 0.14, 0.072, 0.044, INK, 0, 0.008)
	box(0, 2.17, 0.106, 0.074, 0.038, 0.182, STEEL, 0, 0.008)
	box(0, 2.17, 0.19, 0.20, 0.054, 0.096, INK, 0, 0.01)
	box(0, 2.144, 0.196, 0.158, 0.014, 0.064, "ffdb9e", 1.5, 0.005)
