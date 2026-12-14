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

func _ready():
	var jalan := lantai(-6.5, 12, 15, 20.2, 0.0, "2a2f38") as MeshInstance3D
	jalan.material_override = ASPAL
	pasang(BARIKADE, Vector3(-6, 0, 20.2), PI / 2, {"panjang": 5.2})
	pasang(LAMPU_JALAN, Vector3(9, 0, 19.25), PI)
	pasang(LAMPU_JALAN, Vector3(-4.6, 0, 19.75), PI)
	pasang(PAPAN_NEON, Vector3(11.3, 4.3, 15.65), PI / 2, {"sisi": -1, "teks": "GANG", "neon": MINT})
	dekorasi_gang_kedua()

func dekorasi_gang_kedua() -> void:
	var d = DETAIL.instantiate()
	add_child(d)
	var f := Transform3D.IDENTITY
	# Dinding utara (z = 15.08, menghadap +Z) & dinding selatan (z = 19.42, menghadap -Z)
	for sisi in [[2.8, 11.6, 15.08, 1.0, GOLD], [5.8, 11.6, 19.42, -1.0, PINK], [-5.8, -2.7, 15.08, 1.0, MINT]]:
		var x0: float = sisi[0]
		var x1: float = sisi[1]
		var z: float = sisi[2]
		var dir: float = sisi[3]
		var w := x1 - x0
		var xc := (x0 + x1) * 0.5
		d.piece(f, "dinding", Vector3(xc, 0.32, z), Vector3(w, 0.64, 0.12), "2b303a")
		d.piece(f, "led", Vector3(xc, 3.2, z + 0.06 * dir), Vector3(w - 0.3, 0.05, 0.04), sisi[4])
		d.link(f, "tabung", Vector3(x0 + 0.2, 0.2, z + 0.10 * dir), Vector3(x0 + 0.2, 7.6, z + 0.10 * dir), 0.075, "5c4a42")
		var n := maxi(1, int(w / 2.2))
		var step := w / n
		for i in n:
			var x := x0 + (i + 0.5) * step
			var nyala := i % 2 == 0
			d.piece(f, "jendela" if nyala else "dinding", Vector3(x, 4.6, z + 0.02 * dir), Vector3(1.1, 1.45, 0.08),
				"ffd599" if nyala else "1a2030")
			d.piece(f, "dinding", Vector3(x, 1.15, z + 0.03 * dir), Vector3(0.95, 2.05, 0.08), "262c38")
			d.piece(f, "poster", Vector3(x + 0.72, 1.45, z + 0.08 * dir), Vector3(0.48, 0.72, 1.0),
				[MINT, GOLD, PINK][i % 3], Vector3(0, 0.0 if dir > 0 else PI, 0), Color(i % 3, i * 0.41, 0.45, 0))
	# Kabel & lampu gantung hangat melintang Gang Kedua
	for kx in [4.5, 7.8, 10.8]:
		var asal := Vector3(kx, 4.4, 15.1)
		for seg in 6:
			var t := (seg + 1) / 6.0
			var z := lerpf(15.1, 19.4, t)
			var y := 4.4 - sin(t * PI) * 0.35
			var tujuan := Vector3(kx, y, z)
			d.link(f, "tabung", asal, tujuan, 0.016, "20222a")
			if seg == 2 or seg == 4:
				d.piece(f, "led", tujuan - Vector3(0, 0.07, 0), Vector3(0.08, 0.10, 0.08), "ffd07a")
			asal = tujuan
	d.build()
	for m in d.get_children():
		if m is GeometryInstance3D:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.visibility_range_end = 38.0
