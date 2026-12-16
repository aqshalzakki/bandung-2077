extends CanvasLayer
## Menu Utama, Menu Pause, dan Pengaturan (Ukuran Teks, Kualitas, Darah, Hujan)
## dengan judul bergaya glitch halus serta navigasi keyboard + mouse.

const TEMA := preload("res://ui/tema_cyber.gd")
const PANEL := preload("res://ui/panel_chamfer.gd")
const TOMBOL := preload("res://ui/tombol_cyber.gd")

enum ModeMenu { TUTUP, UTAMA, PAUSE, PENGATURAN, KREDIT }

var mode := ModeMenu.TUTUP
var asal_pengaturan := ModeMenu.UTAMA
var asal_kredit := ModeMenu.UTAMA
var tema: Theme
var latar: ColorRect
var pembungkus: CenterContainer

var panel_utama: MarginContainer
var panel_pause: MarginContainer
var panel_pengaturan: MarginContainer
var panel_kredit: MarginContainer

var tombol_mulai: Button
var tombol_lanjutkan: Button
var tombol_kembali: Button
var tombol_kembali_kredit: Button

var grup_skala: Array[Button] = []
var grup_kualitas: Array[Button] = []
var grup_darah: Array[Button] = []
var grup_hujan: Array[Button] = []
var grup_karakter_utama: Array[Button] = []
var grup_karakter_set: Array[Button] = []

var judul_utama: Array[Label] = []
var judul_pause: Array[Label] = []
var waktu_glitch := 0.0
var sisa_glitch := 0.0

var hud_cyber: CanvasLayer
var minimap_hud: CanvasLayer
var kualitas: Node
var cuaca: Node
var kurir: CharacterBody3D

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("menu_cyber")

	hud_cyber = get_node_or_null("../HudCyber") as CanvasLayer
	minimap_hud = get_node_or_null("../MinimapHUD") as CanvasLayer
	kualitas = get_node_or_null("../Kualitas")
	cuaca = get_node_or_null("../Cuaca")
	kurir = get_node_or_null("../MC") as CharacterBody3D

	tema = TEMA.dapatkan_tema()
	var root_ctrl := Control.new()
	root_ctrl.name = "RootMenuCyber"
	root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.theme = tema
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_ctrl)

	latar = ColorRect.new()
	latar.name = "LatarGelap"
	latar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	latar.color = Color(0.02, 0.035, 0.07, 0.56)
	latar.mouse_filter = Control.MOUSE_FILTER_STOP
	root_ctrl.add_child(latar)

	pembungkus = CenterContainer.new()
	pembungkus.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pembungkus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(pembungkus)

	bangun_menu_utama()
	bangun_menu_pause()
	bangun_pengaturan()
	bangun_kredit()

	var tanpa_menu := get_tree().get_script() != null or "--tanpa-menu" in OS.get_cmdline_user_args()
	if tanpa_menu:
		visible = false
		mode = ModeMenu.TUTUP
		get_tree().paused = false
	else:
		buka_menu_utama.call_deferred()

func buat_judul_glitch(induk: Control, teks: String) -> Array[Label]:
	var box := Control.new()
	box.custom_minimum_size = Vector2(390, 56)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	induk.add_child(box)

	var hasil: Array[Label] = []
	for item in [
		[Color(TEMA.CYAN.r, TEMA.CYAN.g, TEMA.CYAN.b, 0.55), Vector2(-1.0, 0.0)],
		[Color(TEMA.MAGENTA.r, TEMA.MAGENTA.g, TEMA.MAGENTA.b, 0.55), Vector2(1.0, 0.0)],
		[TEMA.TEKS, Vector2.ZERO],
	]:
		var lbl := Label.new()
		lbl.theme_type_variation = &"JudulMenu"
		lbl.text = teks
		lbl.add_theme_color_override("font_color", item[0])
		lbl.position = item[1]
		lbl.size = Vector2(390, 56)
		box.add_child(lbl)
		hasil.append(lbl)
	return hasil

func bangun_menu_utama() -> void:
	panel_utama = PANEL.new()
	panel_utama.name = "PanelMenuUtama"
	panel_utama.potong = 16.0
	panel_utama.tebal_tepi = 1.5
	panel_utama.aksen_kiri = true
	panel_utama.warna_tepi = TEMA.CYAN
	panel_utama.mouse_filter = Control.MOUSE_FILTER_STOP
	panel_utama.aturlah_margin(30, 30, 24, 26)
	pembungkus.add_child(panel_utama)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel_utama.add_child(vbox)

	var sub := Label.new()
	sub.theme_type_variation = &"DataKecil"
	sub.add_theme_color_override("font_color", TEMA.CYAN)
	sub.text = "KOTA KEMBANG // SEKTOR BRAGA"
	vbox.add_child(sub)

	judul_utama = buat_judul_glitch(vbox, "BANDUNG 2077")

	var garis := ColorRect.new()
	garis.color = Color(TEMA.CYAN, 0.45)
	garis.custom_minimum_size = Vector2(0, 1)
	vbox.add_child(garis)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	vbox.add_child(spacer)

	grup_karakter_utama = tambah_baris_pilihan(vbox, "KARAKTER", ["Female", "Male"], func(idx: int):
		if kualitas != null and kualitas.has_method("atur_karakter"):
			kualitas.call("atur_karakter", idx)
		segarkan_pengaturan()
	)
	for b_kar: Button in grup_karakter_utama:
		b_kar.custom_minimum_size = Vector2(104, 34)

	tombol_mulai = TOMBOL.new("▸  MULAI")
	tombol_mulai.custom_minimum_size = Vector2(280, 42)
	tombol_mulai.pressed.connect(tutup_menu)
	vbox.add_child(tombol_mulai)

	var t_set := TOMBOL.new("▸  PENGATURAN")
	t_set.custom_minimum_size = Vector2(280, 42)
	t_set.pressed.connect(func(): buka_pengaturan(ModeMenu.UTAMA))
	vbox.add_child(t_set)

	var t_kredit := TOMBOL.new("▸  KREDIT & LISENSI")
	t_kredit.custom_minimum_size = Vector2(280, 42)
	t_kredit.pressed.connect(func(): buka_kredit(ModeMenu.UTAMA))
	vbox.add_child(t_kredit)

	var t_keluar := TOMBOL.new("▸  KELUAR")
	t_keluar.aksen = TEMA.MAGENTA
	t_keluar.custom_minimum_size = Vector2(280, 42)
	t_keluar.pressed.connect(func(): get_tree().quit())
	vbox.add_child(t_keluar)

	kaitkan_vertikal([tombol_mulai, t_set, t_kredit, t_keluar])

	var kaki := Label.new()
	kaki.theme_type_variation = &"DataKecil"
	kaki.add_theme_color_override("font_color", TEMA.TEKS_REDUP)
	kaki.text = "↑↓ PILIH  ·  ENTER KONFIRMASI  ·  F1 PETUNJUK"
	vbox.add_child(kaki)

func bangun_menu_pause() -> void:
	panel_pause = PANEL.new()
	panel_pause.name = "PanelMenuPause"
	panel_pause.potong = 16.0
	panel_pause.tebal_tepi = 1.5
	panel_pause.aksen_kiri = true
	panel_pause.warna_tepi = TEMA.CYAN
	panel_pause.mouse_filter = Control.MOUSE_FILTER_STOP
	panel_pause.aturlah_margin(30, 30, 24, 26)
	panel_pause.visible = false
	pembungkus.add_child(panel_pause)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel_pause.add_child(vbox)

	var sub := Label.new()
	sub.theme_type_variation = &"DataKecil"
	sub.add_theme_color_override("font_color", TEMA.KUNING)
	sub.text = "SISTEM DIJEDA // ESC LANJUT"
	vbox.add_child(sub)

	judul_pause = buat_judul_glitch(vbox, "JEDA // 2077")

	var garis := ColorRect.new()
	garis.color = Color(TEMA.CYAN, 0.45)
	garis.custom_minimum_size = Vector2(0, 1)
	vbox.add_child(garis)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	vbox.add_child(spacer)

	tombol_lanjutkan = TOMBOL.new("▸  LANJUTKAN")
	tombol_lanjutkan.custom_minimum_size = Vector2(280, 42)
	tombol_lanjutkan.pressed.connect(tutup_menu)
	vbox.add_child(tombol_lanjutkan)

	var t_set := TOMBOL.new("▸  PENGATURAN")
	t_set.custom_minimum_size = Vector2(280, 42)
	t_set.pressed.connect(func(): buka_pengaturan(ModeMenu.PAUSE))
	vbox.add_child(t_set)

	var t_kredit := TOMBOL.new("▸  KREDIT & LISENSI")
	t_kredit.custom_minimum_size = Vector2(280, 42)
	t_kredit.pressed.connect(func(): buka_kredit(ModeMenu.PAUSE))
	vbox.add_child(t_kredit)

	var t_utama := TOMBOL.new("▸  MENU UTAMA")
	t_utama.aksen = TEMA.KUNING
	t_utama.custom_minimum_size = Vector2(280, 42)
	t_utama.pressed.connect(buka_menu_utama)
	vbox.add_child(t_utama)

	var t_keluar := TOMBOL.new("▸  KELUAR")
	t_keluar.aksen = TEMA.MAGENTA
	t_keluar.custom_minimum_size = Vector2(280, 42)
	t_keluar.pressed.connect(func(): get_tree().quit())
	vbox.add_child(t_keluar)

	kaitkan_vertikal([tombol_lanjutkan, t_set, t_kredit, t_utama, t_keluar])

func bangun_pengaturan() -> void:
	panel_pengaturan = PANEL.new()
	panel_pengaturan.name = "PanelPengaturan"
	panel_pengaturan.potong = 16.0
	panel_pengaturan.tebal_tepi = 1.5
	panel_pengaturan.aksen_kiri = true
	panel_pengaturan.warna_tepi = TEMA.CYAN
	panel_pengaturan.mouse_filter = Control.MOUSE_FILTER_STOP
	panel_pengaturan.aturlah_margin(28, 28, 22, 22)
	panel_pengaturan.visible = false
	pembungkus.add_child(panel_pengaturan)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 11)
	panel_pengaturan.add_child(vbox)

	var jdl := Label.new()
	jdl.theme_type_variation = &"JudulCyber"
	jdl.add_theme_color_override("font_color", TEMA.CYAN)
	jdl.text = "PENGATURAN SISTEM"
	vbox.add_child(jdl)

	var garis := ColorRect.new()
	garis.color = Color(TEMA.CYAN, 0.45)
	garis.custom_minimum_size = Vector2(0, 1)
	vbox.add_child(garis)

	grup_skala = tambah_baris_pilihan(vbox, "UKURAN TEKS", ["Kecil", "Sedang", "Besar"], func(idx: int):
		if kualitas != null and kualitas.has_method("atur_skala_teks"):
			kualitas.call("atur_skala_teks", idx)
		segarkan_pengaturan()
	)
	grup_kualitas = tambah_baris_pilihan(vbox, "GRAFIK", ["Rendah", "Sedang", "Tinggi"], func(idx: int):
		if kualitas != null and kualitas.has_method("terapkan"):
			kualitas.call("terapkan", idx)
		segarkan_pengaturan()
	)
	grup_darah = tambah_baris_pilihan(vbox, "EFEK DARAH", ["Aktif", "Mati"], func(idx: int):
		if kualitas != null and kualitas.has_method("atur_darah"):
			kualitas.call("atur_darah", idx == 0)
		segarkan_pengaturan()
	)
	grup_hujan = tambah_baris_pilihan(vbox, "CUACA HUJAN", ["Nyala", "Mati"], func(idx: int):
		if cuaca != null and cuaca.has_method("atur_hujan"):
			cuaca.call("atur_hujan", idx == 0)
		segarkan_pengaturan()
	)
	grup_karakter_set = tambah_baris_pilihan(vbox, "KARAKTER", ["Female", "Male"], func(idx: int):
		if kualitas != null and kualitas.has_method("atur_karakter"):
			kualitas.call("atur_karakter", idx)
		segarkan_pengaturan()
	)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 4)
	vbox.add_child(spacer)

	tombol_kembali = TOMBOL.new("◂  KEMBALI")
	tombol_kembali.custom_minimum_size = Vector2(180, 38)
	tombol_kembali.pressed.connect(kembali_dari_pengaturan)
	vbox.add_child(tombol_kembali)

	var baris_grup: Array = [grup_skala, grup_kualitas, grup_darah, grup_hujan, grup_karakter_set]
	for b_idx in baris_grup.size():
		var baris_ini: Array = baris_grup[b_idx]
		var baris_atas: Array = baris_grup[b_idx - 1] if b_idx > 0 else [tombol_kembali]
		var baris_bawah: Array = baris_grup[b_idx + 1] if b_idx < baris_grup.size() - 1 else [tombol_kembali]
		for t: Control in baris_ini:
			t.focus_neighbor_top = (baris_atas[0] as Control).get_path()
			t.focus_neighbor_bottom = (baris_bawah[0] as Control).get_path()
	tombol_kembali.focus_neighbor_top = (grup_karakter_set[0] as Control).get_path()
	tombol_kembali.focus_neighbor_bottom = (grup_skala[0] as Control).get_path()

func bangun_kredit() -> void:
	panel_kredit = PANEL.new()
	panel_kredit.name = "PanelKredit"
	panel_kredit.potong = 16.0
	panel_kredit.tebal_tepi = 1.5
	panel_kredit.aksen_kiri = true
	panel_kredit.warna_tepi = TEMA.CYAN
	panel_kredit.mouse_filter = Control.MOUSE_FILTER_STOP
	panel_kredit.aturlah_margin(30, 30, 24, 24)
	panel_kredit.visible = false
	pembungkus.add_child(panel_kredit)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel_kredit.add_child(vbox)

	var sub := Label.new()
	sub.theme_type_variation = &"DataKecil"
	sub.add_theme_color_override("font_color", TEMA.CYAN)
	sub.text = "ATRIBUSI ASET // LISENSI OFFLINE"
	vbox.add_child(sub)

	var jdl := Label.new()
	jdl.theme_type_variation = &"JudulCyber"
	jdl.add_theme_color_override("font_color", TEMA.TEKS)
	jdl.text = "KREDIT // 2077"
	vbox.add_child(jdl)

	var garis := ColorRect.new()
	garis.color = Color(TEMA.CYAN, 0.45)
	garis.custom_minimum_size = Vector2(0, 1)
	vbox.add_child(garis)

	var gulir := ScrollContainer.new()
	gulir.custom_minimum_size = Vector2(560, 320)
	gulir.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(gulir)

	var daftar := VBoxContainer.new()
	daftar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	daftar.add_theme_constant_override("separation", 10)
	gulir.add_child(daftar)

	var entri := [
		["ENGINE & PEMBUATAN", "Godot Engine 4.8 (Forward+, Jolt Physics, GDScript) — Proyek Bandung 2077."],
		["KARAKTER UTAMA (CC BY 4.0)", "Heroine 3D dihasilkan menggunakan Meshy 6 Lite (CC BY 4.0), dioptimasi & di-rig untuk game."],
		["TEKSTUR PBR (CC0 1.0)", "Poly Haven (asphalt_02, brick_wall_001, concrete_wall_001, rusty_metal_06) serta tekstur trotoar Braga orisinal proyek (CC0)."],
		["DATA PETA (ODbL)", "Data jalan, bangunan, dan taman Kota Bandung © OpenStreetMap contributors (openstreetmap.org/copyright)."],
		["AUDIO & SFX (CC0 1.0)", "Joseph SARDIN, Axeline T., TinyWorlds, cinameng / James Gargette, DenisChardonnet, YCbCr, Kenney, rubberduck, alphatone, faxcorp, dan IENBA."],
		["TIPOGRAFI (SIL OFL 1.1)", "Google Fonts — Rajdhani, Exo 2, Share Tech Mono, Chakra Petch, Josefin Sans, Oswald, Marcellus, dan Bebas Neue (disimpan lokal)."],
	]
	for item in entri:
		var blok := VBoxContainer.new()
		blok.add_theme_constant_override("separation", 2)
		daftar.add_child(blok)

		var kepala := Label.new()
		kepala.theme_type_variation = &"DataKecil"
		kepala.add_theme_color_override("font_color", TEMA.KUNING)
		kepala.text = item[0]
		blok.add_child(kepala)

		var isi := Label.new()
		isi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		isi.add_theme_color_override("font_color", TEMA.TEKS)
		isi.text = item[1]
		blok.add_child(isi)

	tombol_kembali_kredit = TOMBOL.new("◂  KEMBALI")
	tombol_kembali_kredit.custom_minimum_size = Vector2(220, 40)
	tombol_kembali_kredit.pressed.connect(kembali_dari_kredit)
	vbox.add_child(tombol_kembali_kredit)

func tambah_baris_pilihan(induk: VBoxContainer, judul_baris: String, opsi: Array, aksi: Callable) -> Array[Button]:
	var baris := HBoxContainer.new()
	baris.add_theme_constant_override("separation", 12)
	induk.add_child(baris)

	var lbl := Label.new()
	lbl.theme_type_variation = &"DataKecil"
	lbl.custom_minimum_size = Vector2(118, 0)
	lbl.text = judul_baris
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	baris.add_child(lbl)

	var hasil: Array[Button] = []
	for i in opsi.size():
		var t: Button = TOMBOL.new(str(opsi[i]))
		t.alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.custom_minimum_size = Vector2(90, 34)
		t.pressed.connect(aksi.bind(i))
		baris.add_child(t)
		hasil.append(t)
	for i in hasil.size():
		var kiri: NodePath = hasil[(i - 1 + hasil.size()) % hasil.size()].get_path()
		var kanan: NodePath = hasil[(i + 1) % hasil.size()].get_path()
		hasil[i].focus_neighbor_left = kiri
		hasil[i].focus_neighbor_right = kanan
	return hasil

func kaitkan_vertikal(daftar: Array) -> void:
	for i in daftar.size():
		var atas: Control = daftar[(i - 1 + daftar.size()) % daftar.size()]
		var bawah: Control = daftar[(i + 1) % daftar.size()]
		(daftar[i] as Control).focus_neighbor_top = atas.get_path()
		(daftar[i] as Control).focus_neighbor_bottom = bawah.get_path()

func buka_menu_utama() -> void:
	mode = ModeMenu.UTAMA
	visible = true
	latar.color = Color(0.02, 0.035, 0.07, 0.56)
	panel_utama.visible = true
	panel_pause.visible = false
	panel_pengaturan.visible = false
	panel_kredit.visible = false
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if hud_cyber != null:
		hud_cyber.visible = false
	if minimap_hud != null:
		minimap_hud.visible = false
	segarkan_pengaturan()
	tombol_mulai.grab_focus()

func buka_pause() -> void:
	if mode == ModeMenu.UTAMA:
		return
	if mode == ModeMenu.KREDIT:
		kembali_dari_kredit()
		return
	if mode == ModeMenu.PENGATURAN:
		kembali_dari_pengaturan()
		return
	if mode == ModeMenu.PAUSE:
		tutup_menu()
		return
	mode = ModeMenu.PAUSE
	visible = true
	latar.color = Color(0.02, 0.035, 0.07, 0.48)
	panel_utama.visible = false
	panel_pause.visible = true
	panel_pengaturan.visible = false
	panel_kredit.visible = false
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tombol_lanjutkan.grab_focus()

func buka_pengaturan(asal := ModeMenu.UTAMA) -> void:
	asal_pengaturan = asal
	mode = ModeMenu.PENGATURAN
	visible = true
	panel_utama.visible = false
	panel_pause.visible = false
	panel_pengaturan.visible = true
	panel_kredit.visible = false
	segarkan_pengaturan()
	var idx_skala := clampi(int(kualitas.get("skala_teks_indeks")) if kualitas != null else 1, 0, maxi(0, grup_skala.size() - 1))
	if not grup_skala.is_empty():
		grup_skala[idx_skala].grab_focus()

func kembali_dari_pengaturan() -> void:
	if asal_pengaturan == ModeMenu.PAUSE:
		mode = ModeMenu.TUTUP
		buka_pause()
	else:
		buka_menu_utama()

func buka_kredit(asal := ModeMenu.UTAMA) -> void:
	asal_kredit = asal
	mode = ModeMenu.KREDIT
	visible = true
	panel_utama.visible = false
	panel_pause.visible = false
	panel_pengaturan.visible = false
	panel_kredit.visible = true
	if tombol_kembali_kredit != null:
		tombol_kembali_kredit.grab_focus()

func kembali_dari_kredit() -> void:
	if asal_kredit == ModeMenu.PAUSE:
		mode = ModeMenu.TUTUP
		buka_pause()
	else:
		buka_menu_utama()

func tutup_menu() -> void:
	mode = ModeMenu.TUTUP
	visible = false
	panel_utama.visible = false
	panel_pause.visible = false
	panel_pengaturan.visible = false
	panel_kredit.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if minimap_hud != null:
		minimap_hud.visible = true
	if hud_cyber != null and hud_cyber.has_method("mulai_bermain"):
		hud_cyber.call("mulai_bermain")

func segarkan_pengaturan() -> void:
	var idx_skala := int(kualitas.get("skala_teks_indeks")) if kualitas != null else 1
	for i in grup_skala.size():
		grup_skala[i].sorot_aktif = (i == idx_skala)
		grup_skala[i].aksen = TEMA.KUNING if i == idx_skala else TEMA.CYAN
	var idx_grafik := int(kualitas.get("aktif")) if kualitas != null else 1
	for i in grup_kualitas.size():
		grup_kualitas[i].sorot_aktif = (i == idx_grafik)
		grup_kualitas[i].aksen = TEMA.KUNING if i == idx_grafik else TEMA.CYAN
	var darah := bool(kualitas.get("darah_aktif")) if kualitas != null else true
	for i in grup_darah.size():
		var aktif := (i == 0 and darah) or (i == 1 and not darah)
		grup_darah[i].sorot_aktif = aktif
		grup_darah[i].aksen = TEMA.KUNING if aktif else TEMA.CYAN
	var hujan := bool(cuaca.get("aktif_hujan")) if cuaca != null else true
	for i in grup_hujan.size():
		var aktif := (i == 0 and hujan) or (i == 1 and not hujan)
		grup_hujan[i].sorot_aktif = aktif
		grup_hujan[i].aksen = TEMA.KUNING if aktif else TEMA.CYAN
	var idx_kar := clampi(int(kualitas.get("karakter_indeks")) if kualitas != null else 0, 0, 1)
	for grup in [grup_karakter_utama, grup_karakter_set]:
		for i in grup.size():
			grup[i].sorot_aktif = (i == idx_kar)
			grup[i].aksen = TEMA.KUNING if i == idx_kar else TEMA.CYAN

func _unhandled_input(event: InputEvent) -> void:
	if mode == ModeMenu.TUTUP:
		return
	if event.is_action_pressed("ui_cancel"):
		if mode == ModeMenu.KREDIT:
			kembali_dari_kredit()
		elif mode == ModeMenu.PENGATURAN:
			kembali_dari_pengaturan()
		elif mode == ModeMenu.PAUSE:
			tutup_menu()
		get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	if not visible:
		return
	waktu_glitch -= dt
	if waktu_glitch <= 0.0:
		waktu_glitch = randf_range(2.6, 4.0)
		sisa_glitch = 0.14
	var daftar: Array = judul_utama if panel_utama.visible else (judul_pause if panel_pause.visible else [])
	if daftar.size() == 3:
		if sisa_glitch > 0.0:
			sisa_glitch -= dt
			daftar[0].position = Vector2(randf_range(-3.0, 3.0), randf_range(-1.0, 1.0))
			daftar[1].position = Vector2(randf_range(-3.0, 3.0), randf_range(-1.0, 1.0))
		else:
			daftar[0].position = Vector2(-1.0, 0.0)
			daftar[1].position = Vector2(1.0, 0.0)
