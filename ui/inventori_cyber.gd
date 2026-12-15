extends CanvasLayer
## Panel Inventori RPG Bandung 2077 (Tab / I):
## Menampilkan Senjata Terpasang, 3 Slot Cyberware, Statistik, Kredit, Tas Misi, dan Stash Aman.

const TEMA := preload("res://ui/tema_cyber.gd")
const PANEL := preload("res://ui/panel_chamfer.gd")

var terbuka := false
var kurir: CharacterBody3D
var rpg: Node

var latar: ColorRect
var kartu_utama: MarginContainer
var lbl_kredit: Label
var lbl_stat: Label
var lbl_senjata: Label
var lbl_cyber: Label
var wadah_tas: VBoxContainer
var wadah_stash: VBoxContainer
var btn_simpan_stash: Button

func _ready() -> void:
	layer = 12
	visible = false
	kurir = get_tree().current_scene.find_child("Kurir", true, false) as CharacterBody3D
	bangun_ui()

func bangun_ui() -> void:
	var tema := TEMA.dapatkan_tema()
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = tema
	add_child(root)

	latar = ColorRect.new()
	latar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	latar.color = Color(0.02, 0.04, 0.08, 0.72)
	root.add_child(latar)

	kartu_utama = PANEL.new()
	kartu_utama.potong = 16.0
	kartu_utama.warna_tepi = TEMA.CYAN
	kartu_utama.aksen_kiri = true
	kartu_utama.aturlah_margin(22, 22, 18, 18)
	kartu_utama.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	kartu_utama.custom_minimum_size = Vector2(960, 560)
	kartu_utama.offset_left = -480
	kartu_utama.offset_right = 480
	kartu_utama.offset_top = -280
	kartu_utama.offset_bottom = 280
	root.add_child(kartu_utama)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	kartu_utama.add_child(vbox)

	# Header
	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)

	var judul := Label.new()
	judul.theme_type_variation = &"JudulCyber"
	judul.text = "INVENTORI & CYBERWARE  //  BANDUNG 2077"
	hdr.add_child(judul)

	lbl_kredit = Label.new()
	lbl_kredit.theme_type_variation = &"Sorotan"
	lbl_kredit.add_theme_color_override("font_color", Color("FFD166"))
	lbl_kredit.text = "150 KREDIT"
	lbl_kredit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_kredit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hdr.add_child(lbl_kredit)

	var btn_tutup := Button.new()
	btn_tutup.text = "TUTUP [TAB]"
	btn_tutup.pressed.connect(tutup)
	hdr.add_child(btn_tutup)

	var garis := ColorRect.new()
	garis.color = Color(TEMA.CYAN, 0.45)
	garis.custom_minimum_size = Vector2(0, 1)
	vbox.add_child(garis)

	# 3 Kolom: Equip/Stat | Tas Misi | Stash Aman
	var kolom := HBoxContainer.new()
	kolom.add_theme_constant_override("separation", 16)
	kolom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(kolom)

	# Kolom 1: Terpasang & Statistik
	var k1 := VBoxContainer.new()
	k1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k1.add_theme_constant_override("separation", 10)
	kolom.add_child(k1)

	var t1 := Label.new()
	t1.theme_type_variation = &"DataKecil"
	t1.add_theme_color_override("font_color", TEMA.CYAN)
	t1.text = "TERPASANG SAAT INI (AMAN)"
	k1.add_child(t1)

	lbl_senjata = Label.new()
	lbl_senjata.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	k1.add_child(lbl_senjata)

	lbl_cyber = Label.new()
	lbl_cyber.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	k1.add_child(lbl_cyber)

	lbl_stat = Label.new()
	lbl_stat.theme_type_variation = &"DataKecil"
	lbl_stat.add_theme_color_override("font_color", TEMA.TEKS_REDUP)
	lbl_stat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	k1.add_child(lbl_stat)

	# Kolom 2: Tas Misi
	var k2 := VBoxContainer.new()
	k2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k2.add_theme_constant_override("separation", 8)
	kolom.add_child(k2)

	var t2 := Label.new()
	t2.theme_type_variation = &"DataKecil"
	t2.add_theme_color_override("font_color", Color("FFD166"))
	t2.text = "TAS MISI (BERISIKO SEBELUM EKSTRAKSI)"
	k2.add_child(t2)

	btn_simpan_stash = Button.new()
	btn_simpan_stash.text = "SIMPAN SEMUA KE STASH"
	btn_simpan_stash.pressed.connect(_on_simpan_stash)
	k2.add_child(btn_simpan_stash)

	var scr2 := ScrollContainer.new()
	scr2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	k2.add_child(scr2)
	wadah_tas = VBoxContainer.new()
	wadah_tas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wadah_tas.add_theme_constant_override("separation", 6)
	scr2.add_child(wadah_tas)

	# Kolom 3: Stash Aman
	var k3 := VBoxContainer.new()
	k3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k3.add_theme_constant_override("separation", 8)
	kolom.add_child(k3)

	var t3 := Label.new()
	t3.theme_type_variation = &"DataKecil"
	t3.add_theme_color_override("font_color", Color("39E58C"))
	t3.text = "STASH AMAN GANG BRAGA"
	k3.add_child(t3)

	var scr3 := ScrollContainer.new()
	scr3.size_flags_vertical = Control.SIZE_EXPAND_FILL
	k3.add_child(scr3)
	wadah_stash = VBoxContainer.new()
	wadah_stash.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wadah_stash.add_theme_constant_override("separation", 6)
	scr3.add_child(wadah_stash)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_TAB or e.keycode == KEY_I:
			if kurir != null and bool(kurir.get("sedang_mengemudi")):
				return
			toggle()
			get_viewport().set_input_as_handled()
		elif terbuka and e.keycode == KEY_ESCAPE:
			tutup()
			get_viewport().set_input_as_handled()

func toggle() -> void:
	if terbuka:
		tutup()
	else:
		buka()

func buka() -> void:
	terbuka = true
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	segarkan()

func tutup() -> void:
	terbuka = false
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _pastikan_rpg() -> Node:
	if rpg != null and is_instance_valid(rpg):
		return rpg
	if kurir == null:
		kurir = get_tree().current_scene.find_child("Kurir", true, false) as CharacterBody3D
	if kurir != null:
		rpg = kurir.get("data_rpg") as Node
	return rpg

func segarkan() -> void:
	var r := _pastikan_rpg()
	if r == null:
		return
	lbl_kredit.text = "%d KREDIT" % int(r.get("kredit"))
	var sen: Dictionary = r.get("senjata_equip")
	var el_txt := (" · Elemen %s" % str(sen.get("elemen", ""))) if not str(sen.get("elemen", "")).is_empty() else ""
	lbl_senjata.text = "SENJATA: [%s] %s\nDMG %.0f · Mag %d · %s%s" % [
		str(sen.get("tier", "UMUM")),
		str(sen.get("nama", "KUJANG-9")),
		float(sen.get("damage", 22.0)),
		int(sen.get("kapasitas_mag", 12)),
		str(sen.get("jenis", "PISTOL")),
		el_txt,
	]
	var cyb: Dictionary = r.get("cyberware_equip")
	var baris_c: PackedStringArray = []
	for slot in ["OPTIK", "RANGKA", "KAKI"]:
		var d: Dictionary = cyb.get(slot, {})
		if d.is_empty():
			baris_c.append("%s: (Kosong)" % slot)
		else:
			baris_c.append("%s: [%s] %s (%s)" % [slot, str(d["tier"]), str(d["nama"]), str(d["deskripsi"])])
	lbl_cyber.text = "CYBERWARE:\n" + "\n".join(baris_c)
	lbl_stat.text = "HP Maks: %.0f  ·  Bonus Crit: +%.2fx  ·  Bonus Lari: +%.2f m/s" % [
		100.0 + float(r.call("bonus_hp_maks")),
		float(r.call("bonus_crit")),
		float(r.call("bonus_lari")),
	]

	_isi_daftar(wadah_tas, r.get("tas_misi"), false)
	_isi_daftar(wadah_stash, r.get("stash"), true)
	btn_simpan_stash.disabled = (r.get("tas_misi") as Array).is_empty()

func _isi_daftar(wadah: VBoxContainer, daftar: Array, dari_stash: bool) -> void:
	for c in wadah.get_children():
		c.queue_free()
	if daftar.is_empty():
		var kosong := Label.new()
		kosong.theme_type_variation = &"DataKecil"
		kosong.add_theme_color_override("font_color", TEMA.TEKS_REDUP)
		kosong.text = "(Kosong)"
		wadah.add_child(kosong)
		return
	for it_v in daftar:
		var it: Dictionary = it_v
		var baris := HBoxContainer.new()
		baris.add_theme_constant_override("separation", 8)
		wadah.add_child(baris)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tier := str(it.get("tier", "UMUM"))
		var det := ("DMG %.0f" % float(it.get("damage", 0))) if str(it.get("kategori", "")) == "SENJATA" else str(it.get("deskripsi", ""))
		lbl.text = "[%s] %s · %s" % [tier, str(it.get("nama", "Item")), det]
		lbl.add_theme_color_override("font_color", Color(str(it.get("warna_hex", "39E58C"))))
		baris.add_child(lbl)

		var btn := Button.new()
		btn.text = "PASANG"
		var item_id := str(it.get("id", ""))
		btn.pressed.connect(func(): _on_pasang(item_id, dari_stash))
		baris.add_child(btn)

func _on_pasang(item_id: String, dari_stash: bool) -> void:
	var r := _pastikan_rpg()
	if r != null and r.call("pasang_item", item_id, dari_stash):
		segarkan()

func _on_simpan_stash() -> void:
	var r := _pastikan_rpg()
	if r != null:
		r.call("pindahkan_tas_ke_stash")
		segarkan()
