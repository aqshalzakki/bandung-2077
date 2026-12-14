@tool
extends "res://bentuk.gd"
## Pintu toko dengan ambang, pelat tendang, gagang, nomor, dan strip neon.
## Asal node di tengah bawah pintu, di muka tembok.

@export var nomor := 1
@export var neon := GOLD

func _ready():
	box(0, 1.19, 0.055, 1.25, 2.38, 0.14, INK)
	box(0, 1.13, 0.12, 1.04, 2.21, 0.06, STEEL)
	box(0, 1.57, 0.151, 0.82, 1.13, 0.04, INK)
	words(0, 1.56, 0.177, "%02d" % nomor, 0.24, neon, FONT_MONO)
	box(0, 2.26, 0.14, 1, 0.04, 0.05, neon, 2)
	box(0.39, 0.92, 0.19, 0.035, 0.28, 0.07, IVORY)
	for n in 4:
		box(0, 0.28 + n * 0.065, 0.155, 0.75, 0.028, 0.025, INK)
