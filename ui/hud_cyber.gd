extends CanvasLayer
## HUD cyberpunk terpusat: Lokasi & Waktu (kiri atas), Kesehatan (kiri bawah),
## Speedometer saat berkendara (kanan bawah), Petunjuk F1, Debug F3, dan Dialog.

const TEMA := preload("res://ui/tema_cyber.gd")
const PANEL := preload("res://ui/panel_chamfer.gd")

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

var root_ui: Control
var tema: Theme
var kurir: CharacterBody3D
var kualitas: Node
var cuaca: Node
var minimap_hud: Node

var panel_lokasi: MarginContainer
var lbl_lokasi: Label
var lbl_waktu: Label

var panel_hp: MarginContainer
var lbl_hp_nilai: Label
var bar_hp: BarSegmen
var kesehatan := 100

var panel_kecepatan: MarginContainer
var lbl_kecepatan: Label
var lbl_kecepatan_info: Label
var bar_kecepatan: BarSegmen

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
	bangun_kesehatan()
	bangun_kecepatan()
	bangun_petunjuk()
	bangun_debug()
	bangun_dialog()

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
			"LS Gerak · RB Lari · A Lompat · Y/△ Naik · D-Pad↑ Hujan · F1 Tutup" if gp
			else "WASD Gerak · Shift Lari · Spasi Lompat · E Kendaraan · H Hujan · M Peta · Esc Pause · F1 Tutup"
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
