extends CanvasLayer
## Panel Inventori & Cyberware visual Bandung 2077 (Tab / I):
## Kartu item ber-chamfer, ikon vektor senjata/implan, badge tier & elemen,
## bar stat visual, slot Cyberware visual, Tas Misi, dan Stash Aman.

const TEMA := preload("res://ui/tema_cyber.gd")
const PANEL := preload("res://ui/panel_chamfer.gd")

class IkonItemCyber extends Control:
	var jenis := "PISTOL"
	var warna := Color("39E58C")
	var kosong := false

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var bg := Color(0.05, 0.08, 0.13, 0.92)
		var border := Color(warna.r, warna.g, warna.b, 0.25 if kosong else 0.85)
		draw_rect(Rect2(Vector2.ZERO, size), bg, true)
		draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), border, false, 1.5)
		# Aksen sudut atas-kiri
		draw_line(Vector2(0, 8), Vector2(8, 0), warna if not kosong else border, 2.0, true)
		var c := size * 0.5
		var fg := Color(warna.r, warna.g, warna.b, 0.30 if kosong else 0.96)
		var gelap := Color(0.18, 0.24, 0.34, 0.9)
		match jenis:
			"PISTOL":
				draw_rect(Rect2(c.x - 12, c.y - 7, 25, 8), fg, true)
				draw_rect(Rect2(c.x - 10, c.y + 1, 7, 11), gelap, true)
				draw_rect(Rect2(c.x - 10, c.y + 1, 7, 11), fg, false, 1.2)
				draw_line(Vector2(c.x - 8, c.y - 3), Vector2(c.x + 9, c.y - 3), Color.WHITE, 1.6, true)
			"SMG":
				draw_rect(Rect2(c.x - 16, c.y - 7, 30, 9), fg, true)
				draw_rect(Rect2(c.x + 14, c.y - 5, 6, 4), fg, true)
				draw_rect(Rect2(c.x - 12, c.y + 2, 6, 10), gelap, true)
				draw_rect(Rect2(c.x + 1, c.y + 2, 5, 13), fg, true)
				draw_rect(Rect2(c.x - 6, c.y - 11, 8, 4), fg, false, 1.3)
			"SHOTGUN":
				draw_rect(Rect2(c.x - 20, c.y - 2, 10, 7), gelap, true)
				draw_rect(Rect2(c.x - 10, c.y - 6, 15, 8), fg, true)
				draw_rect(Rect2(c.x + 5, c.y - 5, 16, 4), fg, true)
				draw_rect(Rect2(c.x + 5, c.y, 12, 4), gelap, true)
				draw_rect(Rect2(c.x + 5, c.y, 12, 4), fg, false, 1.2)
			"OPTIK":
				draw_arc(c, 13.0, 0.0, TAU, 24, fg, 2.0, true)
				draw_circle(c, 4.5, fg)
				draw_line(c + Vector2(-17, 0), c + Vector2(-9, 0), fg, 1.6, true)
				draw_line(c + Vector2(9, 0), c + Vector2(17, 0), fg, 1.6, true)
				draw_line(c + Vector2(0, -17), c + Vector2(0, -9), fg, 1.6, true)
				draw_line(c + Vector2(0, 9), c + Vector2(0, 17), fg, 1.6, true)
			"RANGKA":
				var pts := PackedVector2Array([
					c + Vector2(0, -14), c + Vector2(13, -7), c + Vector2(11, 8),
					c + Vector2(0, 15), c + Vector2(-11, 8), c + Vector2(-13, -7),
				])
				draw_colored_polygon(pts, Color(fg.r, fg.g, fg.b, 0.22))
				draw_polyline(pts + PackedVector2Array([pts[0]]), fg, 2.0, true)
				draw_line(c + Vector2(-6, 0), c + Vector2(6, 0), fg, 2.2, true)
				draw_line(c + Vector2(0, -6), c + Vector2(0, 6), fg, 2.2, true)
			"KAKI":
				var pts_k := PackedVector2Array([
					c + Vector2(-4, -14), c + Vector2(5, -14), c + Vector2(3, 4),
					c + Vector2(13, 8), c + Vector2(13, 14), c + Vector2(-8, 14),
				])
				draw_colored_polygon(pts_k, Color(fg.r, fg.g, fg.b, 0.25))
				draw_polyline(pts_k + PackedVector2Array([pts_k[0]]), fg, 2.0, true)
				draw_line(c + Vector2(-14, 6), c + Vector2(-9, 6), fg, 1.8, true)
				draw_line(c + Vector2(-12, 11), c + Vector2(-8, 11), fg, 1.8, true)
			_:
				draw_circle(c, 10.0, fg)

class BarStatMini extends Control:
	var rasio := 0.5
	var warna := Color("00E5FF")
	var segmen := 10

	func _draw() -> void:
		if size.x < 8.0 or size.y < 2.0:
			return
		var celah := 2.0
		var w := (size.x - celah * float(segmen - 1)) / float(segmen)
		var aktif := ceili(clampf(rasio, 0.0, 1.0) * float(segmen) - 0.001)
		for i in segmen:
			var r := Rect2(float(i) * (w + celah), 0.0, w, size.y)
			draw_rect(r, warna if i < aktif else Color(0.11, 0.17, 0.25, 0.8), true)

var terbuka := false
var kurir: CharacterBody3D
var rpg: Node

var latar: ColorRect
var kartu_utama: MarginContainer
var lbl_kredit: Label
var lbl_ringkas_tas: Label
var lbl_ringkas_stash: Label
var wadah_equip_senjata: VBoxContainer
var wadah_cyberware: VBoxContainer
var wadah_stat: VBoxContainer
var wadah_tas: VBoxContainer
var wadah_stash: VBoxContainer
var btn_simpan_stash: Button

func _ready() -> void:
	layer = 12
	visible = false
	kurir = get_tree().current_scene.find_child("Kurir", true, false) as CharacterBody3D
	bangun_ui()

func _buat_badge(teks: String, warna: Color) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(warna.r, warna.g, warna.b, 0.18)
	sb.border_color = Color(warna.r, warna.g, warna.b, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	pc.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.theme_type_variation = &"DataKecil"
	l.add_theme_color_override("font_color", warna)
	l.text = teks
	pc.add_child(l)
	return pc

func _buat_baris_stat(judul: String, nilai_teks: String, rasio: float, warna: Color) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var l1 := Label.new()
	l1.theme_type_variation = &"DataKecil"
	l1.add_theme_color_override("font_color", TEMA.TEKS_REDUP)
	l1.text = judul
	l1.custom_minimum_size = Vector2(72, 0)
	h.add_child(l1)

	var bar := BarStatMini.new()
	bar.rasio = rasio
	bar.warna = warna
	bar.segmen = 10
	bar.custom_minimum_size = Vector2(110, 6)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(bar)

	var l2 := Label.new()
	l2.theme_type_variation = &"DataKecil"
	l2.add_theme_color_override("font_color", warna)
	l2.text = nilai_teks
	l2.custom_minimum_size = Vector2(54, 0)
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(l2)
	return h

func bangun_ui() -> void:
	var tema := TEMA.dapatkan_tema()
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = tema
	add_child(root)

	latar = ColorRect.new()
	latar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	latar.color = Color(0.015, 0.03, 0.06, 0.80)
	root.add_child(latar)

	kartu_utama = PANEL.new()
	kartu_utama.potong = 18.0
	kartu_utama.warna_tepi = TEMA.CYAN
	kartu_utama.aksen_kiri = true
	kartu_utama.aturlah_margin(24, 24, 18, 18)
	kartu_utama.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	kartu_utama.custom_minimum_size = Vector2(1120, 640)
	kartu_utama.offset_left = -560
	kartu_utama.offset_right = 560
	kartu_utama.offset_top = -320
	kartu_utama.offset_bottom = 320
	root.add_child(kartu_utama)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	kartu_utama.add_child(vbox)

	# Header Atas
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	vbox.add_child(hdr)

	var judul := Label.new()
	judul.theme_type_variation = &"JudulCyber"
	judul.text = "LOADOUT & CYBERWARE  //  BANDUNG 2077"
	hdr.add_child(judul)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(spacer)

	var kartu_kredit := PANEL.new()
	kartu_kredit.potong = 7.0
	kartu_kredit.warna_tepi = Color("FFD166")
	kartu_kredit.aturlah_margin(12, 12, 4, 4)
	hdr.add_child(kartu_kredit)
	lbl_kredit = Label.new()
	lbl_kredit.theme_type_variation = &"Sorotan"
	lbl_kredit.add_theme_color_override("font_color", Color("FFD166"))
	lbl_kredit.text = "150 KREDIT"
	kartu_kredit.add_child(lbl_kredit)

	var btn_tutup := Button.new()
	btn_tutup.text = "TUTUP [TAB]"
	btn_tutup.pressed.connect(tutup)
	hdr.add_child(btn_tutup)

	var garis := ColorRect.new()
	garis.color = Color(TEMA.CYAN, 0.45)
	garis.custom_minimum_size = Vector2(0, 1)
	vbox.add_child(garis)

	# 3 Kolom Utama
	var kolom := HBoxContainer.new()
	kolom.add_theme_constant_override("separation", 18)
	kolom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(kolom)

	# Kolom 1: Loadout Terpasang (Senjata + 3 Slot Cyberware + Stat)
	var k1 := VBoxContainer.new()
	k1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k1.size_flags_stretch_ratio = 1.15
	k1.add_theme_constant_override("separation", 10)
	kolom.add_child(k1)

	var t1 := Label.new()
	t1.theme_type_variation = &"DataKecil"
	t1.add_theme_color_override("font_color", TEMA.CYAN)
	t1.text = "SENJATA AKTIF (AMAN)"
	k1.add_child(t1)

	wadah_equip_senjata = VBoxContainer.new()
	k1.add_child(wadah_equip_senjata)

	var t1b := Label.new()
	t1b.theme_type_variation = &"DataKecil"
	t1b.add_theme_color_override("font_color", TEMA.CYAN)
	t1b.text = "SLOT CYBERWARE"
	k1.add_child(t1b)

	wadah_cyberware = VBoxContainer.new()
	wadah_cyberware.add_theme_constant_override("separation", 7)
	k1.add_child(wadah_cyberware)

	var t1c := Label.new()
	t1c.theme_type_variation = &"DataKecil"
	t1c.add_theme_color_override("font_color", TEMA.TEKS_REDUP)
	t1c.text = "STATISTIK TEMPUR"
	k1.add_child(t1c)

	wadah_stat = VBoxContainer.new()
	wadah_stat.add_theme_constant_override("separation", 5)
	k1.add_child(wadah_stat)

	# Kolom 2: Tas Misi
	var k2 := VBoxContainer.new()
	k2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k2.add_theme_constant_override("separation", 8)
	kolom.add_child(k2)

	var hdr_tas := HBoxContainer.new()
	k2.add_child(hdr_tas)
	var t2 := Label.new()
	t2.theme_type_variation = &"DataKecil"
	t2.add_theme_color_override("font_color", Color("FFD166"))
	t2.text = "TAS MISI (BERISIKO)"
	t2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_tas.add_child(t2)
	lbl_ringkas_tas = Label.new()
	lbl_ringkas_tas.theme_type_variation = &"DataKecil"
	lbl_ringkas_tas.add_theme_color_override("font_color", Color("FFD166"))
	lbl_ringkas_tas.text = "0 ITEM"
	hdr_tas.add_child(lbl_ringkas_tas)

	btn_simpan_stash = Button.new()
	btn_simpan_stash.text = "AMANKAN SEMUA KE STASH →"
	btn_simpan_stash.pressed.connect(_on_simpan_stash)
	k2.add_child(btn_simpan_stash)

	var scr2 := ScrollContainer.new()
	scr2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	k2.add_child(scr2)
	wadah_tas = VBoxContainer.new()
	wadah_tas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wadah_tas.add_theme_constant_override("separation", 8)
	scr2.add_child(wadah_tas)

	# Kolom 3: Stash Aman
	var k3 := VBoxContainer.new()
	k3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k3.add_theme_constant_override("separation", 8)
	kolom.add_child(k3)

	var hdr_stash := HBoxContainer.new()
	k3.add_child(hdr_stash)
	var t3 := Label.new()
	t3.theme_type_variation = &"DataKecil"
	t3.add_theme_color_override("font_color", Color("39E58C"))
	t3.text = "STASH AMAN GANG BRAGA"
	t3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_stash.add_child(t3)
	lbl_ringkas_stash = Label.new()
	lbl_ringkas_stash.theme_type_variation = &"DataKecil"
	lbl_ringkas_stash.add_theme_color_override("font_color", Color("39E58C"))
	lbl_ringkas_stash.text = "0 ITEM"
	hdr_stash.add_child(lbl_ringkas_stash)

	var scr3 := ScrollContainer.new()
	scr3.size_flags_vertical = Control.SIZE_EXPAND_FILL
	k3.add_child(scr3)
	wadah_stash = VBoxContainer.new()
	wadah_stash.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wadah_stash.add_theme_constant_override("separation", 8)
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

func _bersihkan(n: Node) -> void:
	for c in n.get_children():
		c.queue_free()

func segarkan() -> void:
	var r := _pastikan_rpg()
	if r == null:
		return
	lbl_kredit.text = "%d KREDIT" % int(r.get("kredit"))

	# 1. Kartu Senjata Aktif
	_bersihkan(wadah_equip_senjata)
	var sen: Dictionary = r.get("senjata_equip")
	var warna_s := Color(str(sen.get("warna_hex", "39E58C")))
	var kartu_s := PANEL.new()
	kartu_s.potong = 10.0
	kartu_s.warna_tepi = warna_s
	kartu_s.aksen_kiri = true
	kartu_s.aturlah_margin(12, 12, 10, 10)
	wadah_equip_senjata.add_child(kartu_s)

	var vs := VBoxContainer.new()
	vs.add_theme_constant_override("separation", 8)
	kartu_s.add_child(vs)

	var hs_top := HBoxContainer.new()
	hs_top.add_theme_constant_override("separation", 12)
	vs.add_child(hs_top)

	var ikon_s := IkonItemCyber.new()
	ikon_s.jenis = str(sen.get("jenis", "PISTOL"))
	ikon_s.warna = warna_s
	ikon_s.custom_minimum_size = Vector2(58, 58)
	hs_top.add_child(ikon_s)

	var v_info := VBoxContainer.new()
	v_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v_info.add_theme_constant_override("separation", 5)
	hs_top.add_child(v_info)

	var lbl_ns := Label.new()
	lbl_ns.theme_type_variation = &"JudulCyber"
	lbl_ns.add_theme_color_override("font_color", warna_s)
	lbl_ns.text = str(sen.get("nama", "KUJANG-9"))
	v_info.add_child(lbl_ns)

	var h_badge := HBoxContainer.new()
	h_badge.add_theme_constant_override("separation", 6)
	v_info.add_child(h_badge)
	h_badge.add_child(_buat_badge(str(sen.get("tier", "UMUM")), warna_s))
	h_badge.add_child(_buat_badge(str(sen.get("jenis", "PISTOL")), TEMA.CYAN))
	var el := str(sen.get("elemen", ""))
	if not el.is_empty():
		h_badge.add_child(_buat_badge(el, Color("00E5FF") if el == "EMP" else Color("FF8A1F")))

	var dmg_total := float(sen.get("damage", 22.0)) * float(maxi(1, int(sen.get("pelet", 1))))
	var rpm := roundf(60.0 / maxf(0.05, float(sen.get("fire_rate", 0.21))))
	vs.add_child(_buat_baris_stat("DAMAGE", "%.0f" % dmg_total, dmg_total / 120.0, warna_s))
	vs.add_child(_buat_baris_stat("MAGASIN", "%d" % int(sen.get("kapasitas_mag", 12)), float(sen.get("kapasitas_mag", 12)) / 30.0, TEMA.CYAN))
	vs.add_child(_buat_baris_stat("TEMPO", "%d RPM" % int(rpm), rpm / 650.0, Color("FFD166")))

	# 2. 3 Kartu Slot Cyberware
	_bersihkan(wadah_cyberware)
	var cyb: Dictionary = r.get("cyberware_equip")
	for slot in ["OPTIK", "RANGKA", "KAKI"]:
		var d: Dictionary = cyb.get(slot, {})
		var kosong := d.is_empty()
		var w_c := Color(str(d.get("warna_hex", "566A82"))) if not kosong else Color("45586E")
		var kp := PANEL.new()
		kp.potong = 8.0
		kp.warna_tepi = w_c
		kp.aksen_kiri = not kosong
		kp.aturlah_margin(10, 10, 7, 7)
		wadah_cyberware.add_child(kp)

		var hc := HBoxContainer.new()
		hc.add_theme_constant_override("separation", 10)
		kp.add_child(hc)

		var ik := IkonItemCyber.new()
		ik.jenis = slot
		ik.warna = w_c
		ik.kosong = kosong
		ik.custom_minimum_size = Vector2(40, 40)
		hc.add_child(ik)

		var vc := VBoxContainer.new()
		vc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vc.add_theme_constant_override("separation", 2)
		hc.add_child(vc)

		var l_judul := Label.new()
		l_judul.theme_type_variation = &"DataKecil"
		l_judul.add_theme_color_override("font_color", w_c if not kosong else TEMA.TEKS_REDUP)
		l_judul.text = ("%s  ·  %s" % [slot, str(d["nama"])]) if not kosong else ("%s  ·  SLOT KOSONG" % slot)
		vc.add_child(l_judul)

		var l_sub := Label.new()
		l_sub.theme_type_variation = &"DataKecil"
		l_sub.add_theme_color_override("font_color", Color.WHITE if not kosong else TEMA.TEKS_REDUP)
		l_sub.text = ("%s  (%s)" % [str(d["deskripsi"]), str(d["tier"])]) if not kosong else "Pasang implan dari Tas Misi / Stash"
		vc.add_child(l_sub)

	# 3. Statistik Tempur
	_bersihkan(wadah_stat)
	var hp_maks := 100.0 + float(r.call("bonus_hp_maks"))
	var crit_m := 1.75 + float(r.call("bonus_crit"))
	var lari_m := 4.2 + float(r.call("bonus_lari"))
	wadah_stat.add_child(_buat_baris_stat("HP MAKS", "%.0f" % hp_maks, hp_maks / 180.0, Color("39E58C")))
	wadah_stat.add_child(_buat_baris_stat("CRIT", "%.2fx" % crit_m, crit_m / 2.5, Color("FFD166")))
	wadah_stat.add_child(_buat_baris_stat("LARI", "%.1f m/s" % lari_m, lari_m / 5.5, TEMA.CYAN))

	# 4. Daftar Kartu Tas Misi & Stash
	var tas_arr: Array = r.get("tas_misi")
	var stash_arr: Array = r.get("stash")
	lbl_ringkas_tas.text = "%d ITEM" % tas_arr.size()
	lbl_ringkas_stash.text = "%d ITEM" % stash_arr.size()
	_isi_daftar(wadah_tas, tas_arr, false)
	_isi_daftar(wadah_stash, stash_arr, true)
	btn_simpan_stash.disabled = tas_arr.is_empty()

func _isi_daftar(wadah: VBoxContainer, daftar: Array, dari_stash: bool) -> void:
	_bersihkan(wadah)
	if daftar.is_empty():
		var kp_k := PANEL.new()
		kp_k.potong = 8.0
		kp_k.warna_tepi = Color("324256")
		kp_k.aturlah_margin(12, 12, 14, 14)
		wadah.add_child(kp_k)
		var kosong := Label.new()
		kosong.theme_type_variation = &"DataKecil"
		kosong.add_theme_color_override("font_color", TEMA.TEKS_REDUP)
		kosong.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		kosong.text = "Belum ada item tersimpan"
		kp_k.add_child(kosong)
		return
	for it_v in daftar:
		var it: Dictionary = it_v
		var tier := str(it.get("tier", "UMUM"))
		var w_it := Color(str(it.get("warna_hex", "39E58C")))
		var kat := str(it.get("kategori", ""))

		var kartu := PANEL.new()
		kartu.potong = 8.0
		kartu.warna_tepi = w_it
		kartu.aksen_kiri = true
		kartu.aturlah_margin(10, 10, 8, 8)
		wadah.add_child(kartu)

		var baris := HBoxContainer.new()
		baris.add_theme_constant_override("separation", 10)
		kartu.add_child(baris)

		var ik := IkonItemCyber.new()
		ik.jenis = str(it.get("jenis", "PISTOL")) if kat == "SENJATA" else str(it.get("slot", "OPTIK"))
		ik.warna = w_it
		ik.custom_minimum_size = Vector2(44, 44)
		baris.add_child(ik)

		var tengah := VBoxContainer.new()
		tengah.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tengah.add_theme_constant_override("separation", 4)
		baris.add_child(tengah)

		var l_nama := Label.new()
		l_nama.add_theme_color_override("font_color", w_it)
		l_nama.text = str(it.get("nama", "Item"))
		tengah.add_child(l_nama)

		var h_meta := HBoxContainer.new()
		h_meta.add_theme_constant_override("separation", 6)
		tengah.add_child(h_meta)
		h_meta.add_child(_buat_badge(tier, w_it))
		if kat == "SENJATA":
			var dmg_t := float(it.get("damage", 0)) * float(maxi(1, int(it.get("pelet", 1))))
			h_meta.add_child(_buat_badge("DMG %.0f" % dmg_t, Color.WHITE))
			var el := str(it.get("elemen", ""))
			if not el.is_empty():
				h_meta.add_child(_buat_badge(el, Color("00E5FF") if el == "EMP" else Color("FF8A1F")))
		else:
			h_meta.add_child(_buat_badge(str(it.get("deskripsi", "")), Color.WHITE))

		var col_btn := VBoxContainer.new()
		col_btn.add_theme_constant_override("separation", 4)
		col_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		baris.add_child(col_btn)

		var btn := Button.new()
		btn.text = "PASANG"
		var item_id := str(it.get("id", ""))
		btn.pressed.connect(func(): _on_pasang(item_id, dari_stash))
		col_btn.add_child(btn)

		var btn_jual := Button.new()
		var hrg := int(rpg.call("harga_jual", tier)) if (rpg != null and rpg.has_method("harga_jual")) else 50
		btn_jual.text = "JUAL +%d" % hrg
		btn_jual.pressed.connect(func(): _on_jual(item_id, dari_stash))
		col_btn.add_child(btn_jual)

func _on_pasang(item_id: String, dari_stash: bool) -> void:
	var r := _pastikan_rpg()
	if r != null and r.call("pasang_item", item_id, dari_stash):
		segarkan()

func _on_jual(item_id: String, dari_stash: bool) -> void:
	var r := _pastikan_rpg()
	if r != null and int(r.call("jual_item", item_id, dari_stash)) > 0:
		segarkan()

func _on_simpan_stash() -> void:
	var r := _pastikan_rpg()
	if r != null:
		r.call("pindahkan_tas_ke_stash")
		segarkan()
