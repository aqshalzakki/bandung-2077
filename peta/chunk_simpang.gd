@tool
extends "res://peta/chunk.gd"
## Chunk Simpang Cikapundung (x -8..27, z -27..-15). Visual simpang ada di
## komponen Simpang (dibuat gang.gd); chunk ini menambah lantai berpijak, batas
## utara di depan gedung latar, blok barat gang, dan penutup jalan di kedua ujung.

const PAGAR = preload("res://komponen/PagarProyek.tscn")
const BARIKADE = preload("res://komponen/Barikade.tscn")
const DETAIL = preload("res://komponen/DetailGang.tscn")
const PAPAN_REKLAME = preload("res://komponen/PapanReklame.tscn")
const PAPAN_NEON = preload("res://komponen/PapanNeon.tscn")
const MOTOR = preload("res://komponen/Motor.tscn")
const UAP = preload("res://komponen/Uap.tscn")

func _ready():
	# Collision saja: visual aspal dan trotoar sudah ada di Simpang.
	solid(9.5, -0.1, -19.5, 35, 0.2, 9)  # jalan, atas y 0
	solid(9.5, -0.02, -25.5, 35, 0.2, 3)  # trotoar, atas y 0.08 (visual 0.12)
	dinding(-8, 27, -27.3, -26.9)  # depan gedung latar (tanpa collision)
	blok(-9.5, -2.55, -15, 15, 9)  # massa bangunan di balik toko kiri gang
	pasang(PAGAR, Vector3(-7, 0, -15), PI / 2, {"panjang": 11.9, "tulisan": "PROYEK MRT"})
	pasang(BARIKADE, Vector3(26, 0, -26.9), -PI / 2, {"panjang": 11.9})
	pasang(PAPAN_REKLAME, Vector3(7.2, 5.4, -15.22), PI, {"judul": "PASAR CIKAPUNDUNG", "lebar": 4.8, "neon": GOLD})
	pasang(PAPAN_REKLAME, Vector3(-4.8, 4.9, -15.22), PI, {"judul": "WARUNG MALAM • 77", "lebar": 3.2, "neon": PINK})
	pasang(PAPAN_NEON, Vector3(2.95, 4.4, -15.65), PI, {"sisi": 1, "teks": "CIKAPUNDUNG", "neon": MINT})
	pasang(PAPAN_NEON, Vector3(-2.95, 4.2, -15.65), PI, {"sisi": -1, "teks": "PASAR 24J", "neon": PINK})
	pasang(MOTOR, Vector3(4.2, 0.0, -15.95), -0.18, {"warna": "346a8a", "plat": "D 2077 CKP"})
	solid(4.2, 0.55, -15.95, 1.5, 1.1, 0.7)
	pasang(UAP, Vector3(8.5, 0.25, -15.55), 0.0)
	dekorasi_dinding_simpang()

func dekorasi_dinding_simpang() -> void:
	var d = DETAIL.instantiate()
	add_child(d)
	var f := Transform3D.IDENTITY
	var z := -15.08
	var aksen_kanopi := ["485264", "5a3848", "35505e", "5e4c36"]
	# Fasad samping kanan (x 2.8..11.8) & kiri (x -6.8..-2.8) yang menghadap simpang (-Z)
	var rentang_list := [[2.8, 11.8, 11.0, MINT], [-6.8, -2.8, 8.6, PINK]]
	for r_idx in rentang_list.size():
		var rentang: Array = rentang_list[r_idx]
		var x0: float = rentang[0]
		var x1: float = rentang[1]
		var h: float = rentang[2]
		var neon_sisi: String = rentang[3]
		var w := x1 - x0
		var xc := (x0 + x1) * 0.5

		# Plin bawah, pipa vertikal & horizontal dinding
		d.piece(f, "dinding", Vector3(xc, 0.35, z), Vector3(w, 0.7, 0.14), "2c303a")
		d.piece(f, "led", Vector3(xc, 3.65, z - 0.07), Vector3(w - 0.3, 0.055, 0.04), neon_sisi)
		d.link(f, "tabung", Vector3(x0 + 0.25, 0.2, z - 0.10), Vector3(x0 + 0.25, h - 0.8, z - 0.10), 0.08, "5e4c44")
		d.link(f, "tabung", Vector3(x0 + 0.25, 3.45, z - 0.08), Vector3(x1 - 0.25, 3.45, z - 0.08), 0.04, "4e545e")

		# Kanopi bergaris + strip neon bibir kanopi sepanjang dinding
		d.piece(f, "dinding", Vector3(xc, 2.95, z - 0.28), Vector3(w, 0.12, 0.54), "1b1d26", Vector3(-0.16, 0.0, 0.0))
		d.piece(f, "led", Vector3(xc, 2.80, z - 0.53), Vector3(w - 0.2, 0.024, 0.05), neon_sisi)
		var jumlah_belang := maxi(4, int(w / 0.32))
		var lebar_belang := w / jumlah_belang
		for b in jumlah_belang:
			var xb := x0 + (b + 0.5) * lebar_belang
			d.piece(f, "dinding", Vector3(xb, 2.86, z - 0.52), Vector3(lebar_belang * 0.96, 0.14, 0.05),
				aksen_kanopi[(r_idx + b) % aksen_kanopi.size()] if b % 2 == 0 else "747a86")

		var kolom := maxi(2, int(w / 2.2))
		var step := w / kolom
		for i in kolom:
			var x := x0 + (i + 0.5) * step
			var f_wall := Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0.0, z))
			d.rng.seed = 3077 + r_idx * 313 + i * 97

			d.piece(f, "dinding", Vector3(x - step * 0.5, h * 0.5, z), Vector3(0.24, h, 0.16), "454954")
			for l in 2:
				var y := 4.8 + l * 2.8
				if y > h - 1.2:
					continue
				var nyala := (i + l) % 2 == 0
				if nyala:
					d.piece(f_wall, "interior", Vector3(0.0, y, 0.02), Vector3(1.15, 1.55, 0.08),
						"ffd498", Vector3.ZERO, Color((i + l + r_idx) % 5, fmod(float(i * 29 + l * 17) * 0.13, 1.0), 1.0, 0.0))
				else:
					d.piece(f_wall, "dinding", Vector3(0.0, y, 0.02), Vector3(1.15, 1.55, 0.08), "1b2130")
				d.piece(f_wall, "dinding", Vector3(0.0, y - 0.86, 0.05), Vector3(1.32, 0.12, 0.14), "6d6860")
				d.piece(f_wall, "dinding", Vector3(0.0, y + 0.84, 0.04), Vector3(1.26, 0.08, 0.10), "424752")

			# Lantai dasar: pintu ruko berbingkai + rolling door bergaris
			if i % 2 == 0:
				d.piece(f_wall, "dinding", Vector3(0.0, 1.18, 0.03), Vector3(0.98, 2.10, 0.08), "262c38")
				d.piece(f_wall, "dinding", Vector3(0.0, 1.18, 0.06), Vector3(0.86, 1.98, 0.04), "343c4a")
				d.piece(f_wall, "led", Vector3(0.0, 2.02, 0.09), Vector3(0.64, 0.03, 0.015), neon_sisi)
			else:
				d.piece(f_wall, "dinding", Vector3(0.0, 1.18, 0.03), Vector3(1.38, 2.10, 0.08), "48525c")
				for baris in 5:
					d.piece(f_wall, "dinding", Vector3(0.0, 0.38 + baris * 0.38, 0.075), Vector3(1.32, 0.04, 0.02), "2c333b")

			# Poster jalanan
			d.piece(f_wall, "poster", Vector3(0.74, 1.45, 0.085), Vector3(0.55, 0.82, 1.0),
				[MINT, GOLD, PINK][(i + r_idx) % 3], Vector3(0.0, 0.0, d.rng.randf_range(-0.05, 0.05)), Color(i % 3, i * 0.37, 0.4, 0.0))

			# Meteran, AC luar, dan props tepi dinding
			if i % 2 == 0:
				d.meter(f_wall * Transform3D(Basis.IDENTITY, Vector3(1.42, 0.0, 0.0)))
			d.air_con(f_wall, d.rng.randf_range(-0.42, 0.42), 3.95 if i % 2 == 0 else 6.1)
			if not (r_idx == 0 and i == 0):
				var x_prop := -0.78 if i % 2 == 0 else 0.78
				match (i + r_idx) % 3:
					0:
						d.bin(f_wall, x_prop)
					1:
						d.crates(f_wall, x_prop)
					_:
						d.pots(f_wall, x_prop)
				solid(x - x_prop, 0.45, z - 0.30, 0.85, 0.9, 0.52)

	# Dua lapis kabel & bohlam gantung hangat menyeberangi mulut gang
	for lapis_y: float in [4.9, 6.1]:
		var asal := Vector3(-2.8, lapis_y, -15.25)
		for seg in 6:
			var t := (seg + 1) / 6.0
			var x := lerpf(-2.8, 2.8, t)
			var y := lapis_y - sin(t * PI) * (0.35 if lapis_y < 5.5 else 0.48)
			var tujuan := Vector3(x, y, -15.25)
			d.link(f, "tabung", asal, tujuan, 0.016, "20222a")
			if lapis_y < 5.5 and (seg == 1 or seg == 3 or seg == 5):
				d.piece(f, "bohlam", tujuan - Vector3(0, 0.07, 0), Vector3(0.09, 0.11, 0.09), "ffd07a")
			asal = tujuan

	d.build()
	for m in d.get_children():
		if m is GeometryInstance3D:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.visibility_range_end = 46.0
