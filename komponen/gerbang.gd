@tool
extends "res://bentuk.gd"
## Gerbang gang selebar 4 m dengan pintu logam dan strip neon, plus lima menara
## latar di belakangnya (z-). Asal node di tanah, tengah gerbang; z+ menghadap gang.

const LOGAM = preload("res://material/Logam.tres")

@export var teks := "BANDUNG"
@export var subteks := "07   /   BDG"
## Gerbang terbuka: dua tiang dan balok atas, tanpa pintu (bisa dilewati).
@export var terbuka := false

func _ready():
	if terbuka:
		for s in [-1, 1]:
			box(s * 1.95, 1.45, -0.22, 0.3, 2.9, 0.4, INK)
			solid(s * 1.95, 1.45, -0.2, 0.3, 2.9, 0.4)
			box(s * 1.82, 1.4, 0.04, 0.058, 2.78, 0.08, MINT, 4)
		box(0, 3.45, -0.22, 4.2, 1.1, 0.4, INK)
		solid(0, 3.45, -0.2, 4, 1.1, 0.4)
		huruf_timbul(0, 3.36, 0.006, teks, 0.56, IVORY, FONT_PAPAN, 0.058, 1.15)
	else:
		solid(0, 2, -0.2, 4, 4, 0.4)
		box(0, 2, -0.22, 4.2, 4, 0.4, INK)
		for n in 2:
			box(n * 1.4 - 0.7, 1.4, -0.02, 1.38, 2.78, 0.08, STEEL).material_override = LOGAM
			box(n * 3 - 1.5, 1.4, 0.04, 0.058, 2.78, 0.08, MINT, 4)
		huruf_timbul(0, 3.36, 0.006, teks, 0.56, IVORY, FONT_PAPAN, 0.058, 1.15)
		words(0, 1.53, 0.04, subteks, 0.24, MINT)
	for n in 5:
		var x = (n - 2) * 2.3
		var h = [14, 10, 19, 13, 17][n]
		box(x, h * 0.5, -7, 2.1, h, 4, INK)
		solid(x, h * 0.5, -7, 2.1, h, 4)
		box(x, h, -7, 1.44, 0.38, 3, PINK, 3)
		for y in range(5, h):
			box(x, y, -4.99, 1.68, 0.13, 0.05, MINT if n % 2 else "998cff", 1.6)
