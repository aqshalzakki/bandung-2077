@tool
extends "res://bentuk.gd"
## Gedung art deco Jalan Braga: badan krem, lantai dasar berisi Etalase, pilaster
## tegak, jendela per lantai (sebagian menyala), mahkota bertingkat dengan nama
## gedung, dan strip neon di poros tengah. Asal node di tengah bawah muka gedung,
## muka ke z+, badan sedalam `dalam` ke z-.
##
## Gambar murah: badan dan mahkota = beberapa mesh Kit; jendela, pilaster, lis,
## dan props trotoar dikumpulkan ke satu DetailGang milik gedung ini (satu
## MultiMesh per jenis). LOD lewat visibility range: rincian fasad hilang di atas
## 40 m dan props di atas 30 m; badan, mahkota, jendela, dan neon selalu tampil.

const ETALASE = preload("res://komponen/Etalase.tscn")
const DETAIL = preload("res://komponen/DetailGang.tscn")
const BETON = preload("res://material/Beton.tres")
const LOGAM = preload("res://material/Logam.tres")
const JAUH_FASAD := 40.0
const JAUH_PROPS := 30.0

@export var lebar := 8.0
@export var tinggi := 13.0
@export var dalam := 3.0
@export var warna := "d8ccb0"
@export var aksen := "8a6a3c"
@export var neon := MINT
@export var nama := "GEDUNG"
@export var tahun := "1928"
## 0 menara tengah bertingkat, 1 garis mendatar (streamline), 2 dua menara samping.
@export_range(0, 2) var gaya := 0
@export var toko: PackedStringArray = ["TOKO"]
@export var nomor_acak := 1
@export_group("Hidup")
## Mode hidup: jendela dan etalase interior mapping, balkon, AC berkipas,
## dan neon berkedip.
@export var hidup := false
## 0 warung, 1 buku, 2 apotek, 3 roti, 4 kamar, 5 butik, 6 penukaran,
## 7 loket, 8 implan, 9 chip, 10 galeri, 11 kedai kopi, 12 bank.
@export var ruang_toko: PackedInt32Array = [3, 5]
## Warna cahaya kamar di jendela atas (dipilih acak per jendela).
@export var warna_jendela: PackedStringArray = ["ffd9a8", "ffe9c9", "bfe3ff", "ffb3c8", "c8ffd9", "ffc27a"]
@export_range(0.0, 1.0) var peluang_nyala := 0.62
@export var jumlah_balkon := 2
@export var jumlah_ac := 3

@export_group("Fasad Toko")
@export var detail_toko := false
@export var cahaya_toko: PackedStringArray
@export var neon_toko: PackedStringArray
@export var poster_toko: PackedStringArray
@export var papan_loket: PackedStringArray
@export_enum("Pot", "Peti", "Tempat sampah") var props_toko := 0
@export var posisi_pipa_kanan := false
## Geometri tambahan untuk gedung yang dilihat dari dekat di blok contoh.
@export var fasad_berelief := false

static var mat_jendela: ShaderMaterial
var jendela_hidup := []

func _ready():
	var d = DETAIL.instantiate()
	add_child(d)
	d.rng.seed = nomor_acak
	var f := Transform3D.IDENTITY
	var tua := Color(warna).darkened(0.18).to_html(false)
	var muda := Color(warna).lightened(0.12).to_html(false)
	var badan = box(0, tinggi / 2, -dalam / 2, lebar, tinggi, dalam, warna, 0, 0.02)
	badan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Lantai dasar: plin, etalase di antara pilaster, lis atas.
	if detail_toko:
		var plester := BETON.duplicate() as StandardMaterial3D
		plester.albedo_color = Color(warna).lightened(0.12)
		badan.material_override = plester
		var plin := box(0, 0.28, 0.06, lebar, 0.56, 0.12, aksen, 0.0, 0.015)
		plin.material_override = LOGAM
		plin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		d.piece(f, "dinding", Vector3(0, 0.25, 0.05), Vector3(lebar, 0.5, 0.1), "4a463f")
	var n: int = maxi(1, floori(lebar / 3.6))
	if detail_toko:
		n = maxi(1, toko.size())
	var slot := lebar / n
	for i in n + 1:
		d.piece(f, "dinding", Vector3(-lebar / 2 + i * slot, 2.1, 0.09), Vector3(0.42, 4.2, 0.18), tua)
	for i in n:
		var e = ETALASE.instantiate()
		e.lebar = slot - 0.55
		e.nama = toko[i % toko.size()] if not toko.is_empty() else "TOKO"
		e.jenis = (nomor_acak + i) % 4
		e.cahaya = ["d99a55", "cfa877", "e08f4a", "c9a36a"][(nomor_acak + i) % 4]
		e.kanopi = ["7a2f2f", "2f5a4a", "34406e", "6e5a2a"][(nomor_acak * 3 + i) % 4]
		e.position = Vector3(-lebar / 2 + (i + 0.5) * slot, 0, 0)
		if hidup:
			e.hidup = true
			e.ruang = ruang_toko[i % ruang_toko.size()] if ruang_toko.size() > 0 else 0
			e.acak = fposmod(nomor_acak * 0.37 + i * 0.29, 1.0)
			e.orang_lewat = i % 2 == 0
		if detail_toko:
			e.neon = neon_toko[i] if i < neon_toko.size() else neon
			e.neon_berkedip = i == 0
			e.papan_loket = papan_loket[i] if i < papan_loket.size() else ""
			if i < cahaya_toko.size():
				e.cahaya = cahaya_toko[i]
		e.pintu_kaca = fasad_berelief
		add_child(e)
	d.piece(f, "dinding", Vector3(0, 4.35, 0.14), Vector3(lebar + 0.1, 0.3, 0.28), aksen)
	# Lantai atas.
	var atas := tinggi - 1.2
	var lantai: int = maxi(1, floori((atas - 4.7) / 3.2))
	var teluk: int = maxi(2, roundi(lebar / 2.2))
	var tb := lebar / teluk
	for l in lantai:
		var y := 4.7 + l * 3.2 + 1.55
		for b in teluk:
			var x := -lebar / 2 + (b + 0.5) * tb
			if hidup:
				jendela_hidup.append([Transform3D(Basis.from_scale(Vector3(tb * 0.56, 1.8, 0.06)), Vector3(x, y, 0.03)), l, b])
			var acak: float = d.rng.randf()
			if hidup:
				pass
			elif acak < 0.38:
				d.piece(f, "jendela", Vector3(x, y, 0.03), Vector3(tb * 0.56, 1.8, 0.06), "ffcf8a" if acak > 0.08 else "9fd8ff")
			else:
				d.piece(f, "dinding", Vector3(x, y, 0.03), Vector3(tb * 0.56, 1.8, 0.06), "1a2030")
			d.piece(f, "dinding", Vector3(x, y - 1.02, 0.07), Vector3(tb * 0.66, 0.12, 0.14), aksen)
			d.piece(f, "dinding", Vector3(x, y + 1.08, 0.05), Vector3(tb * 0.4, 0.22, 0.1), muda)
		if gaya == 1:
			d.piece(f, "dinding", Vector3(0, 4.7 + l * 3.2 + 0.1, 0.1), Vector3(lebar, 0.14, 0.2), muda)
	for b in teluk + 1:
		var x := -lebar / 2 + b * tb
		var naik := 0.9 if gaya == 0 and absf(x) < tb * 0.6 else 0.0
		d.piece(f, "dinding", Vector3(x, (4.5 + atas + naik) / 2, 0.12), Vector3(0.28, atas - 4.5 + naik, 0.24), muda)
	d.piece(f, "dinding", Vector3(0, tinggi - 0.6, 0.06), Vector3(lebar, 1.2, 0.12), muda)
	d.piece(f, "dinding", Vector3(0, tinggi - 1.25, 0.12), Vector3(lebar + 0.06, 0.14, 0.24), aksen)
	# Mahkota (siluet, selalu tampil) dan nama gedung.
	if gaya == 2:
		for s in [-1, 1]:
			box(s * (lebar / 2 - 0.9), tinggi + 1.0, -0.6, 1.6, 2.0, 1.4, warna, 0, 0.02)
			box(s * (lebar / 2 - 0.9), tinggi + 2.25, -0.6, 1.0, 0.5, 1.0, muda, 0, 0.02)
		box(0, tinggi + 0.35, -0.3, lebar - 3.6, 0.7, 0.8, muda, 0, 0.02)
	else:
		box(0, tinggi + 0.5, -0.6, lebar * 0.5, 1.0, 1.4, warna, 0, 0.02)
		box(0, tinggi + 1.3, -0.6, lebar * 0.32, 0.6, 1.1, muda, 0, 0.02)
		box(0, tinggi + 1.85, -0.6, lebar * 0.16, 0.5, 0.8, warna, 0, 0.02)
		if gaya == 0:
			pill(0, tinggi + 2.8, -0.6, 0.04, 1.6, STEEL)
	var font_mahkota: Font = FONT_PAPAN if gaya == 1 else FONT_HERITAGE
	var em_nama := minf(0.36, (lebar * 0.46) / maxf(1.0, nama.length() * 0.56))
	huruf_timbul(0, tinggi + 0.5, 0.125, nama, em_nama, "2c251d", font_mahkota, 0.055, 0.0, 0.72, 0.30)
	var plakat := huruf_timbul(0, tinggi - 0.6, 0.135, tahun, 0.28, "3a2d1c", FONT_HERITAGE, 0.036, 0.0, 0.75, 0.28)
	plakat.visibility_range_end = JAUH_FASAD
	if fasad_berelief:
		plakat.position = Vector3(0, tinggi - 0.73, 0.535)
	# Strip neon di poros tengah (cyberpunk di atas art deco).
	var strip
	if gaya != 1:
		strip = box(0, (4.6 + atas) / 2, 0.26, 0.06, atas - 4.6, 0.04, neon, 2.4)
	else:
		strip = box(0, tinggi - 1.4, 0.26, lebar * 0.8, 0.05, 0.04, neon, 2.4)
	if fasad_berelief and gaya != 1:
		strip.position.z = 0.55
	if hidup:
		var kedip := ShaderMaterial.new()
		kedip.shader = preload("res://material/neon_kedip.gdshader")
		kedip.set_shader_parameter("warna", Color(neon))
		kedip.set_shader_parameter("fase", nomor_acak * 0.37)
		strip.material_override = kedip
		hidupkan(d, f, lantai, teluk, tb)
	# Props trotoar menempel di muka gedung, di depan pilaster (bukan di depan etalase).
	if detail_toko:
		bangun_detail_toko(d, f, n, slot)
	else:
		for i in range(1, n):
			if d.rng.randf() < 0.6:
				[d.bin, d.pots][d.rng.randi() % 2].call(f, -lebar / 2 + i * slot)
				solid(-lebar / 2 + i * slot, 0.45, 0.3, 0.9, 0.9, 0.5)
	if fasad_berelief:
		bangun_relief(d, f, lantai, teluk, tb, muda, tua)
	d.build()
	for m in d.get_children():
		if m is MultiMeshInstance3D:
			match m.name:
				"Jendela", "Genteng":
					pass
				"Dinding":
					m.visibility_range_end = JAUH_FASAD
				_:
					m.visibility_range_end = JAUH_PROPS
			m.visibility_range_end_margin = 2.0

func bangun_relief(d, f: Transform3D, lantai: int, teluk: int, tb: float, muda: String, tua: String) -> void:
	var maju := 0.32 if gaya == 1 else 0.40
	for l in lantai:
		var y := 6.25 + l * 3.2
		# Jendela asli tetap di bidang belakang. Pita dan jamb membentuk ceruk.
		for b in teluk + 1:
			var x := -lebar * 0.5 + b * tb
			var lebar_jamb := tb * 0.34
			if b == 0 or b == teluk:
				lebar_jamb *= 0.5
				x -= signf(x) * lebar_jamb * 0.5
			d.piece(f, "dinding", Vector3(x, y, maju * 0.42), Vector3(lebar_jamb, 2.04, maju * 1.16), warna)
		d.piece(f, "dinding", Vector3(0, y + 1.10, maju * 0.45), Vector3(lebar - 0.05, 0.24, maju * 1.35), muda)
		d.piece(f, "dinding", Vector3(0, y - 1.06, maju * 0.41), Vector3(lebar - 0.05, 0.19, maju * 1.35), tua)
		if gaya == 1:
			d.piece(f, "dinding", Vector3(0, y + 1.26, maju * 0.35), Vector3(lebar - 0.05, 0.065, maju * 1.22), aksen)
	for sisi: float in [-1.0, 1.0]:
		var x := sisi * (lebar * 0.5 - 0.33)
		# Tabung pipih menyatu dengan ujung jamb dan membulatkan sudut luar.
		d.piece(f, "tabung", Vector3(x, (tinggi + 4.25) * 0.5, 0.13),
			Vector3(0.64, tinggi - 4.25, 0.86 if gaya == 1 else 0.67), muda)
		for y in [4.26, 4.42, tinggi - 0.46, tinggi - 0.24]:
			d.piece(f, "tabung", Vector3(x, y, 0.13), Vector3(0.66, 0.13, 0.94), tua)
	for i in 3:
		d.piece(f, "dinding", Vector3(0, tinggi - 0.50 + i * 0.19, 0.22),
			Vector3(lebar - 0.07, 0.16, 0.56 - i * 0.12), muda if i != 1 else aksen)

	# Dua bidang atap genteng di belakang mahkota, dengan bubungan dan deret genteng.
	var z_atap := -dalam * 0.62
	var paruh := dalam * 0.39
	var naik := 1.14 if gaya == 1 else 0.92
	var panjang_miring := Vector2(paruh, naik).length()
	var atap := Vector3(0, tinggi + naik * 0.5, z_atap)
	d.piece(f, "genteng", atap, Vector3(paruh * 2.0, naik, lebar * 0.95), "a95738", Vector3(0, PI * 0.5, 0))
	for sisi: float in [-1.0, 1.0]:
		var p := atap + Vector3(0, 0.045, sisi * paruh * 0.5)
		var sudut := Vector3(sisi * atan2(naik, paruh), 0, 0)
		var bidang := Basis.from_euler(sudut)
		d.piece(f, "dinding", p, Vector3(lebar * 0.98, 0.11, panjang_miring), "a95738", sudut)
		for susun in 4:
			var geser := panjang_miring * (float(susun) / 4.0 - 0.375)
			d.piece(f, "dinding", p + bidang * Vector3(0, 0.075, geser),
				Vector3(lebar * 0.98, 0.05, 0.065), "c07450", sudut)
	d.link(f, "tabung", Vector3(-lebar * 0.49, tinggi + naik + 0.09, z_atap),
		Vector3(lebar * 0.49, tinggi + naik + 0.09, z_atap), 0.14, "c07450")
	var kaki := Vector3(lebar * 0.34, tinggi + naik, z_atap)
	var puncak := kaki + Vector3.UP * (1.62 if gaya == 0 else 1.18)
	d.link(f, "tabung", kaki, puncak, 0.065, STEEL)
	for turun: float in [0.22, 0.48]:
		var palang := puncak - Vector3.UP * turun
		d.link(f, "tabung", palang - Vector3.RIGHT * 0.38, palang + Vector3.RIGHT * 0.38, 0.045, STEEL)

func bangun_detail_toko(d, f: Transform3D, jumlah: int, slot: float) -> void:
	var sisi := 1.0 if posisi_pipa_kanan else -1.0
	var x := sisi * (lebar * 0.5 - 0.26)
	d.meter(f.translated(Vector3(x + 2.2, 0.0, 0.17)))
	d.link(f, "tabung", Vector3(x, 0.21, 0.27), Vector3(x, 5.72, 0.27), 0.09, "765947")
	for y in [0.54, 2.7, 4.12, 5.38]:
		d.link(f, "tabung", Vector3(x, y - 0.035, 0.27), Vector3(x, y + 0.035, 0.27), 0.13, "3c3d47")

	var ujung := lebar * 0.5 - 0.22
	for baris in 2:
		var y := 4.7 + baris * 0.25
		var asal := Vector3(-ujung, y, 0.39)
		var tujuan := Vector3(ujung, y, 0.39)
		for seg in 8:
			var t := (seg + 1) / 8.0
			var titik := Vector3(-ujung + 2.0 * ujung * t, y - sin(t * PI) * (0.22 + baris * 0.08), 0.39)
			d.link(f, "tabung", asal, titik, 0.026, "24222b")
			asal = titik
		d.piece(f, "dinding", tujuan, Vector3(0.16, 0.13, 0.18), "413c3e")
		d.piece(f, "dinding", Vector3(-ujung, y, 0.39), Vector3(0.16, 0.13, 0.18), "413c3e")

	for i in mini(jumlah, poster_toko.size()):
		var px := -lebar * 0.5 + (i + 0.16) * slot
		var hue := neon_toko[i] if i < neon_toko.size() else neon
		d.piece(f, "poster", Vector3(px, 0.92, 0.44), Vector3(0.38, 0.55, 1.0),
			hue, Vector3.ZERO, Color(0.0, i * 0.31, 0.38, 0.0))
		var label := words(px, 1.12, 0.443, poster_toko[i], 0.054, INK, FONT_POSTER)
		label.shaded = true
		label.visibility_range_end = 18.0

	# Props di ujung fasad, menyisakan ruang lewat di sisi luar trotoar.
	var px := -sisi * (lebar * 0.5 - 0.68)
	[d.pots, d.crates, d.bin][props_toko].call(f.translated(Vector3(0, 0.08, -0.02)), px)
	solid(px, 0.5, 0.24, 1.0, 0.84, 0.44)

const AC_KIPAS = preload("res://komponen/AcKipas.tscn")

func hidupkan(d, f: Transform3D, lantai: int, teluk: int, tb: float):
	var r := RandomNumberGenerator.new()
	r.seed = nomor_acak * 7919
	# Jendela atas: ruang acak, warna cahaya acak, sebagian gelap, sebagian ada orang lewat.
	if mat_jendela == null:
		mat_jendela = ShaderMaterial.new()
		mat_jendela.shader = preload("res://material/interior.gdshader")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = BoxMesh.new()
	mm.instance_count = jendela_hidup.size()
	for i in jendela_hidup.size():
		var nyala := r.randf() < peluang_nyala
		var jenis := 4 if r.randf() < 0.45 else r.randi_range(0, 5)
		mm.set_instance_transform(i, jendela_hidup[i][0])
		mm.set_instance_color(i, Color(warna_jendela[r.randi() % warna_jendela.size()]))
		mm.set_instance_custom_data(i, Color(jenis, r.randf(), 1.0 if nyala else 0.0, 1.0 if nyala and r.randf() < 0.3 else 0.0))
	var kaca := MultiMeshInstance3D.new()
	kaca.name = "JendelaHidup"
	kaca.multimesh = mm
	kaca.material_override = mat_jendela
	kaca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(kaca)
	# Balkon di beberapa jendela: lantai, pagar, pot tanaman, jemuran.
	var dipakai := {}
	for n in jumlah_balkon:
		var l := r.randi_range(0, lantai - 1)
		var b := r.randi_range(0, teluk - 1)
		if dipakai.has(Vector2i(l, b)):
			continue
		dipakai[Vector2i(l, b)] = true
		var x := -lebar / 2 + (b + 0.5) * tb
		var y := 4.7 + l * 3.2 + 0.6
		var w := tb * 0.85
		d.piece(f, "benda", Vector3(x, y, 0.38), Vector3(w, 0.12, 0.7), aksen)
		if fasad_berelief:
			d.piece(f, "dinding", Vector3(x, y - 0.10, 0.35), Vector3(w * 0.94, 0.15, 0.62), warna)
			for sisi: float in [-1.0, 1.0]:
				var p := Vector3(x + sisi * w * 0.31, y - 0.18, 0.48)
				d.link(f, "dinding", p - Vector3(0, 0.27, 0.37), p, 0.15, aksen)
				d.piece(f, "dinding", Vector3(x + sisi * w * 0.49, y + 0.9, 0.42),
					Vector3(0.04, 0.04, 0.56), "2a2f36")
		d.piece(f, "dinding", Vector3(x, y + 0.9, 0.7), Vector3(w, 0.04, 0.04), "2a2f36")
		var tiang := int(w / 0.18)
		for k in tiang + 1:
			d.piece(f, "dinding", Vector3(x - w / 2 + k * w / tiang, y + 0.48, 0.7), Vector3(0.025, 0.84, 0.025), "2a2f36")
		for k in 3:
			var px := x - w / 2 + 0.2 + k * 0.22
			d.piece(f, "pot", Vector3(px, y + 0.16, 0.5), Vector3(0.18, 0.2, 0.18), ["8a4a2c", "6b6f73", "3c5a7a"][r.randi() % 3])
			d.piece(f, "bola", Vector3(px, y + 0.38, 0.5), Vector3(0.26, 0.3, 0.26), ["2f6b3a", "3d7d2f", "2a5a44"][r.randi() % 3])
		# Jemuran: dua tiang, tali, dan pakaian tergantung.
		var kiri := x + 0.05
		var kanan := x + w / 2 - 0.08
		for px in [kiri, kanan]:
			d.link(f, "tabung", Vector3(px, y + 0.06, 0.62), Vector3(px, y + 1.45, 0.62), 0.025, "3a3f47")
		d.link(f, "tabung", Vector3(kiri, y + 1.42, 0.62), Vector3(kanan, y + 1.42, 0.62), 0.008, "d9d4c8")
		for k in int((kanan - kiri) / 0.3):
			var tinggi_kain := r.randf_range(0.3, 0.55)
			d.piece(f, "dinding", Vector3(kiri + 0.17 + k * 0.3, y + 1.42 - tinggi_kain / 2, 0.62), Vector3(0.24, tinggi_kain, 0.012),
				["e8433a", "f2f2ea", "3a7be8", "f2c230", "2fb36a", "e86ab2"][r.randi() % 6], Vector3(0, r.randf_range(-0.2, 0.2), 0))
	# AC dengan kipas berputar di bidang dinding antar lantai.
	for n in jumlah_ac:
		var ac = AC_KIPAS.instantiate()
		var l := r.randi_range(0, maxi(0, lantai - 2))
		ac.position = Vector3(-lebar / 2 + (r.randi_range(0, teluk - 1) + 0.5) * tb + r.randf_range(-0.3, 0.3), 4.7 + l * 3.2 + 3.15, 0.0)
		ac.putaran = r.randf_range(7.0, 12.0)
		add_child(ac)
