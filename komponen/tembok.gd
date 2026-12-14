@tool
extends "res://bentuk.gd"
## Tembok depan satu toko selebar 5 m: badan bata/beton, plin, pipa, jendela atas
## dengan lis, dan AC lama. z lokal 0 = muka bata, z+ ke arah gang.

const BATA = preload("res://material/Bata.tres")
const BETON = preload("res://material/Beton.tres")
const LOGAM = preload("res://material/Logam.tres")

@export var tinggi := 10.0
@export var warna := "485264"
@export var beton := false
## Menggeser pola jendela yang menyala.
@export var pola := 0

func _ready():
	box(0, tinggi / 2.0, -0.26, 5, tinggi, 0.52, warna).material_override = BETON if beton else BATA
	box(0, 0.4, 0, 4.97, 0.8, 0.1, INK).material_override = BETON
	for x in [2.12, 2.31]:
		tube(Vector3(x, 0, 0.1), Vector3(x, 9, 0.1), 0.062, "935c47" if x < 2.2 else STEEL).material_override = LOGAM
		for y in [0.4, 2, 3.6, 5, 7]:
			box(x, y, 0.1, 0.17, 0.08, 0.18, INK)
	for y in [4.6, 7.6]:
		box(0, y - 1.05, 0.12, 4, 0.2, 0.32, STEEL)
		for n in 6:
			var x = -1.55 + n * 0.62
			box(x, y, 0.02, 0.61, 1.92, 0.1, INK)
			box(x, y, 0.08, 0.5, 1.73, 0.055, IVORY if (n + pola) % 5 < 2 else INK, 0.51)
			box(x, y + 0.46, 0.12, 0.56, 0.055, 0.04, warna)
	# AC lama dan kisi-kisinya.
	solid(-1, 3.38, 0.32, 1.1, 0.58, 0.48)
	solid(0, 3.55, 0.12, 4, 0.2, 0.32)
	box(-1, 3.38, 0.32, 1.1, 0.58, 0.42, "858799")
	for n in 7:
		box(-1, 3.18 + n * 0.063, 0.53, 0.93, 0.032, 0.04, INK)
