@tool
extends "res://bentuk.gd"
## Deretan barikade plastik oranye-putih sepanjang x lokal, mulai dari asal node.
## Collision dibuat 2.5 m supaya tidak bisa dilompati.

@export var panjang := 6.0

func _ready():
	var n := maxi(1, roundi(panjang / 1.2))
	var unit := panjang / n
	for i in n:
		var x := (i + 0.5) * unit
		box(x, 0.45, 0, unit - 0.06, 0.9, 0.42, "e0782f" if i % 2 == 0 else "d9d9d2", 0, 0.08)
		box(x, 0.62, 0.215, unit - 0.2, 0.12, 0.02, "f2f2ea" if i % 2 == 0 else "e0782f")
	solid(panjang / 2, 1.25, 0, panjang, 2.5, 0.42)
