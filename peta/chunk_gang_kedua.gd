@tool
extends "res://peta/chunk.gd"
## Chunk Gang Kedua (x -6..12, z 15..20): dari Jalan Braga ke barat sampai
## pelataran di luar gerbang BANDUNG, lalu masuk lagi ke gang awal. Dinding utara
## = blok antara (chunk Jalan Braga) dan blok barat (chunk Simpang); dinding selatan
## = menara di belakang gerbang dan blok selatan gang kedua.

const BARIKADE = preload("res://komponen/Barikade.tscn")
const LAMPU_JALAN = preload("res://komponen/LampuJalan.tscn")
const DETAIL = preload("res://komponen/DetailGang.tscn")
const ASPAL = preload("res://material/Aspal.tres")
const PAPAN_NEON = preload("res://komponen/PapanNeon.tscn")
const PAPAN_REKLAME = preload("res://komponen/PapanReklame.tscn")
const MOTOR = preload("res://komponen/Motor.tscn")
const UAP = preload("res://komponen/Uap.tscn")

func _ready():
	var jalan := lantai(-6.5, 12, 15, 20.2, 0.0, "2a2f38") as MeshInstance3D
	jalan.material_override = ASPAL
	pasang(BARIKADE, Vector3(-6, 0, 20.2), PI / 2, {"panjang": 5.2})
	pasang(LAMPU_JALAN, Vector3(9, 0, 19.25), PI)
	pasang(LAMPU_JALAN, Vector3(-4.6, 0, 19.75), PI)
	pasang(PAPAN_NEON, Vector3(11.3, 4.3, 15.65), PI / 2, {"sisi": -1, "teks": "GANG", "neon": MINT})
	pasang(PAPAN_NEON, Vector3(7.2, 3.9, 15.45), 0.0, {"sisi": 1, "teks": "KOPI 24J", "neon": PINK})
	pasang(PAPAN_NEON, Vector3(8.6, 4.1, 19.05), PI, {"sisi": 1, "teks": "SERVIS", "neon": GOLD})
	pasang(PAPAN_REKLAME, Vector3(7.2, 5.1, 15.22), 0.0, {"judul": "GANG SELATAN • 2077", "lebar": 3.4, "neon": MINT})
	pasang(MOTOR, Vector3(-4.0, 0.0, 15.85), 0.25, {"warna": "b84a39", "plat": "D 2077 BDG"})
	solid(-4.0, 0.55, 15.85, 1.5, 1.1, 0.7)
	pasang(UAP, Vector3(5.2, 0.25, 15.45), 0.0)
	dekorasi_gang_kedua()

func dekorasi_gang_kedua() -> void:
	var d = DETAIL.instantiate()
	add_child(d)
	var f := Transform3D.IDENTITY
	var aksen_kanopi := ["485264", "5a3848", "35505e", "5e4c36"]
	# Dinding utara (z = 15.08, menghadap +Z) & dinding selatan (z = 19.42, menghadap -Z)
	var segmen := [
		[2.8, 11.6, 15.08, 1.0, GOLD],
		[5.8, 11.6, 19.42, -1.0, PINK],
		[-5.8, -2.7, 15.08, 1.0, MINT],
	]
	for s_idx in segmen.size():
		var sisi: Array = segmen[s_idx]
		var x0: float = sisi[0]
		var x1: float = sisi[1]
		var z: float = sisi[2]
		var dir: float = sisi[3]
		var neon_sisi: String = sisi[4]
		var w := x1 - x0
		var xc := (x0 + x1) * 0.5
		var rot_y := 0.0 if dir > 0.0 else PI

		# Plin bawah, pipa vertikal & horizontal dinding
		d.piece(f, "dinding", Vector3(xc, 0.32, z), Vector3(w, 0.64, 0.14), "2b303a")
		d.piece(f, "led", Vector3(xc, 3.22, z + 0.07 * dir), Vector3(w - 0.3, 0.045, 0.04), neon_sisi)
		d.link(f, "tabung", Vector3(x0 + 0.2, 0.2, z + 0.10 * dir), Vector3(x0 + 0.2, 7.6, z + 0.10 * dir), 0.075, "5c4a42")
		d.link(f, "tabung", Vector3(x0 + 0.2, 3.38, z + 0.08 * dir), Vector3(x1 - 0.2, 3.38, z + 0.08 * dir), 0.04, "4e545e")

		# Kanopi bergaris + strip neon bibir kanopi sepanjang dinding
		d.piece(f, "dinding", Vector3(xc, 2.86, z + 0.28 * dir), Vector3(w, 0.12, 0.54), "1b1d26", Vector3(0.16 * dir, 0.0, 0.0))
		d.piece(f, "led", Vector3(xc, 2.71, z + 0.53 * dir), Vector3(w - 0.2, 0.024, 0.05), neon_sisi)
		var jumlah_belang := maxi(4, int(w / 0.32))
		var lebar_belang := w / jumlah_belang
		for b in jumlah_belang:
			var xb := x0 + (b + 0.5) * lebar_belang
			d.piece(f, "dinding", Vector3(xb, 2.77, z + 0.52 * dir), Vector3(lebar_belang * 0.96, 0.14, 0.05),
				aksen_kanopi[(s_idx + b) % aksen_kanopi.size()] if b % 2 == 0 else "747a86")

		var n := maxi(1, int(w / 2.2))
		var step := w / n
		for i in n:
			var x := x0 + (i + 0.5) * step
			var f_wall := Transform3D(Basis(Vector3.UP, rot_y), Vector3(x, 0.0, z))
			d.rng.seed = 2077 + s_idx * 313 + i * 97

			# Jendela lantai atas (interior mapping + kusen & ambang)
			var nyala := (i + s_idx) % 2 == 0
			if nyala:
				d.piece(f_wall, "interior", Vector3(0.0, 4.6, 0.02), Vector3(1.12, 1.48, 0.08),
					"ffd599", Vector3.ZERO, Color((i + s_idx) % 5, fmod(float(i * 37 + s_idx * 13) * 0.11, 1.0), 1.0, 0.0))
			else:
				d.piece(f_wall, "dinding", Vector3(0.0, 4.6, 0.02), Vector3(1.12, 1.48, 0.08), "1a2030")
			d.piece(f_wall, "dinding", Vector3(0.0, 3.80, 0.05), Vector3(1.26, 0.10, 0.12), "656058")
			d.piece(f_wall, "dinding", Vector3(0.0, 5.38, 0.04), Vector3(1.22, 0.08, 0.10), "424752")

			# Lantai dasar: pintu ruko / rolling door bergaris + bingkai
			if i % 2 == 0:
				d.piece(f_wall, "dinding", Vector3(0.0, 1.15, 0.03), Vector3(0.96, 2.08, 0.08), "262c38")
				d.piece(f_wall, "dinding", Vector3(0.0, 1.15, 0.06), Vector3(0.84, 1.96, 0.04), "343c4a")
				d.piece(f_wall, "led", Vector3(0.0, 1.98, 0.09), Vector3(0.62, 0.03, 0.015), neon_sisi)
			else:
				d.piece(f_wall, "dinding", Vector3(0.0, 1.15, 0.03), Vector3(1.36, 2.08, 0.08), "48525c")
				for baris in 5:
					d.piece(f_wall, "dinding", Vector3(0.0, 0.35 + baris * 0.38, 0.075), Vector3(1.30, 0.04, 0.02), "2c333b")

			# Poster jalanan
			d.piece(f_wall, "poster", Vector3(0.72, 1.45, 0.085), Vector3(0.48, 0.72, 1.0),
				[MINT, GOLD, PINK][(i + s_idx) % 3], Vector3(0.0, 0.0, d.rng.randf_range(-0.05, 0.05)), Color(i % 3, i * 0.41, 0.45, 0.0))

			# Meteran, AC luar, dan props trotoar padat (menempel tembok agar jalur tengah tetap lebar)
			if i % 2 == 0:
				d.meter(f_wall * Transform3D(Basis.IDENTITY, Vector3(1.45, 0.0, 0.0)))
			d.air_con(f_wall, d.rng.randf_range(-0.45, 0.45), 3.85 if i % 2 == 0 else 5.85)
			if s_idx < 2 and i < n - 1:
				var x_prop := -0.78 if i % 2 == 0 else 0.78
				match (i + s_idx) % 3:
					0:
						d.bin(f_wall, x_prop)
					1:
						d.crates(f_wall, x_prop)
					_:
						d.pots(f_wall, x_prop)
				solid(x + x_prop * (1.0 if dir > 0.0 else -1.0), 0.45, z + 0.30 * dir, 0.85, 0.9, 0.52)

	# Dua lapis kabel & bohlam gantung hangat melintang Gang Kedua
	for lapis_y: float in [4.4, 5.65]:
		for kx in [4.2, 7.6, 10.7]:
			var asal := Vector3(kx, lapis_y, 15.1)
			for seg in 6:
				var t := (seg + 1) / 6.0
				var z := lerpf(15.1, 19.4, t)
				var y := lapis_y - sin(t * PI) * (0.35 if lapis_y < 5.0 else 0.48)
				var tujuan := Vector3(kx, y, z)
				d.link(f, "tabung", asal, tujuan, 0.016, "20222a")
				if lapis_y < 5.0 and (seg == 2 or seg == 4):
					d.piece(f, "bohlam", tujuan - Vector3(0, 0.07, 0), Vector3(0.09, 0.11, 0.09), "ffd07a")
				asal = tujuan
	d.build()
	for m in d.get_children():
		if m is GeometryInstance3D:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.visibility_range_end = 42.0
