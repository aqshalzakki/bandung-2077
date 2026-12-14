@tool
extends "res://bentuk.gd"
## Persimpangan Cikapundung di mulut gang: jalan raya, trotoar, marka, zebra cross,
## patok, dua LampuJalan, Halte, GedungLatar, ReflectionProbe, dan FogVolume.
## Hanya visual: lantai berpijak dan batas ada di peta/chunk_simpang.gd.
## Asal node di mulut gang (z gang -15); simpang membentang ke z-.

const LAMPU_JALAN = preload("res://komponen/LampuJalan.tscn")
const HALTE = preload("res://komponen/Halte.tscn")
const GEDUNG_LATAR = preload("res://komponen/GedungLatar.tscn")
const ASPAL = preload("res://material/Aspal.tres")
const BETON = preload("res://material/Beton.tres")

func _ready():
	var jalan := box(0, -0.12, -4.5, 78, 0.22, 9, "283344")
	jalan.material_override = ASPAL
	jalan.set_instance_shader_parameter("lembut_genangan", 1.0)
	box(0, 0.01, -10.1, 78, 0.22, 2.2, "576477").material_override = BETON
	for x in range(-32, 33, 5):
		box(x, 0.002, -4.5, 2.3, 0.015, 0.09, "d7b76d")
	for i in 9:
		box(1.9, 0.004, -0.65 - i * 0.93, 1.65, 0.014, 0.36, "c1bca9")
	for x in [-1.55, 1.55]:
		pill(x, 0.41, 0.16, 0.09, 0.82, STEEL)
		box(x, 0.65, 0.16, 0.16, 0.065, 0.16, GOLD, 0.6)
	add_child(GEDUNG_LATAR.instantiate())
	var halte = HALTE.instantiate()
	halte.position = Vector3(0, 0, -10.5)
	add_child(halte)
	for x in [-4.0, 5.2]:
		var lampu = LAMPU_JALAN.instantiate()
		lampu.position = Vector3(x, 0, -8.85 if x < 0 else -2.8)
		add_child(lampu)
	var probe := ReflectionProbe.new()
	probe.size = Vector3(25, 8, 10)
	probe.box_projection = true
	probe.position = Vector3(0, 2.5, -5.25)
	probe.origin_offset = Vector3(0, -1.55, 0)
	probe.cull_mask = 1
	probe.intensity = 0.88
	add_child(probe)
	var mist := FogVolume.new()
	mist.size = Vector3(84, 38, 55)
	var fog := ShaderMaterial.new()
	fog.shader = preload("res://material/kabut_simpang.gdshader")
	mist.material = fog
	add_child(mist)
	mist.position = Vector3(0, 13, -28.5)
