extends CanvasLayer
## HUD cyberpunk terpusat: Lokasi & Waktu (kiri atas), Kesehatan (kiri bawah),
## Speedometer saat berkendara (kanan bawah), Petunjuk F1, Debug F3, dan Dialog.

const TEMA := preload("res://ui/tema_cyber.gd")
const PANEL := preload("res://ui/panel_chamfer.gd")
const INVENTORI := preload("res://ui/inventori_cyber.gd")
const FIXER_UI := preload("res://ui/fixer_cyber.gd")

class BarSegmen extends Control:
	var rasio := 1.0:
		set(v):
			rasio = clampf(v, 0.0, 1.0)
			queue_redraw()
	var warna_isi := Color("00E5FF"):
		set(v):
			warna_isi = v
			queue_redraw()
	var segmen := 10

	func _draw() -> void:
		var lebar := size.x
		var tinggi := size.y
		if lebar <= 4.0 or tinggi <= 2.0:
			return
		var celah := 3.0
		var w_seg := (lebar - celah * float(segmen - 1)) / float(segmen)
		var aktif := ceili(rasio * float(segmen) - 0.001)
		for i in segmen:
			var x := float(i) * (w_seg + celah)
			var r := Rect2(x, 0.0, w_seg, tinggi)
			var col := warna_isi if i < aktif else Color(0.10, 0.18, 0.28, 0.72)
			draw_rect(r, col, true)

class CrosshairCyber extends Control:
	var aktif := false:
		set(v):
			if aktif != v:
				aktif = v
				queue_redraw()
	var bloom := 0.0:
		set(v):
			if absf(bloom - v) > 0.005:
				bloom = v
				queue_redraw()
	var bidik := false:
		set(v):
			if bidik != v:
				bidik = v
				queue_redraw()
	var reload := false:
		set(v):
			if reload != v:
				reload = v
				queue_redraw()
	var rasio_reload := 0.0:
		set(v):
			if absf(rasio_reload - v) > 0.005:
				rasio_reload = v
				queue_redraw()
	var hitmarker := false:
		set(v):
			if hitmarker != v:
				hitmarker = v
				queue_redraw()
	var hitmarker_krit := false

	func _draw() -> void:
		if not aktif:
			return
		var c := size * 0.5
		var warna := Color("00E5FF", 0.92) if bidik else Color("E8F7FF", 0.72)
		var celah := (5.0 if bidik else 9.0) + bloom * 18.0
		var pjg := 8.0 if bidik else 6.0
		# Titik tengah
		draw_circle(c, 1.8, warna)
		if reload:
			draw_arc(c, 16.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(rasio_reload, 0.0, 1.0), 28, Color("FFD166", 0.95), 2.4, true)
			return
		# Empat garis bidik dinamis
		draw_line(c + Vector2(-celah - pjg, 0), c + Vector2(-celah, 0), warna, 1.8, true)
		draw_line(c + Vector2(celah, 0), c + Vector2(celah + pjg, 0), warna, 1.8, true)
		draw_line(c + Vector2(0, -celah - pjg), c + Vector2(0, -celah), warna, 1.8, true)
		draw_line(c + Vector2(0, celah), c + Vector2(0, celah + pjg), warna, 1.8, true)
		if hitmarker:
			var wh := Color("FF3B8D", 0.98) if hitmarker_krit else Color("FFD166", 0.95)
			for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				draw_line(c + s * 4.0, c + s * 11.0, wh, 2.2, true)

var root_ui: Control
var tema: Theme
var kurir: CharacterBody3D
var kualitas: Node
var cuaca: Node
var minimap_hud: Node

var panel_lokasi: MarginContainer
var lbl_lokasi: Label
var lbl_waktu: Label

var panel_misi: MarginContainer
var lbl_misi_judul: Label
var lbl_misi_detail: Label
var panel_deteksi: MarginContainer
var lbl_deteksi: Label
var bar_deteksi: ProgressBar

var panel_hp: MarginContainer
var lbl_hp_nilai: Label
var lbl_medkit: Label
var bar_hp: BarSegmen
var kesehatan := 100
var kilas_layar: ColorRect
var sisa_kilas := 0.0
var daftar_dmg_popup: Array[Dictionary] = []
var panel_toast: MarginContainer
var lbl_toast: Label
var sisa_toast := 0.0
var inventori: CanvasLayer
var fixer_ui: CanvasLayer

var panel_kecepatan: MarginContainer
var lbl_kecepatan: Label
var lbl_kecepatan_info: Label
var bar_kecepatan: BarSegmen

var panel_senjata: MarginContainer
var lbl_senjata_nama: Label
var lbl_senjata_tier: Label
var lbl_peluru: Label
var lbl_cadangan: Label
var bar_peluru: BarSegmen
var bar_dash: BarSegmen
var lbl_dash: Label
var crosshair: CrosshairCyber

var panel_petunjuk: MarginContainer
var lbl_petunjuk: Label
var sisa_petunjuk := 0.0
var petunjuk_terkunci := false
var pernah_petunjuk_jalan := false
var pernah_petunjuk_kend := false
var mengemudi_lalu := false

var panel_debug: MarginContainer
var lbl_debug: Label
var debug_aktif := false

var panel_dialog: MarginContainer
var lbl_pembicara: Label
var lbl_dialog: Label
var sisa_dialog := 0.0

var menit_malam := 21.0 * 60.0 + 30.0

func _ready() -> void:
	layer = 6
	add_to_group("hud_cyber")
	kurir = get_node_or_null("../Kurir") as CharacterBody3D
	kualitas = get_node_or_null("../Kualitas")
	cuaca = get_node_or_null("../Cuaca")
	minimap_hud = get_node_or_null("../MinimapHUD")

	tema = TEMA.dapatkan_tema()
	root_ui = Control.new()
	root_ui.name = "RootHudCyber"
	root_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ui.theme = tema
	add_child(root_ui)

	bangun_lokasi()
	bangun_misi()
	bangun_deteksi()
	bangun_kesehatan()
	bangun_kecepatan()
	bangun_senjata()
	bangun_crosshair()
	bangun_kilas_layar()
	bangun_toast()
	bangun_petunjuk()
	bangun_debug()
	bangun_dialog()
	inventori = INVENTORI.new()
	inventori.name = "InventoriCyber"
	add_child(inventori)
	fixer_ui = FIXER_UI.new()
	fixer_ui.name = "FixerCyber"
	add_child(fixer_ui)

	if get_tree().get_script() == null and "--tanpa-menu" not in OS.get_cmdline_user_args():
		# Petunjuk jalan kaki tampil sebentar setelah pemain masuk dari Menu Utama.
		pernah_petunjuk_jalan = false
	else:
		tampilkan_petunjuk_sebentar(5.0, false)

func bangun_lokasi() -> void:
	panel_lokasi = PANEL.new()
	panel_lokasi.name = "PanelLokasi"
	panel_lokasi.potong = 10.0
	panel_lokasi.warna_tepi = TEMA.CYAN
	panel_lokasi.aksen_kiri = true
	panel_lokasi.aturlah_margin(14, 16, 7, 7)
	panel_lokasi.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	panel_lokasi.offset_left = 18
	panel_lokasi.offset_top = 18
	root_ui.add_child(panel_lokasi)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 1)
	panel_lokasi.add_child(vbox)

	lbl_lokasi = Label.new()
	lbl_lokasi.theme_type_variation = &"JudulCyber"
	lbl_lokasi.text = "GANG BRAGA"
	vbox.add_child(lbl_lokasi)

	lbl_waktu = Label.new()
	lbl_waktu.theme_type_variation = &"DataKecil"
	lbl_waktu.add_theme_color_override("font_color", TEMA.CYAN)
	lbl_waktu.text = "21:30 WIB  ·  HUJAN"
	vbox.add_child(lbl_waktu)

func bangun_misi() -> void:
	panel_misi = PANEL.new()
	panel_misi.name = "PanelMisi"
	panel_misi.potong = 8.0
	panel_misi.warna_tepi = TEMA.CYAN
	panel_misi.aksen_kiri = true
	panel_misi.aturlah_margin(12, 14, 6, 6)
	panel_misi.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	panel_misi.offset_left = 18
	panel_misi.offset_top = 86
	panel_misi.custom_minimum_size = Vector2(260, 0)
	root_ui.add_child(panel_misi)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	panel_misi.add_child(vbox)

	lbl_misi_judul = Label.new()
	lbl_misi_judul.theme_type_variation = &"DataKecil"
	lbl_misi_judul.add_theme_color_override("font_color", TEMA.CYAN)
	lbl_misi_judul.text = "TEMUI FIXER KANG RAKA"
	vbox.add_child(lbl_misi_judul)

	lbl_misi_detail = Label.new()
	lbl_misi_detail.theme_type_variation = &"DataKecil"
	lbl_misi_detail.add_theme_color_override("font_color", TEMA.TEKS_REDUP)
	lbl_misi_detail.text = "Tekan E di Terminal Fixer Gang Braga"
	vbox.add_child(lbl_misi_detail)

func bangun_deteksi() -> void:
	panel_deteksi = PANEL.new()
	panel_deteksi.name = "PanelDeteksi"
	panel_deteksi.aturlah_margin(12, 12, 6, 6)
	panel_deteksi.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	panel_deteksi.offset_left = -140
	panel_deteksi.offset_right = 140
	panel_deteksi.offset_top = 18
	root_ui.add_child(panel_deteksi)
	var kotak := VBoxContainer.new()
	panel_deteksi.add_child(kotak)
	lbl_deteksi = Label.new()
	lbl_deteksi.theme_type_variation = &"DataKecil"
	lbl_deteksi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kotak.add_child(lbl_deteksi)
	bar_deteksi = ProgressBar.new()
	bar_deteksi.custom_minimum_size = Vector2(260, 6)
	bar_deteksi.show_percentage = false
	kotak.add_child(bar_deteksi)
	panel_deteksi.visible = false

func perbarui_deteksi() -> void:
	if kurir == null:
		return
	var jongkok := bool(kurir.get("mengendap"))
	var level := 0.0
	var status := "AMAN"
	var prioritas := 0
	var dekat := false
	for musuh in get_tree().get_nodes_in_group("penjaga_neon"):
		if not bool(musuh.get("hidup")) or kurir.global_position.distance_to(musuh.global_position) > 25.0:
			continue
		dekat = true
		level = maxf(level, float(musuh.get("kecurigaan")))
		var keadaan: int = musuh.get("keadaan")
		var p := 3 if keadaan == 2 else (2 if keadaan == 3 else (1 if keadaan == 1 else 0))
		if p > prioritas:
			prioritas = p
			status = ["AMAN", "CURIGA", "TERDETEKSI", "MENCARI"][keadaan]
	panel_deteksi.visible = not bool(kurir.get("sedang_mengemudi")) and (jongkok or dekat)
	lbl_deteksi.text = ("MENGENDAP" if jongkok else "BERDIRI · CTRL/LB CROUCH") + " // " + status
	lbl_deteksi.add_theme_color_override("font_color", Color("FF3B8D") if status == "TERDETEKSI" else (Color("FFD166") if level > 0.0 else Color("8de5ca")))
	bar_deteksi.value = level * 100.0

func bangun_kesehatan() -> void:
	panel_hp = PANEL.new()
	panel_hp.name = "PanelKesehatan"
	panel_hp.potong = 9.0
	panel_hp.warna_tepi = TEMA.CYAN
	panel_hp.aksen_kiri = true
	panel_hp.aturlah_margin(14, 14, 7, 8)
	panel_hp.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	panel_hp.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel_hp.offset_left = 18
	panel_hp.offset_bottom = -18
	root_ui.add_child(panel_hp)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	panel_hp.add_child(vbox)

	var baris := HBoxContainer.new()
	baris.add_theme_constant_override("separation", 14)
	vbox.add_child(baris)

	var lbl_tag := Label.new()
	lbl_tag.theme_type_variation = &"DataKecil"
	lbl_tag.add_theme_color_override("font_color", TEMA.CYAN)
	lbl_tag.text = "KESEHATAN"
	lbl_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	baris.add_child(lbl_tag)

	lbl_hp_nilai = Label.new()
	lbl_hp_nilai.theme_type_variation = &"JudulCyber"
	lbl_hp_nilai.text = "100"
	lbl_hp_nilai.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_hp_nilai.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	baris.add_child(lbl_hp_nilai)

	bar_hp = BarSegmen.new()
	bar_hp.custom_minimum_size = Vector2(148, 8)
	bar_hp.segmen = 10
	bar_hp.rasio = 1.0
	bar_hp.warna_isi = TEMA.CYAN
	vbox.add_child(bar_hp)

	lbl_medkit = Label.new()
	lbl_medkit.theme_type_variation = &"DataKecil"
	lbl_medkit.add_theme_color_override("font_color", Color("39E58C"))
	lbl_medkit.text = "MEDKIT [V]  x2"
	vbox.add_child(lbl_medkit)

func bangun_kecepatan() -> void:
	panel_kecepatan = PANEL.new()
	panel_kecepatan.name = "PanelKecepatan"
	panel_kecepatan.potong = 12.0
	panel_kecepatan.warna_tepi = TEMA.CYAN
	panel_kecepatan.aturlah_margin(16, 16, 6, 8)
	panel_kecepatan.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	panel_kecepatan.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel_kecepatan.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel_kecepatan.offset_right = -18
	panel_kecepatan.offset_bottom = -18
	panel_kecepatan.visible = false
	root_ui.add_child(panel_kecepatan)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	panel_kecepatan.add_child(vbox)

	var baris := HBoxContainer.new()
	baris.add_theme_constant_override("separation", 8)
	baris.alignment = BoxContainer.ALIGNMENT_END
	vbox.add_child(baris)

	lbl_kecepatan = Label.new()
	lbl_kecepatan.theme_type_variation = &"AngkaBesar"
	lbl_kecepatan.text = "0"
	lbl_kecepatan.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	baris.add_child(lbl_kecepatan)

	var lbl_unit := Label.new()
	lbl_unit.theme_type_variation = &"DataKecil"
	lbl_unit.text = "KM/J"
	lbl_unit.size_flags_vertical = Control.SIZE_SHRINK_END
	baris.add_child(lbl_unit)

	bar_kecepatan = BarSegmen.new()
	bar_kecepatan.custom_minimum_size = Vector2(156, 5)
	bar_kecepatan.segmen = 12
	bar_kecepatan.rasio = 0.0
	bar_kecepatan.warna_isi = TEMA.CYAN
	vbox.add_child(bar_kecepatan)

	lbl_kecepatan_info = Label.new()
	lbl_kecepatan_info.theme_type_variation = &"DataKecil"
	lbl_kecepatan_info.add_theme_color_override("font_color", TEMA.TEKS_REDUP)
	lbl_kecepatan_info.text = "MAKS 65 KM/J"
	lbl_kecepatan_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vbox.add_child(lbl_kecepatan_info)

func bangun_senjata() -> void:
	panel_senjata = PANEL.new()
	panel_senjata.name = "PanelSenjata"
	panel_senjata.potong = 12.0
	panel_senjata.warna_tepi = TEMA.CYAN
	panel_senjata.aturlah_margin(15, 15, 7, 8)
	panel_senjata.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	panel_senjata.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel_senjata.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel_senjata.offset_right = -18
	panel_senjata.offset_bottom = -18
	root_ui.add_child(panel_senjata)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	panel_senjata.add_child(vbox)

	var atas := HBoxContainer.new()
	atas.add_theme_constant_override("separation", 10)
	vbox.add_child(atas)

	lbl_senjata_nama = Label.new()
	lbl_senjata_nama.theme_type_variation = &"JudulCyber"
	lbl_senjata_nama.text = "KUJANG-9"
	atas.add_child(lbl_senjata_nama)

	lbl_senjata_tier = Label.new()
	lbl_senjata_tier.theme_type_variation = &"DataKecil"
	lbl_senjata_tier.add_theme_color_override("font_color", Color("39E58C"))
	lbl_senjata_tier.text = "UMUM"
	lbl_senjata_tier.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_senjata_tier.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_senjata_tier.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	atas.add_child(lbl_senjata_tier)

	var baris_ammo := HBoxContainer.new()
	baris_ammo.add_theme_constant_override("separation", 6)
	baris_ammo.alignment = BoxContainer.ALIGNMENT_END
	vbox.add_child(baris_ammo)

	lbl_peluru = Label.new()
	lbl_peluru.theme_type_variation = &"AngkaBesar"
	lbl_peluru.text = "12"
	baris_ammo.add_child(lbl_peluru)

	lbl_cadangan = Label.new()
	lbl_cadangan.theme_type_variation = &"DataKecil"
	lbl_cadangan.add_theme_color_override("font_color", TEMA.TEKS_REDUP)
	lbl_cadangan.text = "/ 72"
	lbl_cadangan.size_flags_vertical = Control.SIZE_SHRINK_END
	baris_ammo.add_child(lbl_cadangan)

	bar_peluru = BarSegmen.new()
	bar_peluru.custom_minimum_size = Vector2(158, 6)
	bar_peluru.segmen = 12
	bar_peluru.rasio = 1.0
	bar_peluru.warna_isi = TEMA.CYAN
	vbox.add_child(bar_peluru)

	var baris_dash := HBoxContainer.new()
	baris_dash.add_theme_constant_override("separation", 8)
	vbox.add_child(baris_dash)

	lbl_dash = Label.new()
	lbl_dash.theme_type_variation = &"DataKecil"
	lbl_dash.add_theme_color_override("font_color", TEMA.CYAN)
	lbl_dash.text = "DASH [C]"
	baris_dash.add_child(lbl_dash)

	bar_dash = BarSegmen.new()
	bar_dash.custom_minimum_size = Vector2(92, 5)
	bar_dash.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar_dash.segmen = 6
	bar_dash.rasio = 1.0
	bar_dash.warna_isi = TEMA.CYAN
	baris_dash.add_child(bar_dash)

func bangun_crosshair() -> void:
	crosshair = CrosshairCyber.new()
	crosshair.name = "CrosshairCyber"
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ui.add_child(crosshair)

func bangun_kilas_layar() -> void:
	kilas_layar = ColorRect.new()
	kilas_layar.name = "KilasLayar"
	kilas_layar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	kilas_layar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kilas_layar.color = Color(1.0, 0.12, 0.28, 0.0)
	root_ui.add_child(kilas_layar)

func bangun_toast() -> void:
	panel_toast = PANEL.new()
	panel_toast.name = "ToastLoot"
	panel_toast.potong = 8.0
	panel_toast.warna_tepi = Color("39E58C")
	panel_toast.aksen_kiri = true
	panel_toast.aturlah_margin(14, 14, 7, 7)
	panel_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	panel_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel_toast.offset_top = 74
	panel_toast.visible = false
	root_ui.add_child(panel_toast)

	lbl_toast = Label.new()
	lbl_toast.theme_type_variation = &"JudulCyber"
	lbl_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel_toast.add_child(lbl_toast)

func tampilkan_toast(teks: String, warna := Color("39E58C"), durasi := 2.4) -> void:
	if panel_toast == null or lbl_toast == null:
		return
	lbl_toast.text = teks
	lbl_toast.add_theme_color_override("font_color", warna)
	panel_toast.warna_tepi = warna
	panel_toast.visible = true
	panel_toast.modulate.a = 1.0
	sisa_toast = durasi

func atur_medkit(jumlah: int) -> void:
	if lbl_medkit != null:
		lbl_medkit.text = "MEDKIT [V]  x%d" % maxi(0, jumlah)
		lbl_medkit.add_theme_color_override("font_color", Color("39E58C") if jumlah > 0 else TEMA.TEKS_REDUP)

func kilas_luka() -> void:
	if kilas_layar != null:
		kilas_layar.color = Color(1.0, 0.12, 0.28, 0.28)
		sisa_kilas = 0.28

func kilas_pulih() -> void:
	if kilas_layar != null:
		kilas_layar.color = Color(0.10, 0.95, 0.72, 0.20)
		sisa_kilas = 0.25

func tampilkan_damage(pos_dunia: Vector3, nilai: int, kritis := false) -> void:
	var lbl := Label.new()
	lbl.theme_type_variation = &"JudulCyber" if kritis else &"DataKecil"
	lbl.text = ("%d CRIT!" % nilai) if kritis else ("%d" % nilai)
	lbl.add_theme_color_override("font_color", Color("FFD166") if kritis else Color("FFFFFF"))
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08, 0.95))
	lbl.add_theme_constant_override("outline_size", 4 if kritis else 3)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ui.add_child(lbl)
	daftar_dmg_popup.append({
		"lbl": lbl,
		"pos": pos_dunia + Vector3(randf_range(-0.18, 0.18), 0.0, randf_range(-0.18, 0.18)),
		"sisa": 0.78 if kritis else 0.58,
		"dur": 0.78 if kritis else 0.58,
		"naik": 0.95 if kritis else 0.72,
	})

func bangun_petunjuk() -> void:
	panel_petunjuk = PANEL.new()
	panel_petunjuk.name = "PanelPetunjuk"
	panel_petunjuk.potong = 8.0
	panel_petunjuk.warna_tepi = TEMA.KUNING
	panel_petunjuk.aturlah_margin(12, 12, 6, 6)
	panel_petunjuk.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel_petunjuk.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel_petunjuk.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel_petunjuk.offset_bottom = -18
	panel_petunjuk.visible = false
	root_ui.add_child(panel_petunjuk)

	lbl_petunjuk = Label.new()
	lbl_petunjuk.theme_type_variation = &"DataKecil"
	lbl_petunjuk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel_petunjuk.add_child(lbl_petunjuk)

func bangun_debug() -> void:
	panel_debug = PANEL.new()
	panel_debug.name = "PanelDebug"
	panel_debug.potong = 8.0
	panel_debug.warna_tepi = TEMA.KUNING
	panel_debug.aturlah_margin(12, 12, 6, 7)
	panel_debug.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel_debug.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel_debug.offset_right = -18
	panel_debug.offset_top = 198
	panel_debug.visible = false
	root_ui.add_child(panel_debug)

	lbl_debug = Label.new()
	lbl_debug.theme_type_variation = &"DataKecil"
	lbl_debug.add_theme_color_override("font_color", TEMA.KUNING)
	lbl_debug.text = "DEBUG  //  F3\nFPS  --  |  -- ms"
	panel_debug.add_child(lbl_debug)

func bangun_dialog() -> void:
	panel_dialog = PANEL.new()
	panel_dialog.name = "DialogCyber"
	panel_dialog.potong = 12.0
	panel_dialog.warna_tepi = TEMA.CYAN
	panel_dialog.aksen_kiri = true
	panel_dialog.aturlah_margin(18, 18, 11, 11)
	panel_dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel_dialog.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel_dialog.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel_dialog.offset_bottom = -24
	panel_dialog.custom_minimum_size = Vector2(560, 0)
	panel_dialog.visible = false
	root_ui.add_child(panel_dialog)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel_dialog.add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	vbox.add_child(header)

	lbl_pembicara = Label.new()
	lbl_pembicara.theme_type_variation = &"Sorotan"
	lbl_pembicara.text = "NARASUMBER"
	header.add_child(lbl_pembicara)

	var lbl_trans := Label.new()
	lbl_trans.theme_type_variation = &"DataKecil"
	lbl_trans.add_theme_color_override("font_color", TEMA.CYAN)
	lbl_trans.text = "// TRANSMISI LOKAL"
	lbl_trans.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_trans.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_trans.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(lbl_trans)

	var garis := ColorRect.new()
	garis.color = Color(TEMA.CYAN, 0.45)
	garis.custom_minimum_size = Vector2(0, 1)
	vbox.add_child(garis)

	lbl_dialog = Label.new()
	lbl_dialog.theme_type_variation = &"TeksDialog"
	lbl_dialog.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_dialog.custom_minimum_size = Vector2(520, 0)
	lbl_dialog.text = ""
	vbox.add_child(lbl_dialog)

	var footer := Label.new()
	footer.theme_type_variation = &"DataKecil"
	footer.add_theme_color_override("font_color", TEMA.CYAN)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	footer.text = "[E / KLIK] LANJUT"
	vbox.add_child(footer)

func _unhandled_input(event: InputEvent) -> void:
	if panel_dialog.visible:
		var tutup := false
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_E, KEY_ENTER, KEY_SPACE]:
			tutup = true
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			tutup = true
		if tutup:
			tutup_dialog()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1:
			toggle_petunjuk()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F3:
			toggle_debug()
			get_viewport().set_input_as_handled()

func toggle_debug() -> void:
	debug_aktif = not debug_aktif
	panel_debug.visible = debug_aktif

func toggle_petunjuk() -> void:
	petunjuk_terkunci = not petunjuk_terkunci
	if petunjuk_terkunci:
		perbarui_teks_petunjuk(bool(kurir.get("sedang_mengemudi")) if kurir != null else false)
		panel_petunjuk.visible = true
		panel_petunjuk.modulate.a = 1.0
	else:
		sisa_petunjuk = 0.0
		panel_petunjuk.visible = false

func tampilkan_petunjuk_sebentar(durasi := 5.0, mengemudi := false) -> void:
	perbarui_teks_petunjuk(mengemudi)
	sisa_petunjuk = durasi
	panel_petunjuk.visible = not panel_dialog.visible
	panel_petunjuk.modulate.a = 1.0

func perbarui_teks_petunjuk(mengemudi: bool) -> void:
	var gp := kurir != null and bool(kurir.get("pakai_gamepad"))
	if mengemudi:
		lbl_petunjuk.text = (
			"RT/LT Gas-Rem · LS Setir · A Rem · B Klakson · Y/△ Turun · F1 Tutup" if gp
			else "W/S Gas-Rem · A/D Setir · Spasi Rem · F Klakson · E Turun · F1 Tutup"
		)
	else:
		lbl_petunjuk.text = (
			"LS Gerak · RB Lari · LB Crouch · LT Bidik · RT Tembak · X Reload · B Dash · Y/△ Naik · F1 Tutup" if gp
			else "WASD Gerak · Ctrl Crouch · RMB Bidik · LMB Tembak · R Reload · C Dash · V Medkit · Tab Inventori · E Interaksi"
		)

func atur_kesehatan(nilai: int) -> void:
	kesehatan = clampi(nilai, 0, 100)
	lbl_hp_nilai.text = "%d" % kesehatan
	var warna := TEMA.CYAN if kesehatan > 65 else (TEMA.KUNING if kesehatan >= 35 else TEMA.MAGENTA)
	bar_hp.rasio = float(kesehatan) / 100.0
	bar_hp.warna_isi = warna
	panel_hp.warna_tepi = warna

func tampilkan_dialog(pembicara: String, teks: String, aksen := TEMA.CYAN, durasi := 0.0) -> void:
	lbl_pembicara.text = pembicara.to_upper()
	lbl_dialog.text = teks
	panel_dialog.warna_tepi = aksen
	panel_dialog.visible = true
	sisa_dialog = durasi
	if panel_petunjuk.visible:
		panel_petunjuk.visible = false

func tutup_dialog() -> void:
	panel_dialog.visible = false
	sisa_dialog = 0.0

func mulai_bermain() -> void:
	visible = true
	if not pernah_petunjuk_jalan:
		pernah_petunjuk_jalan = true
		tampilkan_petunjuk_sebentar(5.0, false)

func _process(dt: float) -> void:
	if not visible:
		return
	menit_malam = fmod(menit_malam + dt * 0.25, 1440.0)
	var jam := floori(menit_malam / 60.0)
	var mnt := floori(menit_malam) % 60
	var hujan_str := "HUJAN" if (cuaca != null and bool(cuaca.get("aktif_hujan"))) else "CERAH"
	lbl_waktu.text = "%02d:%02d WIB  ·  %s" % [jam, mnt, hujan_str]

	if minimap_hud != null and kurir != null:
		var k_pos := kurir.global_position
		lbl_lokasi.text = str(minimap_hud.call("nama_kawasan_aktif", k_pos))

	var mengemudi := kurir != null and bool(kurir.get("sedang_mengemudi"))
	if mengemudi and not mengemudi_lalu:
		if not pernah_petunjuk_kend:
			pernah_petunjuk_kend = true
			tampilkan_petunjuk_sebentar(5.0, true)
		elif petunjuk_terkunci:
			perbarui_teks_petunjuk(true)
	elif not mengemudi and mengemudi_lalu and petunjuk_terkunci:
		perbarui_teks_petunjuk(false)
	mengemudi_lalu = mengemudi

	perbarui_kecepatan(mengemudi)
	perbarui_senjata(mengemudi)
	perbarui_misi()
	perbarui_deteksi()
	perbarui_popup_damage(dt)
	perbarui_petunjuk_timer(dt)

	if panel_dialog.visible and sisa_dialog > 0.0:
		sisa_dialog -= dt
		if sisa_dialog <= 0.0:
			tutup_dialog()

	if debug_aktif:
		perbarui_debug()

func perbarui_kecepatan(mengemudi: bool) -> void:
	if not mengemudi:
		panel_kecepatan.visible = false
		return
	var aktif_v: RigidBody3D = null
	for v_item in get_tree().get_nodes_in_group("kendaraan_kendarai"):
		var v := v_item as RigidBody3D
		if v != null and bool(v.get("dikendarai")):
			aktif_v = v
			break
	if aktif_v == null:
		panel_kecepatan.visible = false
		return
	panel_kecepatan.visible = true
	var v_horiz := Vector2(aktif_v.linear_velocity.x, aktif_v.linear_velocity.z).length()
	var kmh := roundi(v_horiz * 3.6)
	var batas_v := float(aktif_v.call("batas_kecepatan"))
	var kmh_maks := maxi(1, roundi(batas_v * 3.6))
	var rasio := clampf(float(kmh) / float(kmh_maks), 0.0, 1.0)
	var kerusakan: Node = aktif_v.get("kerusakan")
	var kondisi := "" if kerusakan == null else str(kerusakan.call("nama_kondisi"))
	var rusak_berat := kondisi.to_upper().contains("BERAT") or kondisi.to_upper().contains("KRITIS") or kondisi.to_upper().contains("PARAH")
	var warna := TEMA.MAGENTA if rusak_berat else (TEMA.KUNING if rasio > 0.85 else TEMA.CYAN)

	lbl_kecepatan.text = "%d" % kmh
	lbl_kecepatan.add_theme_color_override("font_color", warna)
	panel_kecepatan.warna_tepi = warna
	bar_kecepatan.rasio = rasio
	bar_kecepatan.warna_isi = warna
	lbl_kecepatan_info.text = ("MAKS %d KM/J · %s" % [kmh_maks, kondisi.to_upper()]) if not kondisi.is_empty() else ("MAKS %d KM/J" % kmh_maks)
	lbl_kecepatan_info.add_theme_color_override("font_color", TEMA.MAGENTA if not kondisi.is_empty() else TEMA.TEKS_REDUP)

func perbarui_senjata(mengemudi: bool) -> void:
	if panel_senjata == null or crosshair == null:
		return
	var st: Node = kurir.get("sistem_tembak") if kurir != null else null
	if mengemudi or st == null:
		panel_senjata.visible = false
		crosshair.aktif = false
		return
	panel_senjata.visible = true
	var info: Dictionary = st.call("info_hud")
	var peluru := int(info["peluru"])
	var kap := maxi(1, int(info["kapasitas"]))
	var cad := int(info["cadangan"])
	var rel := bool(info["reload"])
	var warna_tier: Color = info["warna_tier"]

	lbl_senjata_nama.text = str(info["nama"])
	lbl_senjata_tier.text = str(info["tier"])
	lbl_senjata_tier.add_theme_color_override("font_color", warna_tier)
	lbl_peluru.text = "REL" if rel else "%d" % peluru
	lbl_cadangan.text = "/ %d" % cad

	var warna_ammo := TEMA.KUNING if rel else (TEMA.MAGENTA if peluru <= 3 else TEMA.CYAN)
	lbl_peluru.add_theme_color_override("font_color", warna_ammo)
	bar_peluru.segmen = clampi(kap, 4, 16)
	bar_peluru.rasio = float(info["rasio_reload"]) if rel else (float(peluru) / float(kap))
	bar_peluru.warna_isi = warna_ammo
	panel_senjata.warna_tepi = warna_ammo

	var r_dash := float(info["rasio_dash"])
	bar_dash.rasio = r_dash
	bar_dash.warna_isi = TEMA.CYAN if r_dash >= 0.99 else TEMA.KUNING
	lbl_dash.text = "DASH [C]" if r_dash >= 0.99 else "ISI ULANG"

	crosshair.aktif = bool(info["siaga"]) or bool(info["bidik"]) or rel
	crosshair.bidik = bool(info["bidik"])
	crosshair.bloom = float(info["bloom"])
	crosshair.reload = rel
	crosshair.rasio_reload = float(info["rasio_reload"])
	crosshair.hitmarker = bool(info["hitmarker"])
	crosshair.hitmarker_krit = bool(info["hitmarker_krit"])

func perbarui_misi() -> void:
	if panel_misi == null:
		return
	var daftar := get_tree().get_nodes_in_group("sistem_gig")
	if daftar.is_empty():
		panel_misi.visible = false
		return
	var g: Node = daftar[0]
	if not g.has_method("info_misi"):
		panel_misi.visible = false
		return
	var info: Dictionary = g.call("info_misi")
	panel_misi.visible = true
	var w: Color = info["warna"]
	panel_misi.warna_tepi = w
	lbl_misi_judul.add_theme_color_override("font_color", w)
	lbl_misi_judul.text = "%s  ·  %d m" % [str(info["judul"]), int(info["jarak"])]
	lbl_misi_detail.text = str(info["detail"])

func perbarui_popup_damage(dt: float) -> void:
	if sisa_kilas > 0.0 and kilas_layar != null:
		sisa_kilas = maxf(0.0, sisa_kilas - dt)
		kilas_layar.color.a = clampf(sisa_kilas / 0.28, 0.0, 1.0) * 0.28
	if sisa_toast > 0.0 and panel_toast != null:
		sisa_toast = maxf(0.0, sisa_toast - dt)
		panel_toast.visible = sisa_toast > 0.01
		panel_toast.modulate.a = clampf(sisa_toast / 0.5, 0.0, 1.0)
	var cam := get_viewport().get_camera_3d()
	for i in range(daftar_dmg_popup.size() - 1, -1, -1):
		var item: Dictionary = daftar_dmg_popup[i]
		var lbl := item["lbl"] as Label
		var sisa := float(item["sisa"]) - dt
		item["sisa"] = sisa
		if sisa <= 0.0 or not is_instance_valid(lbl):
			if is_instance_valid(lbl):
				lbl.queue_free()
			daftar_dmg_popup.remove_at(i)
			continue
		var pos_w: Vector3 = (item["pos"] as Vector3) + Vector3(0.0, float(item["naik"]) * dt, 0.0)
		item["pos"] = pos_w
		if cam != null and not cam.is_position_behind(pos_w):
			lbl.visible = true
			var layar := cam.unproject_position(pos_w)
			lbl.position = layar - lbl.size * 0.5
			lbl.modulate.a = clampf(sisa / (float(item["dur"]) * 0.45), 0.0, 1.0)
		else:
			lbl.visible = false

func perbarui_petunjuk_timer(dt: float) -> void:
	if panel_dialog.visible:
		panel_petunjuk.visible = false
		return
	if petunjuk_terkunci:
		panel_petunjuk.visible = true
		panel_petunjuk.modulate.a = 1.0
		return
	if sisa_petunjuk > 0.0:
		sisa_petunjuk = maxf(0.0, sisa_petunjuk - dt)
		panel_petunjuk.visible = sisa_petunjuk > 0.01
		panel_petunjuk.modulate.a = clampf(sisa_petunjuk / 0.65, 0.0, 1.0)
	else:
		panel_petunjuk.visible = false

func perbarui_debug() -> void:
	var fps := Engine.get_frames_per_second()
	var ms := 1000.0 / maxf(1.0, float(fps))
	var preset := "Sedang"
	if kualitas != null:
		var nama_arr: Array = kualitas.get("NAMA")
		var idx := int(kualitas.get("aktif"))
		if idx >= 0 and idx < nama_arr.size():
			preset = str(nama_arr[idx]).capitalize()
	var draw := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var obj := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	lbl_debug.text = "DEBUG // F3  (F4 Preset)\n%s  ·  %d FPS  ·  %.1f ms\nDraw %d  ·  Objek %d" % [preset, fps, ms, draw, obj]
