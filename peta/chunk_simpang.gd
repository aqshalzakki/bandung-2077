@tool
extends "res://peta/chunk.gd"
## Chunk Simpang Cikapundung (x -8..27, z -27..-15). Visual simpang ada di
## komponen Simpang (dibuat gang.gd); chunk ini menambah lantai berpijak, batas
## utara di depan gedung latar, blok barat gang, dan penutup jalan di kedua ujung.

const PAGAR = preload("res://komponen/PagarProyek.tscn")
const BARIKADE = preload("res://komponen/Barikade.tscn")
const DETAIL = preload("res://komponen/DetailGang.tscn")
const PAPAN_REKLAME = preload("res://komponen/PapanReklame.tscn")

func _ready():
	# Collision saja: visual aspal dan trotoar sudah ada di Simpang.
	solid(9.5, -0.1, -19.5, 35, 0.2, 9)  # jalan, atas y 0
	solid(9.5, -0.02, -25.5, 35, 0.2, 3)  # trotoar, atas y 0.08 (visual 0.12)
	dinding(-8, 27, -27.3, -26.9)  # depan gedung latar (tanpa collision)
	blok(-9.5, -2.55, -15, 15, 9)  # massa bangunan di balik toko kiri gang
	pasang(PAGAR, Vector3(-7, 0, -15), PI / 2, {"panjang": 11.9, "tulisan": "PROYEK MRT"})
	pasang(BARIKADE, Vector3(26, 0, -26.9), -PI / 2, {"panjang": 11.9})
	pasang(PAPAN_REKLAME, Vector3(7.2, 5.4, -15.22), PI, {"judul": "PASAR CIKAPUNDUNG", "lebar": 4.8, "neon": GOLD})
	dekorasi_dinding_simpang()

func dekorasi_dinding_simpang() -> void:
	var d = DETAIL.instantiate()
	add_child(d)
	var f := Transform3D.IDENTITY
	var z := -15.08
	# Fasad samping kanan (x 2.8..11.8) & kiri (x -6.8..-2.8) yang menghadap simpang
	for rentang in [[2.8, 11.8, 11.0, MINT], [-6.8, -2.8, 8.6, PINK]]:
		var x0: float = rentang[0]
		var x1: float = rentang[1]
		var h: float = rentang[2]
		var w := x1 - x0
		var xc := (x0 + x1) * 0.5
		d.piece(f, "dinding", Vector3(xc, 0.35, z), Vector3(w, 0.7, 0.12), "2c303a")
		d.piece(f, "led", Vector3(xc, 3.65, z - 0.06), Vector3(w - 0.3, 0.06, 0.04), rentang[3])
		d.link(f, "tabung", Vector3(x0 + 0.25, 0.2, z - 0.10), Vector3(x0 + 0.25, h - 0.8, z - 0.10), 0.08, "5e4c44")
		var kolom := maxi(2, int(w / 2.2))
		var step := w / kolom
		for i in kolom:
			var x := x0 + (i + 0.5) * step
			d.piece(f, "dinding", Vector3(x - step * 0.5, h * 0.5, z), Vector3(0.24, h, 0.16), "454954")
			for l in 2:
				var y := 4.8 + l * 2.8
				if y > h - 1.2:
					continue
				var nyala := (i + l) % 2 == 0
				d.piece(f, "jendela" if nyala else "dinding", Vector3(x, y, z - 0.02), Vector3(1.15, 1.55, 0.08),
					"ffd498" if nyala else "1b2130")
				d.piece(f, "dinding", Vector3(x, y - 0.86, z - 0.05), Vector3(1.32, 0.12, 0.14), "6d6860")
			# Poster jalanan di lantai dasar
			d.piece(f, "poster", Vector3(x, 1.45, z - 0.08), Vector3(0.55, 0.82, 1.0),
				[MINT, GOLD, PINK][i % 3], Vector3(0, PI, 0), Color(i % 3, i * 0.37, 0.4, 0))
	d.build()
	for m in d.get_children():
		if m is GeometryInstance3D:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.visibility_range_end = 42.0
