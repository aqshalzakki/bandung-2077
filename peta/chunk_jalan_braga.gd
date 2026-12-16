@tool
extends "res://peta/chunk.gd"
## Chunk Jalan Braga (x 2.5..32, z -15..30.5): jalan 8 m beraspal + trotoar 2 m
## di kedua sisi, dari simpang (z -15) ke selatan sampai pagar proyek (z 30).
## Mulut gang kedua di trotoar barat, z 15..19.5.
## Dekorasi: deretan GedungArtDeco (muka di x 12 dan x 24, dalam 3 m) di depan
## massa bangunan polos (sama tingginya dengan blockout), trotoar beton dengan
## kerb, LampuKlasik, PapanNeon, Motor parkir, bangku, dan marka jalan.
## Kinerja: tiap massa punya penghalang occlusion culling, jadi gang dan Jalan
## Braga tidak saling menggambar di balik blok; rincian memakai visibility range.

const PAGAR = preload("res://komponen/PagarProyek.tscn")
const LAMPU = preload("res://komponen/LampuKlasik.tscn")
const PAPAN_NEON = preload("res://komponen/PapanNeon.tscn")
const PAPAN_REKLAME = preload("res://komponen/PapanReklame.tscn")
const MOTOR = preload("res://komponen/Motor.tscn")
const DETAIL = preload("res://komponen/DetailGang.tscn")
const ASPAL = preload("res://material/Aspal.tres")
const BETON = preload("res://material/Beton.tres")
const TROTOAR = preload("res://material/TrotoarBraga.tres")
const UAP_BRAGA = preload("res://komponen/UapBraga.tscn")

func _ready():
	# Jalan dan trotoar.
	var jalan := lantai(14, 22, -15, 30.5, 0.0, "262b34") as MeshInstance3D
	jalan.material_override = ASPAL
	jalan.set_instance_shader_parameter("pengali_riak_lokal", 1.55)
	jalan.set_instance_shader_parameter("lembut_genangan", 1.0)
	jalan.set_instance_shader_parameter("pantulan_blok_cyber", 1.0)
	for x0 in [12.0, 22.0]:
		lantai(x0, x0 + 2, -15, 30.5, 0.08, "6b6760").material_override = TROTOAR
	var marka = DETAIL.instantiate()
	add_child(marka)
	var f := Transform3D.IDENTITY
	for seg in 5:  # dipecah per 9 m supaya bisa dibuang frustum/occlusion per ruas
		var z0 := -15.0 + seg * 9.1
		var kerb = DETAIL.instantiate()
		add_child(kerb)
		for x in [13.89, 22.11]:
			kerb.piece(f, "dinding", Vector3(x, 0.05, z0 + 4.55), Vector3(0.22, 0.1, 9.1), "77736b")
			for n in 3:  # saluran air di tepi kerb
				kerb.piece(f, "dinding", Vector3(x + (0.3 if x < 18 else -0.3), 0.003, z0 + 1.5 + n * 3), Vector3(0.35, 0.006, 0.6), "1a1d22")
		for n in 2:
			marka.piece(f, "dinding", Vector3(18, 0.004, z0 + 1.2 + n * 4.5), Vector3(0.14, 0.008, 2.2), "d7b76d")
		kerb.build()
	for x in [14.25, 21.75]:
		marka.piece(f, "dinding", Vector3(x, 0.004, 7.75), Vector3(0.1, 0.008, 45.5), "c1bca9")
	marka.build()
	# Massa bangunan polos (blockout lama, dipendekkan 3 m untuk muka gedung) dan
	# collision rata dengan muka gedung.
	blok(2.55, 9, -15, 15, 12)
	blok(5.6, 9, 19.5, 30.5, 10)
	blok(27, 32, -15, 30.5, 14)
	dinding(9, 12, -15, 15, 12)
	dinding(9, 12, 19.5, 30.5, 10)
	dinding(24, 27, -15, 30.5, 14)
	penghalang(2.55, 12, -15, 15, 12)
	penghalang(5.6, 12, 19.5, 30.5, 10)
	penghalang(24, 32, -15, 30.5, 12)
	# Seluruh 11 gedung Jalan Braga diatur langsung di ChunkJalanBraga.tscn.
	# Lampu klasik di tepi trotoar, lengan sejajar jalan.
	for lz in [-10.0, 0.0, 10.0, 23.0]:
		pasang(LAMPU, Vector3(13.65, 0.08, lz), PI / 2)
	for lz in [-5.0, 5.0, 15.0, 25.0]:
		pasang(LAMPU, Vector3(22.35, 0.08, lz), PI / 2)
	# Papan neon menjorok dari muka gedung, di atas kanopi etalase.
	for p in [[12.81, -7.5, -1, "PGN", GOLD], [12.81, 7.0, -1, "BRAGA", PINK], [23.19, -1.0, 1, "DANSA", PINK], [23.19, 15.5, 1, "SURYA", MINT]]:
		pasang(PAPAN_NEON, Vector3(p[0], 5.6, p[1]), 0.0, {"sisi": p[2], "teks": p[3], "neon": p[4]})
	pasang(PAPAN_REKLAME, Vector3(26.2, 16.2, 4.0), -PI / 2, {"judul": "BRAGA 2077", "lebar": 5.0, "neon": MINT})
	# Motor parkir di sisi timur dan bangku di trotoar barat.
	for mz in [7.6, 9.2]:
		pasang(MOTOR, Vector3(21.35, 0, mz), PI / 2)
		solid(21.35, 0.6, mz, 0.55, 1.2, 1.7)
	var benda_script := preload("res://komponen/destructible/benda_rusak.gd")
	for bz in [-5.0, 5.0, 26.0]:
		var geser := 0.28 # Menempel tepi kerb agar ruang lewat etalase tetap lebar.
		if Engine.is_editor_hint():
			var bangku = DETAIL.instantiate()
			add_child(bangku)
			bangku.piece(f, "benda", Vector3(13.45 + geser, 0.5, bz), Vector3(0.42, 0.07, 1.6), "6b4a32")
			bangku.piece(f, "benda", Vector3(13.25 + geser, 0.78, bz), Vector3(0.06, 0.5, 1.6), "6b4a32")
			for s in [-1, 1]:
				bangku.piece(f, "benda", Vector3(13.45 + geser, 0.27, bz + s * 0.7), Vector3(0.4, 0.46, 0.06), "1e332b")
			bangku.build()
		else:
			var b := StaticBody3D.new()
			b.name = "BangkuBraga_%d" % int(bz)
			b.set_script(benda_script)
			b.set("jenis", 3)
			b.set("batas_laju", 2.2)
			b.set("pulih_otomatis", 18.0)
			b.position = Vector3(13.45 + geser, 0.08, bz)
			add_child(b)
	var ada_osm := get_node_or_null("../PetaOSM") != null
	if not ada_osm:
		pasang(PAGAR, Vector3(24, 0, 30), PI, {"panjang": 12, "tulisan": "JL. ASIA-AFRIKA  •  GEDUNG MERDEKA 2077"})
	var uap_kopi := pasang(UAP_BRAGA, Vector3(12.46, 1.38, 6.0)) as GPUParticles3D
	uap_kopi.name = "UapKopi"
	uap_kopi.amount = 4
	pasang(UAP_BRAGA, Vector3(21.81, 0.02, -7.5)).name = "UapGotUtara"
	pasang(UAP_BRAGA, Vector3(14.19, 0.02, 22.9)).name = "UapGotSelatan"
	dekorasi_khas_braga()

func dekorasi_khas_braga() -> void:
	var d := DETAIL.instantiate()
	d.name = "DekorasiKhasBraga"
	add_child(d)
	var f := Transform3D.IDENTITY
	var aksen := ["e85d4a", "36b8c4", "ebb938", "8f5cd9", "52b86a", "f07090"]

	# 1. Dua lapak lukisan trotoar khas Jalan Braga di dinding yang kosong.
	var lapak_titik := [
		[12.18, -1.5, PI * 0.5],
		[23.82, -7.5, -PI * 0.5],
	]
	for k_idx in lapak_titik.size():
		var item: Array = lapak_titik[k_idx]
		var lx: float = item[0]
		var lz: float = item[1]
		var yaw: float = item[2]
		var keluar := 1.0 if lx < 18.0 else -1.0
		var rot_k := Vector3(-0.14, yaw, 0.0)
		for p_idx in 3:
			var pz := lz + (p_idx - 1) * 0.72
			var pos := Vector3(lx + keluar * 0.06, 0.52, pz)
			d.piece(f, "dinding", pos, Vector3(0.66, 0.86, 0.05), "4e3524", rot_k)
			d.piece(f, "poster", pos + Vector3(keluar * 0.032, 0.0, 0.0), Vector3(0.58, 0.78, 1.0),
				aksen[(k_idx * 3 + p_idx) % aksen.size()], rot_k,
				Color(p_idx % 3, fmod((k_idx * 3 + p_idx) * 0.29, 0.5), 0.55, 0.0))
			for s in [-0.22, 0.22]:
				var dasar := Vector3(lx + keluar * 0.16, 0.08, pz + s)
				var atas := Vector3(lx + keluar * 0.04, 0.92, pz + s)
				d.link(f, "tabung", dasar, atas, 0.032, "3d281b")

	# 2. Bollard besi cor klasik sepanjang kerb trotoar (jaga jarak dari lampu, bangku, pot, sampah, motor, & gang kedua).
	var halang_barat := [-10.0, 0.0, 10.0, 23.0, -7.2, 13.2]
	var bangku_barat := [-5.0, 5.0, 26.0]
	var halang_timur := [-5.0, 5.0, 15.0, 25.0, 12.2, -11.5, 7.6, 9.2]
	for side_x in [13.84, 22.16]:
		var sx := float(side_x)
		var barat := sx < 18.0
		for i in 10:
			var bz := -13.0 + i * 4.5
			if barat and bz >= 14.5 and bz <= 20.0:
				continue
			var bentrok := false
			for hz in (halang_barat if barat else halang_timur):
				if absf(bz - float(hz)) < 1.45:
					bentrok = true
					break
			if not bentrok and barat:
				for bkz in bangku_barat:
					if absf(bz - float(bkz)) < 1.65:
						bentrok = true
						break
			if bentrok:
				continue
			d.link(f, "tabung", Vector3(sx, 0.08, bz), Vector3(sx, 0.68, bz), 0.11, "1c2129")
			d.piece(f, "dinding", Vector3(sx, 0.56, bz), Vector3(0.14, 0.04, 0.14), "c8a052")
			d.piece(f, "daun", Vector3(sx, 0.72, bz), Vector3(0.15, 0.15, 0.15), "28303b")

	# 3. Tempat sampah pilah 3 warna khas Bandung di tepi kerb.
	for ts in [[13.68, -7.2], [22.32, 12.2]]:
		var tx: float = ts[0]
		var tz: float = ts[1]
		d.piece(f, "dinding", Vector3(tx, 0.14, tz), Vector3(0.30, 0.12, 0.92), "1c2129")
		var warna_pilah := ["2f8a4c", "d9a738", "b83c3c"]
		for b in 3:
			var bz := tz + (b - 1) * 0.28
			d.link(f, "tabung", Vector3(tx, 0.18, bz), Vector3(tx, 0.72, bz), 0.22, warna_pilah[b])
			d.piece(f, "dinding", Vector3(tx, 0.74, bz), Vector3(0.24, 0.05, 0.24), "1c2129")

	# 4. Planter box (pot bunga trotoar kota kembang).
	for pb in [[13.68, 13.2], [22.32, -11.5]]:
		var px: float = pb[0]
		var pz: float = pb[1]
		d.piece(f, "dinding", Vector3(px, 0.29, pz), Vector3(0.55, 0.42, 1.15), "383d46")
		for s in [-0.30, 0.0, 0.30]:
			d.piece(f, "daun", Vector3(px, 0.62, pz + s), Vector3(0.46, 0.38, 0.46), "2f6e49")
			d.piece(f, "daun", Vector3(px + 0.08 * (1.0 if px < 18.0 else -1.0), 0.76, pz + s),
				Vector3(0.18, 0.16, 0.18), "e05a7a" if int(absf(s * 10.0)) % 2 == 0 else "f0c14b")

	d.build()
	for m in d.get_children():
		if m is GeometryInstance3D:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.visibility_range_end = 36.0
			m.visibility_range_end_margin = 4.0
