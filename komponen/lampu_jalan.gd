@tool
extends "res://bentuk.gd"
## Tiang lampu jalan dengan lengan ke z+. Sumber cahayanya node anak "Lampu"
## di LampuJalan.tscn (warna, energi, dan jangkauan diatur di sana).

func _ready():
	solid(0, 2.3, 0, 0.22, 4.6, 0.22)
	box(0, 2.3, 0, 0.10, 4.6, 0.11, "506172")
	box(0, 0.25, 0, 0.22, 0.5, 0.22, STEEL)
	box(0, 4.58, 0.46, 0.09, 0.10, 1.02, STEEL)
	box(0, 4.54, 1.04, 0.58, 0.12, 0.56, INK)
	box(0, 4.47, 1.04, 0.47, 0.035, 0.42, IVORY, 3.1)
