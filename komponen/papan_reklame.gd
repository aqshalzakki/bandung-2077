@tool
extends "res://bentuk.gd"
## Papan reklame mendatar dengan garis neon bawah dan samping kiri.
## Asal node di tengah papan; muka ke z+.

@export var judul := "PASAR CIKAPUNDUNG"
@export var lebar := 6.0
@export var neon := MINT

func _ready():
	box(0, 0, 0, lebar, 1.34, 0.20, INK)
	box(0, -0.55, 0.11, lebar - 0.18, 0.09, 0.04, neon, 2.8)
	box(-lebar * 0.48, 0, 0.11, 0.08, 1.12, 0.04, neon, 2.1)
	words(0, 0.05, 0.12, judul, 0.48, neon)
