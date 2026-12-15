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
const UAP_BRAGA = preload("res://komponen/UapBraga.tscn")

func _ready():
	# Jalan dan trotoar.
	var jalan := lantai(14, 22, -15, 30.5, 0.0, "262b34") as MeshInstance3D
	jalan.material_override = ASPAL
	jalan.set_instance_shader_parameter("pengali_riak_lokal", 1.55)
	jalan.set_instance_shader_parameter("lembut_genangan", 1.0)
	jalan.set_instance_shader_parameter("pantulan_blok_cyber", 1.0)
	for x0 in [12.0, 22.0]:
		lantai(x0, x0 + 2, -15, 30.5, 0.08, "6b6760").material_override = BETON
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
