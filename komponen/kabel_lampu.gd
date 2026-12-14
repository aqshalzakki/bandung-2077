@tool
extends "res://bentuk.gd"
## Tiga kabel menyeberang gang selebar 4 m; kabel terbawah membawa tiga bohlam
## kuning. Asal node di tengah gang di tanah; kabel naik miring sepanjang z.

func _ready():
	for line in 3:
		var prev = Vector3.ZERO
		for n in 13:
			var t = n / 12.0
			var p = Vector3(t * 4 - 2, 4.1 + line * 0.8 - sin(t * PI) * 0.44, t * (line - 1) * 1.6)
			if n > 0:
				tube(prev, p, 0.017, INK)
			if line == 0 and n in [3, 6, 9]:
				pill(p.x, p.y - 0.18, p.z, 0.093, 0.3, GOLD, 4)
				for dy in [0.04, 0.32]:
					box(p.x, p.y - dy, p.z, 0.15, 0.065, 0.15, INK)
			prev = p
