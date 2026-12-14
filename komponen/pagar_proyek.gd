@tool
extends "res://bentuk.gd"
## Pagar seng proyek setinggi 2.4 m sepanjang x lokal, mulai dari asal node,
## dengan papan nama proyek di tengah. Muka ke z+.

@export var panjang := 10.0
@export var tulisan := "PROYEK"

func _ready():
	var n := maxi(1, roundi(panjang / 2.0))
	var unit := panjang / n
	for i in n:
		box((i + 0.5) * unit, 1.2, 0, unit - 0.04, 2.4, 0.08, "aeb5bd" if i % 2 == 0 else "9aa2ab", 0, 0.02)
	for i in n + 1:
		box(i * unit, 1.25, 0.06, 0.1, 2.5, 0.1, "3b4350")
	box(panjang / 2, 2.32, 0.07, panjang, 0.12, 0.04, "1f5fa8")
	box(panjang / 2, 1.5, 0.07, 2.2, 0.7, 0.03, "f2c230")
	words(panjang / 2, 1.5, 0.09, tulisan, 0.22, INK)
	solid(panjang / 2, 1.5, 0, panjang, 3, 0.2)
