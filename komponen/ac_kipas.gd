@tool
extends "res://bentuk.gd"
## Unit AC luar dengan kipas berputar (node "Kipas" diputar di _process).
## Asal node di muka tembok, tengah unit; muka ke z+.

@export var warna := "a7a9b0"
@export var putaran := 9.0

var kipas: Node3D

func _ready():
	box(0, 0, 0.17, 0.8, 0.55, 0.32, warna, 0, 0.03)
	pill(0.12, 0, 0.33, 0.2, 0.4, "1a1e24").scale.z = 0.08
	kipas = Node3D.new()
	kipas.name = "Kipas"
	kipas.position = Vector3(0.12, 0, 0.345)
	add_child(kipas)
	for i in 3:
		var poros := Node3D.new()
		poros.rotation.z = i * TAU / 3
		kipas.add_child(poros)
		box(0, 0.08, 0, 0.09, 0.17, 0.01, "c9ccd2", 0, 0.01).reparent(poros, false)
	for i in 3:
		box(0.12, -0.12 + i * 0.12, 0.36, 0.4, 0.012, 0.012, "2a2f36", 0, 0.004)
	box(-0.28, 0, 0.335, 0.16, 0.42, 0.012, Color(warna).darkened(0.25).to_html(false))
	for s in [-1, 1]:
		box(s * 0.3, -0.3, 0.17, 0.04, 0.04, 0.38, "2a2f36", 0, 0.01)
	for node in find_children("*", "GeometryInstance3D", true, false):
		var g := node as GeometryInstance3D
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.visibility_range_end = 35.0
		g.visibility_range_end_margin = 2.0
	set_process(not Engine.is_editor_hint())

func _process(delta):
	kipas.rotation.z -= putaran * delta
