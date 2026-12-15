@tool
extends "res://bentuk.gd"
## Papan reklame mendatar dengan garis neon bawah dan samping kiri.
## Asal node di tengah papan; muka ke z+.

@export var judul := "PASAR CIKAPUNDUNG"
@export var lebar := 6.0
@export var neon := MINT

func _ready():
	box(0, 0, 0, lebar, 1.34, 0.20, INK)
	for sy in [-0.67, 0.67]:
		box(0, sy, 0.01, lebar + 0.04, 0.04, 0.24, STEEL, 0, 0.008)
	box(0, -0.55, 0.11, lebar - 0.18, 0.09, 0.04, neon, 2.8)
	box(-lebar * 0.48, 0, 0.11, 0.08, 1.12, 0.04, neon, 2.1)
	huruf_timbul(0, 0.05, 0.125, judul, 0.45, neon, FONT_PAPAN, 0.052, 1.55)
