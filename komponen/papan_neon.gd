@tool
extends "res://bentuk.gd"
## Papan neon vertikal dua muka yang menempel ke tembok lewat dua lengan.
## Asal node di tengah papan. sisi = -1 untuk tembok kiri (x-), 1 untuk tembok kanan.

@export var teks := "KOPI"
@export var neon := MINT
@export_enum("Kiri:-1", "Kanan:1") var sisi := -1

func _ready():
	solid(0, 0, 0, 0.68, 2.1, 0.22)
	box(0, 0, 0, 0.68, 2.1, 0.22, INK, 0, 0.1)
	for y in [-0.66, 0.66]:
		box(sisi * 0.51, y, 0, 0.6, 0.09, 0.1, STEEL)
	for a in [0, PI]:
		var face = group(Vector3.ZERO, float(a))
		face.box(0, 0, 0.11, 0.6, 2, 0.05, neon, 3)
		face.box(0, 0, 0.14, 0.54, 1.94, 0.04, INK)
		var gap = 1.72 / teks.length()
		for n in teks.length():
			face.huruf_timbul(0, 0.86 - (n + 0.5) * gap, 0.177, teks[n], minf(0.42, gap * 0.96), neon, FONT_NEON, 0.04, 1.85)
