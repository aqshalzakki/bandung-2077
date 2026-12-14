@tool
extends "res://bentuk.gd"
## Skuter kurir dengan boks paket. Asal node di tanah, di tengah antara kedua roda;
## x+ ke depan. Collision dipasang oleh pemakai (lihat DetailGang.motor()).

@export var warna := "2b7d88"
@export var plat := "D 2077 BRG"

func _ready():
	for x in [0.6, -0.58]:
		pill(x, 0.25, 0, 0.25, 0.5, INK).scale.z = 0.42
		pill(x, 0.25, 0, 0.06, 0.12, MINT, 2).scale.z = 2.2
	box(-0.38, 0.3, -0.05, 0.5, 0.2, 0.14, STEEL)
	box(0.08, 0.3, 0, 0.62, 0.07, 0.32, INK)
	box(0.42, 0.62, 0, 0.12, 0.62, 0.34, warna).rotation.z = -0.3
	box(0.6, 0.52, 0, 0.36, 0.05, 0.16, warna).rotation.z = -0.2
	for z in [-0.07, 0.07]:
		tube(Vector3(0.6, 0.25, z), Vector3(0.48, 0.95, z), 0.02, STEEL)
	box(0.46, 1.0, 0, 0.16, 0.14, 0.22, warna)
	tube(Vector3(0.42, 1.06, -0.26), Vector3(0.42, 1.06, 0.26), 0.016, INK)
	box(0.55, 0.98, 0, 0.04, 0.07, 0.16, IVORY, 3)
	for z in [-0.2, 0.2]:
		tube(Vector3(0.42, 1.06, z), Vector3(0.4, 1.22, z * 1.1), 0.008, STEEL)
		box(0.4, 1.25, z * 1.1, 0.03, 0.06, 0.09, INK)
	box(-0.38, 0.62, 0, 0.62, 0.42, 0.32, warna)
	for z in [-0.165, 0.165]:
		box(-0.38, 0.58, z, 0.5, 0.025, 0.012, PINK, 2)
	box(-0.3, 0.88, 0, 0.7, 0.1, 0.28, INK, 0, 0.05)
	box(-0.72, 0.66, 0, 0.12, 0.18, 0.24, warna)
	box(-0.79, 0.7, 0, 0.02, 0.05, 0.2, "ff2a2a", 2.5)
	box(-0.78, 0.44, 0, 0.02, 0.12, 0.26, INK)
	words(-0.792, 0.44, 0, plat, 0.05, IVORY, FONT_MONO).rotation.y = -PI / 2
	tube(Vector3(-0.2, 0.28, 0.17), Vector3(-0.72, 0.36, 0.17), 0.035, STEEL)
	# Boks paket di rak belakang.
	box(-0.62, 0.95, 0, 0.36, 0.03, 0.3, STEEL)
	box(-0.62, 1.15, 0, 0.44, 0.38, 0.42, "e6a23c", 0, 0.03)
	words(-0.62, 1.16, 0.212, "PAKET 07", 0.075, INK)
	words(-0.842, 1.16, 0, "PAKET 07", 0.06, INK).rotation.y = -PI / 2
	box(-0.62, 1.32, 0.212, 0.3, 0.02, 0.006, MINT, 2)
	tube(Vector3(-0.02, 0.3, -0.16), Vector3(-0.06, 0.01, -0.26), 0.014, STEEL)
