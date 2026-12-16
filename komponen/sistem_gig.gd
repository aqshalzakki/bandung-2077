extends Node3D
## Pengelola Kontrak Gig, Terminal Fixer di Gang Braga, dan Mekanik Ekstraksi Bandung 2077.

signal status_gig_berubah()

const MUSUH := preload("res://komponen/musuh_cyber.gd")
const PENJAGA := preload("res://komponen/penjaga_neon.gd")
const JALUR_SENYAP := preload("res://komponen/jalur_senyap_neon.gd")
const LOOT_DUNIA := preload("res://komponen/loot_dunia.gd")
const SFX_EKSTRAKSI := preload("res://assets/audio/senjata/loot_epik.ogg")

const POS_FIXER := Vector3(-1.38, 0.0, 11.5)
const POS_EKSTRAKSI := Vector3(0.0, 0.0, 10.5)
const ID_NEON := "gig_data_neon"
const POS_DATA := Vector3(22.65, 0.08, 3.5)

const DAFTAR_GIG := [
	{
		"id": ID_NEON,
		"judul": "DATA DI BALIK NEON",
		"lokasi": "Terminal servis trotoar timur Braga",
		"hadiah": 400,
		"pusat": POS_DATA,
		"deskripsi": "Raka: Ambil bukti sadap dari terminal servis. Rute senyap: simpang utara → trotoar timur. Tahan Ctrl/LB di balik kotak utilitas, lalu laporkan padaku.",
		"skuad": [
			{"tipe": 0, "pos": Vector3(19.5, 0.05, -1.0)},
			{"tipe": 0, "pos": Vector3(18.0, 0.05, 10.0)},
		],
	},
	{
		"id": "gig_braga_utara",
		"judul": "SAPU BRAGA UTARA",
		"lokasi": "Jalan Braga Utara",
		"hadiah": 350,
		"pusat": Vector3(18.0, 0.05, -7.5),
		"deskripsi": "Geng Sinyal Malam memblokir ujung utara Jalan Braga. Tumbangkan skuad beserta Komandan Elite mereka.",
		"skuad": [
			{"tipe": 0, "pos": Vector3(15.6, 0.05, -8.5), "elite": false},
			{"tipe": 0, "pos": Vector3(20.4, 0.05, -5.0), "elite": false},
			{"tipe": 1, "pos": Vector3(17.2, 0.05, -10.5), "elite": false},
			{"tipe": 2, "pos": Vector3(18.2, 2.55, -6.5), "elite": false},
			{"tipe": 0, "pos": Vector3(18.0, 0.05, -3.2), "elite": true},
		],
	},
	{
		"id": "gig_braga_selatan",
		"judul": "PENYERGAPAN BRAGA SELATAN",
		"lokasi": "Jalan Braga Selatan",
		"hadiah": 500,
		"pusat": Vector3(18.0, 0.05, 16.0),
		"deskripsi": "Pasukan berat geng bersiaga di selatan Braga dekat belokan Gang Kedua. Hancurkan semua dan bawa pulang lootnya.",
		"skuad": [
			{"tipe": 0, "pos": Vector3(15.5, 0.05, 12.5), "elite": false},
			{"tipe": 0, "pos": Vector3(20.3, 0.05, 15.0), "elite": false},
			{"tipe": 1, "pos": Vector3(16.8, 0.05, 14.5), "elite": false},
			{"tipe": 1, "pos": Vector3(19.5, 0.05, 18.2), "elite": false},
			{"tipe": 2, "pos": Vector3(18.0, 2.60, 16.5), "elite": false},
			{"tipe": 1, "pos": Vector3(18.0, 0.05, 20.5), "elite": true},
		],
	},
	{
		"id": "gig_simpang_cikapundung",
		"judul": "BERSIHKAN SIMPANG CIKAPUNDUNG",
		"lokasi": "Simpang Cikapundung",
		"hadiah": 750,
		"pusat": Vector3(8.5, 0.05, -21.0),
		"deskripsi": "Komandan drone dan pasukan elit menguasai persimpangan utama. Hadiah besar untuk yang berhasil ekstraksi hidup-hidup.",
		"skuad": [
			{"tipe": 0, "pos": Vector3(4.0, 0.05, -20.5), "elite": false},
			{"tipe": 0, "pos": Vector3(12.5, 0.05, -20.0), "elite": false},
			{"tipe": 1, "pos": Vector3(7.5, 0.05, -18.5), "elite": false},
			{"tipe": 2, "pos": Vector3(6.5, 2.65, -22.5), "elite": false},
			{"tipe": 2, "pos": Vector3(11.5, 2.65, -22.0), "elite": false},
			{"tipe": 0, "pos": Vector3(9.0, 0.05, -23.5), "elite": true},
		],
	},
]

enum Fase { BEBAS, TEMPUR, EKSTRAKSI, AMBIL_DATA, LAPOR_DATA }

var fase: Fase = Fase.BEBAS
var gig_aktif: Dictionary = {}
var gig_selesai: Dictionary = {}
var musuh_gig: Array[Node3D] = []

var kurir: CharacterBody3D
var terminal_fixer: Node3D
var label_fixer: Label3D
var pilar_ekstraksi: MeshInstance3D
var sfx_ekstraksi: AudioStreamPlayer
var perangkat_data: Node3D
var prompt_data: Label3D
var jalur_senyap: Node3D

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group("sistem_gig")
	kurir = get_tree().current_scene.find_child("Kurir", true, false) as CharacterBody3D
	bangun_terminal_fixer()
	bangun_pilar_ekstraksi()
	sfx_ekstraksi = AudioStreamPlayer.new()
	sfx_ekstraksi.stream = SFX_EKSTRAKSI
	sfx_ekstraksi.volume_db = -3.0
	add_child(sfx_ekstraksi)
	_bangun_perangkat_data()
	jalur_senyap = JALUR_SENYAP.new()
	jalur_senyap.name = "JalurSenyapNeon"
	add_child(jalur_senyap)
	_pulihkan_checkpoint_neon.call_deferred()

func _bangun_perangkat_data() -> void:
	# Placeholder orisinal; dapat diganti dengan scene model di node ini.
	perangkat_data = Node3D.new()
	perangkat_data.name = "PerangkatDataNeon"
	perangkat_data.position = POS_DATA
	add_child(perangkat_data)
	var mesh := MeshInstance3D.new()
	var kotak := BoxMesh.new()
	kotak.size = Vector3(0.32, 1.2, 0.42)
	mesh.mesh = kotak
	mesh.position.y = 0.6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("166c73")
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	perangkat_data.add_child(mesh)
	prompt_data = Label3D.new()
	prompt_data.position.y = 1.65
	prompt_data.pixel_size = 0.003
	prompt_data.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	perangkat_data.add_child(prompt_data)
	perangkat_data.visible = false

func _simpan_neon() -> void:
	var rpg: Node = kurir.get("data_rpg") as Node
	if bool(rpg.get("auto_save")):
		rpg.call("simpan_progres")

func _pesan_neon(pesan: String) -> void:
	status_gig_berubah.emit()
	for h in get_tree().get_nodes_in_group("hud_cyber"):
		h.call("tampilkan_toast", pesan, Color("39E58C"), 4.0)

func _bisa_interaksi_neon(pos: Vector3, radius: float) -> bool:
	if kurir == null or bool(kurir.get("sedang_mengemudi")) or kurir.global_position.distance_to(pos) > radius:
		return false
	var q := PhysicsRayQueryParameters3D.create(kurir.global_position + Vector3.UP, pos + Vector3.UP, 1, [kurir.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func ambil_data() -> bool:
	if fase != Fase.AMBIL_DATA or not _bisa_interaksi_neon(POS_DATA, 1.8):
		return false
	fase = Fase.LAPOR_DATA
	_pesan_neon("DATA TERSALIN. Kembali dan serahkan bukti ke Kang Raka [E / Y].")
	return true

func interaksi_misi_tersedia() -> bool:
	if kurir == null or bool(kurir.get("sedang_mengemudi")):
		return false
	return _bisa_interaksi_neon(POS_FIXER, 2.6) or (fase in [Fase.AMBIL_DATA, Fase.LAPOR_DATA] and _bisa_interaksi_neon(POS_DATA, 1.8))

func laporkan_data() -> bool:
	if fase != Fase.LAPOR_DATA or not _bisa_interaksi_neon(POS_FIXER, 2.6):
		return false
	var rpg: Node = kurir.get("data_rpg") as Node
	# Tandai selesai sebelum sinyal/UI sehingga interaksi berulang tidak memberi hadiah lagi.
	fase = Fase.BEBAS
	gig_selesai[ID_NEON] = true
	gig_aktif = {}
	rpg.set("checkpoint_neon", {"status": "selesai"})
	rpg.set("kredit", int(rpg.get("kredit")) + 400)
	rpg.call("pindahkan_tas_ke_stash")
	_simpan_neon()
	_bersihkan_musuh_gig()
	jalur_senyap.call("atur_aktif", false)
	sfx_ekstraksi.play()
	_pesan_neon("GIG SELESAI // Data di Balik Neon. Kang Raka: Hatur nuhun. +400 KREDIT")
	return true

func _pulihkan_checkpoint_neon() -> void:
	var rpg: Node = kurir.get("data_rpg") as Node
	var cp: Dictionary = rpg.get("checkpoint_neon")
	if str(cp.get("status", "")) == "selesai":
		gig_selesai[ID_NEON] = true
	elif str(cp.get("status", "")) == "aktif":
		mulai_gig(ID_NEON)
		_pulihkan_ammo_neon(cp)

func _pulihkan_ammo_neon(cp: Dictionary) -> void:
	var sen: Dictionary = cp.get("senjata", {})
	if sen.is_empty():
		return
	var st: Node = kurir.get("sistem_tembak") as Node
	var aktif: Dictionary = st.get("senjata_aktif")
	# Pertahankan gear yang dipilih; pulihkan ammo hanya pada senjata checkpoint.
	if str(aktif.get("id", "")) == str(sen.get("id", "")):
		aktif["peluru"] = sen.get("peluru", 12)
		aktif["cadangan"] = sen.get("cadangan", 72)
		st.call("pasang_senjata", aktif)

func ulang_checkpoint_neon() -> void:
	if str(gig_aktif.get("id", "")) != ID_NEON:
		return
	var rpg: Node = kurir.get("data_rpg") as Node
	var cp: Dictionary = rpg.get("checkpoint_neon")
	fase = Fase.BEBAS
	mulai_gig(ID_NEON)
	_pulihkan_ammo_neon(cp)
	_pesan_neon("CHECKPOINT // Data hilang. Penjaga pulih; ambil ulang data di terminal.")

func bangun_terminal_fixer() -> void:
	terminal_fixer = Node3D.new()
	terminal_fixer.name = "TerminalFixer"
	terminal_fixer.position = POS_FIXER
	terminal_fixer.rotation.y = PI * 0.5
	add_child(terminal_fixer)

	var mat_bodi := StandardMaterial3D.new()
	mat_bodi.albedo_color = Color("18202c")
	mat_bodi.metallic = 0.72
	mat_bodi.roughness = 0.35

	var mat_layar := StandardMaterial3D.new()
	mat_layar.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_layar.albedo_color = Color("00e5ff")

	var mat_aksen := StandardMaterial3D.new()
	mat_aksen.albedo_color = Color("ffb800")
	mat_aksen.emission_enabled = true
	mat_aksen.emission = Color("ffb800")
	mat_aksen.emission_energy_multiplier = 2.6

	# Tiang & badan kiosk terminal
	var badan := MeshInstance3D.new()
	var mb := BoxMesh.new()
	mb.size = Vector3(0.62, 1.55, 0.34)
	badan.mesh = mb
	badan.material_override = mat_bodi
	badan.position.y = 0.78
	terminal_fixer.add_child(badan)

	# Layar hologram cyan
	var layar := MeshInstance3D.new()
	var ml := BoxMesh.new()
	ml.size = Vector3(0.50, 0.42, 0.04)
	layar.mesh = ml
	layar.material_override = mat_layar
	layar.position = Vector3(0.0, 1.18, 0.17)
	layar.rotation.x = -0.18
	terminal_fixer.add_child(layar)

	# Strip emas atas
	var strip := MeshInstance3D.new()
	var ms := BoxMesh.new()
	ms.size = Vector3(0.66, 0.06, 0.38)
	strip.mesh = ms
	strip.material_override = mat_aksen
	strip.position.y = 1.58
	terminal_fixer.add_child(strip)

	label_fixer = Label3D.new()
	label_fixer.text = "TERMINAL FIXER // KANG RAKA\n[E] KONTRAK GIG & TOKO"
	label_fixer.modulate = Color("00E5FF")
	label_fixer.outline_size = 6
	label_fixer.pixel_size = 0.0045
	label_fixer.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label_fixer.position = Vector3(0.0, 2.02, 0.0)
	terminal_fixer.add_child(label_fixer)

func bangun_pilar_ekstraksi() -> void:
	pilar_ekstraksi = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.65
	cm.bottom_radius = 0.85
	cm.height = 4.2
	cm.radial_segments = 14
	pilar_ekstraksi.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(0.18, 0.95, 0.58, 0.24)
	pilar_ekstraksi.material_override = mat
	pilar_ekstraksi.position = POS_EKSTRAKSI + Vector3(0.0, 2.1, 0.0)
	pilar_ekstraksi.visible = false
	pilar_ekstraksi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pilar_ekstraksi)

func mulai_gig(gig_id: String) -> bool:
	if fase != Fase.BEBAS or (gig_id == ID_NEON and bool(gig_selesai.get(ID_NEON, false))):
		return false
	var target_gig: Dictionary = {}
	for g in DAFTAR_GIG:
		if str(g["id"]) == gig_id:
			target_gig = g
			break
	if target_gig.is_empty():
		return false

	# Bersihkan musuh Gig sebelumnya dan matikan gelombang bebas sementara
	_bersihkan_musuh_gig()
	for z in get_tree().get_nodes_in_group("zona_konflik"):
		z.set("mode_infinite", false)
		for m_z in z.get("daftar_musuh"):
			if is_instance_valid(m_z):
				m_z.queue_free()
		(z.get("daftar_musuh") as Array).clear()

	gig_aktif = target_gig
	jalur_senyap.call("atur_aktif", gig_id == ID_NEON)
	fase = Fase.TEMPUR
	if gig_id == ID_NEON:
		fase = Fase.AMBIL_DATA
		var rpg: Node = kurir.get("data_rpg") as Node
		var st: Node = kurir.get("sistem_tembak") as Node
		if (rpg.get("checkpoint_neon") as Dictionary).is_empty():
			rpg.set("checkpoint_neon", {"status": "aktif", "senjata": (st.get("senjata_aktif") as Dictionary).duplicate(true)})
		_simpan_neon()
	var skuad: Array = gig_aktif["skuad"]
	for i in skuad.size():
		var f: Dictionary = skuad[i]
		var m := PENJAGA.new() if gig_id == ID_NEON else MUSUH.new()
		m.name = "MusuhGig_%s_%d" % [gig_id, i]
		m.tipe = int(f["tipe"])
		m.is_elite = bool(f.get("elite", false))
		add_child(m)
		m.global_position = f["pos"]
		if gig_id == ID_NEON:
			var z := -1.0 if i == 0 else 10.0
			m.set("rute_patroli", PackedVector3Array([Vector3(18.5, 0.05, z - 2.5), Vector3(18.5, 0.05, z + 2.5)]))
			m.get("visual").rotation.y = PI if i == 0 else 0.0
		m.tumbang.connect(_on_musuh_gig_tumbang)
		musuh_gig.append(m)

	status_gig_berubah.emit()
	for h in get_tree().get_nodes_in_group("hud_cyber"):
		if h.has_method("tampilkan_toast"):
			h.call("tampilkan_toast", "KONTRAK AKTIF: %s (%d MUSUH)" % [str(gig_aktif["judul"]), musuh_gig.size()], Color("FFD166"), 3.2)
	return true

func _bersihkan_musuh_gig() -> void:
	for m in musuh_gig:
		if is_instance_valid(m):
			m.queue_free()
	musuh_gig.clear()

func jumlah_musuh_gig() -> int:
	var n := 0
	for m in musuh_gig:
		if is_instance_valid(m) and bool(m.get("hidup")):
			n += 1
	return n

func _on_musuh_gig_tumbang(musuh: Node3D, pos: Vector3, tipe_m: int) -> void:
	var elite := bool(musuh.get("is_elite"))
	var rpg: Node = kurir.get("data_rpg") as Node if kurir != null else null
	if rpg != null and rpg.has_method("gulung_loot_musuh"):
		var jamin := elite or tipe_m == 2
		var daftar_loot: Array = rpg.call("gulung_loot_musuh", jamin)
		if elite:
			# Bos Elite selalu menjatuhkan minimal 1 gear Epik/Legendaris tambahan!
			var tier_bos := "LEGENDARIS" if randf() < 0.40 else "EPIK"
			var daftar_j := ["PISTOL", "SMG", "SHOTGUN"]
			daftar_loot.append(rpg.call("buat_senjata", tier_bos, daftar_j[randi() % daftar_j.size()]))
		for i in daftar_loot.size():
			var l := LOOT_DUNIA.new()
			add_child(l)
			var sudut := float(i) * (TAU / maxf(1.0, float(daftar_loot.size()))) + randf_range(-0.3, 0.3)
			var offset := Vector3(cos(sudut), 0.0, sin(sudut)) * (0.55 if i == 0 else 1.05)
			l.inisialisasi(daftar_loot[i], pos + offset, Vector3(cos(sudut), 0.0, sin(sudut)))

	if elite:
		for h in get_tree().get_nodes_in_group("hud_cyber"):
			if h.has_method("tampilkan_toast"):
				h.call("tampilkan_toast", "★ BOS ELITE TUMBANG! AMBIL LOOT EPIK/LEGENDARIS!", Color("FFB800"), 3.2)

	if fase == Fase.TEMPUR and jumlah_musuh_gig() == 0:
		fase = Fase.EKSTRAKSI
		status_gig_berubah.emit()
		for h in get_tree().get_nodes_in_group("hud_cyber"):
			if h.has_method("tampilkan_toast"):
				h.call("tampilkan_toast", "AREA BERSIH! PULANG KE GANG BRAGA UNTUK EKSTRAKSI", Color("39E58C"), 4.0)

func di_pos_aman_gang(pos: Vector3) -> bool:
	return absf(pos.x) < 3.4 and pos.z > 6.5 and pos.z < 15.2

func _unhandled_input(e: InputEvent) -> void:
	if kurir == null or bool(kurir.get("sedang_mengemudi")):
		return
	var tekan: bool = e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_E
	tekan = tekan or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_Y)
	if tekan and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if ambil_data():
			get_viewport().set_input_as_handled()
			return
		if kurir.global_position.distance_to(POS_FIXER) < 2.6:
			if laporkan_data():
				get_viewport().set_input_as_handled()
				return
			for h in get_tree().get_nodes_in_group("hud_cyber"):
				var fx := h.get("fixer_ui") as CanvasLayer
				if fx != null and fx.has_method("buka"):
					fx.call("buka")
					get_viewport().set_input_as_handled()
					return

func _process(_dt: float) -> void:
	if kurir == null or not is_instance_valid(kurir):
		kurir = get_tree().current_scene.find_child("Kurir", true, false) as CharacterBody3D
		return

	var rpg: Node = kurir.get("data_rpg") as Node
	if perangkat_data != null:
		perangkat_data.visible = fase == Fase.AMBIL_DATA
		prompt_data.text = "[Y / E] SALIN DATA" if kurir.global_position.distance_to(POS_DATA) < 1.8 else "ARSIP JARINGAN // BUKTI SADAP"
	var punya_tas := rpg != null and not (rpg.get("tas_misi") as Array).is_empty()
	var perlu_ekstrak := fase == Fase.EKSTRAKSI or punya_tas
	if pilar_ekstraksi != null:
		pilar_ekstraksi.visible = perlu_ekstrak

	if label_fixer != null:
		label_fixer.text = "[E / Y] SERAHKAN DATA // +400 KREDIT" if fase == Fase.LAPOR_DATA else "TERMINAL FIXER // KANG RAKA\n[E / Y] KONTRAK GIG & TOKO"
		var dekat := kurir.global_position.distance_to(POS_FIXER) < 4.5
		label_fixer.modulate = Color("FFD166") if dekat else Color("00E5FF")

	# Otomatis ekstraksi saat kembali masuk ke Pos Aman Gang Braga!
	if perlu_ekstrak and di_pos_aman_gang(kurir.global_position):
		lakukan_ekstraksi()

func lakukan_ekstraksi() -> void:
	var rpg: Node = kurir.get("data_rpg") as Node if kurir != null else null
	var jml_item := 0
	var hadiah := 0
	if rpg != null and rpg.has_method("pindahkan_tas_ke_stash"):
		jml_item = int(rpg.call("pindahkan_tas_ke_stash"))
	if fase == Fase.EKSTRAKSI and not gig_aktif.is_empty():
		hadiah = int(gig_aktif.get("hadiah", 300))
		gig_selesai[str(gig_aktif["id"])] = true
		if rpg != null:
			rpg.set("kredit", int(rpg.get("kredit")) + hadiah)
			if bool(rpg.get("auto_save")):
				rpg.call("simpan_progres")
		gig_aktif = {}
		fase = Fase.BEBAS
		status_gig_berubah.emit()
	if jml_item > 0 or hadiah > 0:
		if sfx_ekstraksi != null:
			sfx_ekstraksi.play()
		var pesan := "EKSTRAKSI BERHASIL!"
		if hadiah > 0:
			pesan += " +%d KREDIT" % hadiah
		if jml_item > 0:
			pesan += " · %d ITEM MASUK STASH" % jml_item
		for h in get_tree().get_nodes_in_group("hud_cyber"):
			if h.has_method("tampilkan_toast"):
				h.call("tampilkan_toast", pesan, Color("39E58C"), 4.2)

func info_misi() -> Dictionary:
	var pos_k := kurir.global_position if kurir != null else Vector3.ZERO
	if fase in [Fase.AMBIL_DATA, Fase.LAPOR_DATA]:
		var ambil := fase == Fase.AMBIL_DATA
		var tujuan := POS_DATA if ambil else POS_FIXER
		return {
			"aktif": true, "fase": "AMBIL DATA" if ambil else "LAPORKAN DATA",
			"judul": "DATA DI BALIK NEON",
			"detail": "Rute senyap: simpang utara → trotoar timur. Ctrl/LB di balik kotak utilitas; E/Y salin data." if ambil else "Kembali ke Kang Raka dan tekan E / Y untuk menyerahkan data (+400).",
			"target_pos": tujuan,
			"jarak": roundi(Vector2(tujuan.x - pos_k.x, tujuan.z - pos_k.z).length()),
			"warna": Color("FFD166") if ambil else Color("39E58C"),
		}
	if fase == Fase.TEMPUR and not gig_aktif.is_empty():
		var target: Vector3 = gig_aktif["pusat"]
		return {
			"aktif": true,
			"fase": "TEMPUR",
			"judul": str(gig_aktif["judul"]),
			"detail": "Tumbangkan skuad & Bos Elite (%d tersisa)" % jumlah_musuh_gig(),
			"target_pos": target,
			"jarak": roundi(Vector2(target.x - pos_k.x, target.z - pos_k.z).length()),
			"warna": Color("FFD166"),
		}
	elif fase == Fase.EKSTRAKSI:
		return {
			"aktif": true,
			"fase": "EKSTRAKSI",
			"judul": "EKSTRAKSI KE GANG BRAGA",
			"detail": "Pulang ke Pos Aman Gang Braga untuk mengamankan loot",
			"target_pos": POS_EKSTRAKSI,
			"jarak": roundi(Vector2(POS_EKSTRAKSI.x - pos_k.x, POS_EKSTRAKSI.z - pos_k.z).length()),
			"warna": Color("39E58C"),
		}
	var rpg: Node = kurir.get("data_rpg") as Node if kurir != null else null
	var jml_tas := (rpg.get("tas_misi") as Array).size() if rpg != null else 0
	if jml_tas > 0:
		return {
			"aktif": true,
			"fase": "EKSTRAKSI",
			"judul": "BAWA PULANG LOOT (%d ITEM)" % jml_tas,
			"detail": "Kembali ke Pos Aman Gang Braga agar tidak hangus",
			"target_pos": POS_EKSTRAKSI,
			"jarak": roundi(Vector2(POS_EKSTRAKSI.x - pos_k.x, POS_EKSTRAKSI.z - pos_k.z).length()),
			"warna": Color("39E58C"),
		}
	return {
		"aktif": false,
		"fase": "BEBAS",
		"judul": "TEMUI FIXER KANG RAKA",
		"detail": "Tekan E di Terminal Fixer Gang Braga untuk kontrak Gig",
		"target_pos": POS_FIXER,
		"jarak": roundi(Vector2(POS_FIXER.x - pos_k.x, POS_FIXER.z - pos_k.z).length()),
		"warna": Color("00E5FF"),
	}
