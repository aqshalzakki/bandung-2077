@tool
extends "res://bentuk.gd"
## Gerobak batagor. Lampu etalase, lampu depan, dan uap panci adalah node anak di
## Gerobak.tscn, jadi ikut pindah bersama gerobak. Asal node di tanah, tengah gerobak;
## z+ = muka papan "ASLI BANDUNG".
## Catatan: clip hujan di hujan.gdshader dan toko 7 di DetailGang masih memakai
## posisi gerobak di gang (1.15, 8.85, rotasi -0.16).

func _ready():
	solid(0, 1.02, 0, 1.12, 2.04, 1.78)
	box(0, 0.61, 0, 0.94, 0.58, 1.56, "bf3422")
	box(0, 0.33, 0, 0.99, 0.1, 1.6, INK)
	box(0, 0.96, 0, 1.08, 0.12, 1.72, "aca9a2")
	for s in [-1, 1]:
		var wheel = group(Vector3(s * 0.49, 0.31, 0))
		for pair in [[0.31, INK], [0.24, STEEL], [0.19, INK], [0.06, GOLD]]:
			var r = pair[0]
			wheel.pill(s * (0.31 - r) * 0.28, 0, 0, r, 2 * r, pair[1]).scale.x = 0.19
		for t in [-1, 1]:
			box(s * 0.44, 1.37, t * 0.73, 0.048, 0.78, 0.048, IVORY)
			box(s * 0.39, 0.2, t * 0.68, 0.05, 0.4, 0.05, INK)
	box(0, 1.82, 0, 1.13, 0.32, 1.8, "9c241e", 0.4)
	box(0, 2, 0, 1.18, 0.07, 1.85, GOLD, 2)
	box(0, 1.65, 0, 1.1, 0.038, 1.76, IVORY, 3)
	words(0, 1.82, 0.91, "BATAGOR", 0.19, IVORY, FONT_POSTER)
	words(-0.574, 1.82, 0, "BATAGOR  •  EMA", 0.185, IVORY, FONT_POSTER).rotation.y = -PI / 2
	words(0, 0.62, 0.792, "ASLI BANDUNG", 0.109, IVORY, FONT_POSTER)
	box(0, 0.47, 0.79, 0.78, 0.025, 0.022, GOLD, 1)
	box(0, 1.06, 0.42, 0.72, 0.08, 0.48, INK)
	for i in 5:
		for j in 3:
			box(i * 0.125 - 0.25, 1.15, j * 0.13 + 0.29, 0.12, 0.105, 0.116, "efac43").rotation.y = i + j
	pill(0, 1.13, -0.37, 0.28, 0.56, STEEL).scale.y = 0.57
	pill(0, 1.26, -0.37, 0.29, 0.58, "c2c5cb").scale.y = 0.22
	pill(0, 1.34, -0.37, 0.045, 0.09, INK)
	for i in 2:
		pill(0.31 - i * 0.14, 1.15, 0.08, 0.06, 0.27, PINK if i else GOLD)
	shadow(1.55, 2.3)
