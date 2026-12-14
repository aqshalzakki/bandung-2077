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
const GEDUNG = preload("res://komponen/GedungArtDeco.tscn")
const LAMPU = preload("res://komponen/LampuKlasik.tscn")
const PAPAN_NEON = preload("res://komponen/PapanNeon.tscn")
const PAPAN_REKLAME = preload("res://komponen/PapanReklame.tscn")
const MOTOR = preload("res://komponen/Motor.tscn")
const DETAIL = preload("res://komponen/DetailGang.tscn")
const ASPAL = preload("res://material/Aspal.tres")
const BETON = preload("res://material/Beton.tres")
const UAP_BRAGA = preload("res://komponen/UapBraga.tscn")

# [lebar, tinggi, gaya, nama, tahun, warna, aksen, neon, toko...]
const BARAT := [
	[8.0, 14.0, 0, "WISMA KENCANA", "1928", "d8ccb0", "8a6a3c", MINT, ["ROTI ANEKA", "KAIN DJAWA"]],
	[7.0, 12.5, 1, "GEDUNG SINAR", "1934", "c9d3c8", "3f6b5e", PINK, ["JAM & OPTIK", "RADIO SINAR"]],
	[8.0, 16.0, 2, "HOTEL PARAHYANGAN 77", "1931", "e2d6bf", "7a4a3a", GOLD, ["KOPI DJAWA", "LOBI HOTEL"]],
]
const TIMUR := [
	[8.0, 18.0, 0, "GEDUNG MERAPI", "1927", "e0d2b2", "8a6a3c", GOLD, ["ROTI SARI", "BUTIK NONA"]],
	[7.5, 12.0, 1, "RUMAH DANSA", "1938", "d8c4cc", "6e2f5a", PINK, ["DANSA", "PIRINGAN HITAM"]],
	[7.0, 14.0, 0, "KANTOR POS 77", "1930", "d2cbb6", "5a5a3a", MINT, ["POS", "PAKET KILAT"]],
	[8.0, 13.0, 2, "PASAR SENI", "1935", "dccfb4", "7a5a2a", GOLD, ["LUKISAN", "PATUNG"]],
]

## Gedung contoh mode hidup (tahap "lebih hidup" 1): GEDUNG MERAPI, sisi timur.
const GEDUNG_HIDUP := 13

func _ready():
	# Jalan dan trotoar.
	var jalan := lantai(14, 22, -15, 30.5, 0.0, "262b34") as MeshInstance3D
	jalan.material_override = ASPAL
	jalan.set_instance_shader_parameter("pengali_riak_lokal", 1.55)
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
	# Gedung yang telah didetailkan diatur langsung di ChunkJalanBraga.tscn.
	# Isi bagian deretan yang masih menggunakan konfigurasi awal.
	var z := -15.0
	for i in BARAT.size():
		z += BARAT[i][0] / 2
		gedung(BARAT[i], Vector3(12, 0, z), PI / 2, i + 1)
		z += BARAT[i][0] / 2
	z = 0.0
	for i in TIMUR.size():
		z += TIMUR[i][0] / 2
		gedung(TIMUR[i], Vector3(24, 0, z), -PI / 2, i + 13)
		z += TIMUR[i][0] / 2
	# Lampu klasik di tepi trotoar, lengan sejajar jalan.
	for lz in [-10.0, 0.0, 10.0, 23.0]:
		pasang(LAMPU, Vector3(13.55, 0.08, lz), PI / 2)
	for lz in [-5.0, 5.0, 15.0, 25.0]:
		pasang(LAMPU, Vector3(22.45, 0.08, lz), PI / 2)
	# Papan neon menjorok dari muka gedung, di atas kanopi etalase.
	for p in [[12.81, -7.5, -1, "HOTEL", GOLD], [12.81, 7.0, -1, "BAR", PINK], [23.19, -1.0, 1, "DANSA", PINK], [23.19, 15.5, 1, "RIALTO", MINT]]:
		pasang(PAPAN_NEON, Vector3(p[0], 5.6, p[1]), 0.0, {"sisi": p[2], "teks": p[3], "neon": p[4]})
	pasang(PAPAN_REKLAME, Vector3(26.2, 16.2, 4.0), -PI / 2, {"judul": "BRAGA 2077", "lebar": 5.0, "neon": MINT})
	# Motor parkir di sisi timur dan bangku di trotoar barat.
	for mz in [7.6, 9.2]:
		pasang(MOTOR, Vector3(21.35, 0, mz), PI / 2)
		solid(21.35, 0.6, mz, 0.55, 1.2, 1.7)
	var bangku = DETAIL.instantiate()
	add_child(bangku)
	for bz in [-5.0, 5.0, 26.0]:
		var geser := 0.28 if bz == 26.0 else 0.0 # Ruang lewat di depan etalase Rialto.
		bangku.piece(f, "benda", Vector3(13.45 + geser, 0.5, bz), Vector3(0.42, 0.07, 1.6), "6b4a32")
		bangku.piece(f, "benda", Vector3(13.25 + geser, 0.78, bz), Vector3(0.06, 0.5, 1.6), "6b4a32")
		for s in [-1, 1]:
			bangku.piece(f, "benda", Vector3(13.45 + geser, 0.27, bz + s * 0.7), Vector3(0.4, 0.46, 0.06), "1e332b")
		solid(13.4 + geser, 0.45, bz, 0.5, 0.9, 1.6)
	bangku.build()
	for m in bangku.get_children():
		m.visibility_range_end = 35.0
	pasang(PAGAR, Vector3(24, 0, 30), PI, {"panjang": 12, "tulisan": "PROYEK BRAGA 2077"})
	var uap_kopi := pasang(UAP_BRAGA, Vector3(12.46, 1.38, 6.0)) as GPUParticles3D
	uap_kopi.name = "UapKopi"
	uap_kopi.amount = 4
	pasang(UAP_BRAGA, Vector3(21.81, 0.02, -7.5)).name = "UapGotUtara"
	pasang(UAP_BRAGA, Vector3(14.19, 0.02, 22.9)).name = "UapGotSelatan"

func gedung(data: Array, pos: Vector3, yaw: float, nomor: int):
	var isi := {
		"lebar": data[0], "tinggi": data[1], "gaya": data[2], "nama": data[3], "tahun": data[4],
		"warna": data[5], "aksen": data[6], "neon": data[7], "toko": PackedStringArray(data[8]),
		"nomor_acak": nomor, "dalam": 3.0,
		"hidup": nomor == GEDUNG_HIDUP,
	}
	if nomor == 3:
		isi.merge({
			"hidup": true, "detail_toko": true, "ruang_toko": PackedInt32Array([11, 7]),
			"cahaya_toko": PackedStringArray(["ffc688", "e9d8c8"]),
			"neon_toko": PackedStringArray([GOLD, "8cd6fc"]),
			"poster_toko": PackedStringArray(["KOPI\nTUBRUK", "KAMAR\nTERSEDIA"]),
			"papan_loket": PackedStringArray(["", "RESEPSIONIS\n24 JAM"]),
			"jumlah_balkon": 1, "jumlah_ac": 1,
		}, true)
	pasang(GEDUNG, pos, yaw, isi)
