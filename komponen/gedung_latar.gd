@tool
extends "res://bentuk.gd"
## Tiga baris gedung latar di belakang simpang (z-), digambar sebagai empat MultiMesh
## (satu per gaya fasad, fasad_jauh.gdshader), plus antena, lis atap, dan tiga
## PapanReklame. Asal node = asal simpang. Sengaja satu scene untuk semua gedung
## supaya tetap empat draw call.

const PAPAN_REKLAME = preload("res://komponen/PapanReklame.tscn")

func _ready():
	var facade := ShaderMaterial.new()
	facade.shader = preload("res://material/fasad_jauh.gdshader")
	var blocks_by_style := [[], [], [], []]
	for row in 3:
		for i in range(-5, 6):
			var style := posmod(i + 2 * row, 4)
			var height := 4.0 + row * 6.0 + posmod(i * 7 + row * 5, 9)
			var x := i * 7.4 + (3.6 if row == 1 else 0.0)
			var z := -15.0 - row * 14 - posmod(i * 3, 4)
			var width := 5.4 + posmod(i, 3) * 0.6
			var dims := Vector3(width, height, 5.5)
			blocks_by_style[style].append(Transform3D(Basis.from_scale(dims), Vector3(x, height / 2, z)))
			var levels := 1 + int(style == 2)
			for level in levels:
				var roof_height := 0.52 + style * 0.58
				width *= 0.72
				var roof_pos := Vector3(x + 0.24 * level, height + roof_height / 2, z)
				var roof_scale := Vector3(width, roof_height, 4.6 - level)
				blocks_by_style[style].append(Transform3D(Basis.from_scale(roof_scale), roof_pos))
				height += roof_height
			if style == 2 or style == 3:
				tube(Vector3(x, height, z), Vector3(x, height + 2.0, z), 0.055, STEEL)
				pill(x, height + 2.0, z, 0.085, 0.17, "ff7654", 1.8)
			elif row == 0:
				box(x, height - 0.10, z, width + 0.22, 0.12, 4.76, STEEL)
	for style in blocks_by_style.size():
		batch(facade, blocks_by_style[style], style)
	# Muka papan tepat di depan fasad gedungnya masing-masing.
	reklame(Vector3(-7.4, 4.35, -13.12), 6.0, "PASAR CIKAPUNDUNG", MINT)
	reklame(Vector3(7.4, 7.55, -15.12), 6.3, "SUARA PARAHYANGAN", PINK)
	reklame(Vector3(3.6, 13.8, -26.08), 6.35, "RADIO TANGKUBAN", GOLD)

func batch(facade: ShaderMaterial, transforms: Array, style: int):
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = BoxMesh.new()
	multi.instance_count = transforms.size()
	for i in transforms.size():
		multi.set_instance_transform(i, transforms[i])
	var body := MultiMeshInstance3D.new()
	body.multimesh = multi
	body.material_override = facade
	body.set_instance_shader_parameter("gaya", float(style))
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)

func reklame(pos: Vector3, lebar: float, judul: String, neon: String):
	var papan = PAPAN_REKLAME.instantiate()
	papan.judul = judul
	papan.lebar = lebar
	papan.neon = neon
	papan.position = pos
	add_child(papan)
