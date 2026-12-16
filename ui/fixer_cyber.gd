extends CanvasLayer
## Terminal Fixer Kang Raka (Gang Braga):
## Pilih kontrak Gig (3 lokasi) dan belanja Medkit, Amunisi, atau Peti Epik/Legendaris pakai Kredit.

const TEMA := preload("res://ui/tema_cyber.gd")
const PANEL := preload("res://ui/panel_chamfer.gd")

var terbuka := false
var kurir: CharacterBody3D
var rpg: Node
var sistem_gig: Node

var lbl_kredit: Label
var lbl_status: Label
var wadah_gig: VBoxContainer

func _ready() -> void:
	layer = 13
	visible = false
	kurir = get_tree().current_scene.find_child("Kurir", true, false) as CharacterBody3D
	bangun_ui()

func bangun_ui() -> void:
	var tema := TEMA.dapatkan_tema()
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = tema
	add_child(root)

	var latar := ColorRect.new()
	latar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	latar.color = Color(0.015, 0.03, 0.06, 0.80)
	root.add_child(latar)

	var kartu := PANEL.new()
	kartu.potong = 16.0
	kartu.warna_tepi = Color("FFD166")
	kartu.aksen_kiri = true
	kartu.aturlah_margin(24, 24, 18, 18)
	kartu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	kartu.custom_minimum_size = Vector2(980, 560)
	kartu.offset_left = -490
	kartu.offset_right = 490
	kartu.offset_top = -280
	kartu.offset_bottom = 280
	root.add_child(kartu)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	kartu.add_child(vbox)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	vbox.add_child(hdr)

	var judul := Label.new()
	judul.theme_type_variation = &"JudulCyber"
	judul.add_theme_color_override("font_color", Color("FFD166"))
	judul.text = "TERMINAL FIXER // KANG RAKA — GANG BRAGA"
	hdr.add_child(judul)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)

	lbl_kredit = Label.new()
	lbl_kredit.theme_type_variation = &"Sorotan"
	lbl_kredit.add_theme_color_override("font_color", Color("FFD166"))
	lbl_kredit.text = "150 KREDIT"
	hdr.add_child(lbl_kredit)

	var btn_tutup := Button.new()
	btn_tutup.text = "TUTUP [ESC]"
	btn_tutup.pressed.connect(tutup)
	hdr.add_child(btn_tutup)

	var garis := ColorRect.new()
	garis.color = Color(Color("FFD166"), 0.45)
	garis.custom_minimum_size = Vector2(0, 1)
	vbox.add_child(garis)

	var kolom := HBoxContainer.new()
	kolom.add_theme_constant_override("separation", 20)
	kolom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(kolom)

	# Kolom Kiri: Daftar Kontrak Gig
	var k1 := VBoxContainer.new()
	k1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k1.size_flags_stretch_ratio = 1.35
	k1.add_theme_constant_override("separation", 10)
	kolom.add_child(k1)

	var t1 := Label.new()
	t1.theme_type_variation = &"DataKecil"
	t1.add_theme_color_override("font_color", TEMA.CYAN)
	t1.text = "KONTRAK GIG // KANG RAKA"
	k1.add_child(t1)

	wadah_gig = VBoxContainer.new()
	wadah_gig.add_theme_constant_override("separation", 10)
	wadah_gig.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var gulir := ScrollContainer.new()
	gulir.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gulir.custom_minimum_size.y = 280
	k1.add_child(gulir)
	wadah_gig.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gulir.add_child(wadah_gig)

	# Kolom Kanan: Toko Suplai Fixer
	var k2 := VBoxContainer.new()
	k2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k2.add_theme_constant_override("separation", 10)
	kolom.add_child(k2)

	var t2 := Label.new()
	t2.theme_type_variation = &"DataKecil"
	t2.add_theme_color_override("font_color", Color("39E58C"))
	t2.text = "TOKO SUPLAI LAPANGAN"
	k2.add_child(t2)

	_tambah_kartu_toko(k2, "MEDKIT NANO (+1)", "Tambah 1 stok Medkit pemulih +45 HP [V]", 120, Color("39E58C"), _beli_medkit)
	_tambah_kartu_toko(k2, "AMUNISI PENUH", "Isi penuh magasin & peluru cadangan senjata aktif", 60, TEMA.CYAN, _beli_amunisi)
	_tambah_kartu_toko(k2, "PETI MISTERI CYBER", "Jaminan 1 Senjata/Cyberware EPIK atau LEGENDARIS langsung ke Stash", 450, Color("C066FF"), _beli_peti)

	lbl_status = Label.new()
	lbl_status.theme_type_variation = &"DataKecil"
	lbl_status.add_theme_color_override("font_color", Color("FFD166"))
	lbl_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_status.text = "Pilih kontrak Gig, bawa motor/mobil ke lokasi, lalu pulang ke Gang Braga untuk ekstraksi."
	k2.add_child(lbl_status)

func _tambah_kartu_toko(induk: VBoxContainer, nama: String, desk: String, harga: int, warna: Color, aksi: Callable) -> void:
	var kp := PANEL.new()
	kp.potong = 8.0
	kp.warna_tepi = warna
	kp.aksen_kiri = true
	kp.aturlah_margin(12, 12, 10, 10)
	induk.add_child(kp)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	kp.add_child(vb)

	var hb := HBoxContainer.new()
	vb.add_child(hb)

	var l_n := Label.new()
	l_n.add_theme_color_override("font_color", warna)
	l_n.text = nama
	l_n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(l_n)

	var btn := Button.new()
	btn.text = "%d KREDIT" % harga
	btn.pressed.connect(aksi)
	hb.add_child(btn)

	var l_d := Label.new()
	l_d.theme_type_variation = &"DataKecil"
	l_d.add_theme_color_override("font_color", TEMA.TEKS_REDUP)
	l_d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_d.text = desk
	vb.add_child(l_d)

func _unhandled_input(e: InputEvent) -> void:
	if terbuka and e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_ESCAPE or e.keycode == KEY_E):
		tutup()
		get_viewport().set_input_as_handled()

func buka() -> void:
	terbuka = true
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	segarkan()

func tutup() -> void:
	terbuka = false
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _pastikan_ref() -> void:
	if kurir == null or not is_instance_valid(kurir):
		kurir = get_tree().current_scene.find_child("Kurir", true, false) as CharacterBody3D
	if kurir != null:
		rpg = kurir.get("data_rpg") as Node
	if sistem_gig == null or not is_instance_valid(sistem_gig):
		var g_list := get_tree().get_nodes_in_group("sistem_gig")
		if not g_list.is_empty():
			sistem_gig = g_list[0]

func segarkan() -> void:
	_pastikan_ref()
	if rpg != null:
		lbl_kredit.text = "%d KREDIT" % int(rpg.get("kredit"))
	for c in wadah_gig.get_children():
		c.queue_free()
	if sistem_gig == null:
		return
	var daftar: Array = sistem_gig.get("DAFTAR_GIG")
	var aktif: Dictionary = sistem_gig.get("gig_aktif")
	var selesai: Dictionary = sistem_gig.get("gig_selesai")
	for g_v in daftar:
		var g: Dictionary = g_v
		var gid := str(g["id"])
		var sedang := str(aktif.get("id", "")) == gid
		var pernah := bool(selesai.get(gid, false))
		var w_g := Color("FFD166") if sedang else (Color("39E58C") if pernah else TEMA.CYAN)

		var kp := PANEL.new()
		kp.potong = 10.0
		kp.warna_tepi = w_g
		kp.aksen_kiri = true
		kp.aturlah_margin(12, 12, 10, 10)
		wadah_gig.add_child(kp)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 5)
		kp.add_child(vb)

		var hb := HBoxContainer.new()
		vb.add_child(hb)

		var l_j := Label.new()
		l_j.theme_type_variation = &"JudulCyber"
		l_j.add_theme_color_override("font_color", w_g)
		l_j.text = str(g["judul"]) + ("  [SELESAI]" if pernah else "")
		l_j.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(l_j)

		var l_h := Label.new()
		l_h.add_theme_color_override("font_color", Color("FFD166"))
		l_h.text = "+%d KREDIT" % int(g["hadiah"])
		hb.add_child(l_h)

		var l_d := Label.new()
		l_d.theme_type_variation = &"DataKecil"
		l_d.add_theme_color_override("font_color", TEMA.TEKS_REDUP)
		l_d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l_d.text = "%s · %s" % [str(g["lokasi"]), str(g["deskripsi"])]
		vb.add_child(l_d)

		var btn := Button.new()
		btn.text = "SEDANG BERJALAN" if sedang else ("ULANGI KONTRAK" if pernah else "TERIMA KONTRAK")
		btn.disabled = not aktif.is_empty() or (gid == "gig_data_neon" and pernah)
		if gid == "gig_data_neon" and pernah:
			btn.text = "DATA SUDAH DISERAHKAN"
		btn.pressed.connect(func(): _terima_gig(gid))
		vb.add_child(btn)

func _terima_gig(gid: String) -> void:
	_pastikan_ref()
	if sistem_gig != null and bool(sistem_gig.call("mulai_gig", gid)):
		tutup()

func _bayar(harga: int) -> bool:
	_pastikan_ref()
	if rpg == null:
		return false
	var kr := int(rpg.get("kredit"))
	if kr < harga:
		lbl_status.text = "Kredit tidak cukup! Butuh %d KREDIT (punya %d)." % [harga, kr]
		return false
	rpg.set("kredit", kr - harga)
	if bool(rpg.get("auto_save")):
		rpg.call("simpan_progres")
	lbl_kredit.text = "%d KREDIT" % int(rpg.get("kredit"))
	return true

func _beli_medkit() -> void:
	if not _bayar(120):
		return
	if kurir != null:
		kurir.set("medkit", int(kurir.get("medkit")) + 1)
		if kurir.has_method("_sinkron_hud_hp"):
			kurir.call("_sinkron_hud_hp")
	lbl_status.text = "Berhasil membeli +1 Medkit Nano!"

func _beli_amunisi() -> void:
	if not _bayar(60):
		return
	if kurir != null:
		var st: Node = kurir.get("sistem_tembak") as Node
		if st != null:
			var sen: Dictionary = st.get("senjata_aktif")
			sen["peluru"] = int(sen.get("kapasitas_mag", 12))
			sen["cadangan"] = int(sen.get("kapasitas_mag", 12)) * 6
	lbl_status.text = "Amunisi senjata aktif terisi penuh!"

func _beli_peti() -> void:
	if not _bayar(450):
		return
	var tier := "LEGENDARIS" if randf() < 0.35 else "EPIK"
	var item: Dictionary
	if randf() < 0.60:
		var js := ["PISTOL", "SMG", "SHOTGUN"]
		item = rpg.call("buat_senjata", tier, js[randi() % js.size()])
	else:
		var sl := ["OPTIK", "RANGKA", "KAKI"]
		item = rpg.call("buat_cyberware", tier, sl[randi() % sl.size()])
	(rpg.get("stash") as Array).append(item)
	if bool(rpg.get("auto_save")):
		rpg.call("simpan_progres")
	lbl_status.text = "DAPAT [%s] %s — tersimpan di Stash Aman (tekan Tab)!" % [tier, str(item["nama"])]
