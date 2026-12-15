extends RefCounted
class_name TemaCyber
## Satu sumber Theme, palet warna, dan skala ukuran teks untuk seluruh UI cyberpunk.

const JALUR_TEMA := "res://ui/tema_cyber.tres"

const LATAR_PANEL := Color(0.031, 0.055, 0.106, 0.80) # Hitam kebiruan 80% opak
const LATAR_TOMBOL := Color(0.031, 0.055, 0.106, 0.84)
const LATAR_TOMBOL_HOVER := Color(0.051, 0.110, 0.188, 0.92)
const CYAN := Color("00E5FF")
const MAGENTA := Color("FF2E93")
const KUNING := Color("FFD23F")
const TEKS := Color("E8F6FF")
const TEKS_REDUP := Color("8CA9BF")
const BAYANGAN_TEKS := Color(0.0, 0.0, 0.0, 0.88)

const FONT_JUDUL := preload("res://assets/fonts/Rajdhani-Bold.ttf")
const FONT_TEKS := preload("res://assets/fonts/Exo2-Regular.ttf")
const FONT_TEKS_TEBAL := preload("res://assets/fonts/Exo2-SemiBold.ttf")
const FONT_MONO := preload("res://assets/fonts/ShareTechMono-Regular.ttf")

const SKALA_TEKS := [0.85, 1.0, 1.20]
const NAMA_SKALA := ["Kecil", "Sedang", "Besar"]

static var _cache_tema: Theme

static func dapatkan_tema() -> Theme:
	if _cache_tema == null:
		if ResourceLoader.exists(JALUR_TEMA):
			_cache_tema = load(JALUR_TEMA) as Theme
		if _cache_tema == null:
			_cache_tema = buat_tema(1.0)
	return _cache_tema

static func buat_tema(skala := 1.0) -> Theme:
	var t := Theme.new()
	t.default_font = FONT_TEKS
	t.default_font_size = roundi(14.0 * skala)

	for var_nama in ["JudulCyber", "JudulMenu", "AngkaBesar", "DataKecil", "Peringatan", "Sorotan", "TeksDialog"]:
		t.set_type_variation(var_nama, "Label")

	terapkan_skala(t, skala)
	return t

static func terapkan_skala(t: Theme, skala: float) -> void:
	if t == null:
		return
	t.default_font = FONT_TEKS
	t.default_font_size = roundi(14.0 * skala)

	# Label dasar + drop shadow untuk keterbacaan di atas neon
	t.set_font("font", "Label", FONT_TEKS)
	t.set_font_size("font_size", "Label", roundi(14.0 * skala))
	t.set_color("font_color", "Label", TEKS)
	t.set_color("font_shadow_color", "Label", BAYANGAN_TEKS)
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 2)
	t.set_constant("shadow_outline_size", "Label", 3)

	var variasi := [
		["JudulCyber", FONT_JUDUL, 20.0, TEKS],
		["JudulMenu", FONT_JUDUL, 48.0, TEKS],
		["AngkaBesar", FONT_JUDUL, 44.0, CYAN],
		["DataKecil", FONT_MONO, 11.0, TEKS],
		["Peringatan", FONT_TEKS_TEBAL, 13.0, MAGENTA],
		["Sorotan", FONT_JUDUL, 16.0, KUNING],
		["TeksDialog", FONT_TEKS, 15.0, TEKS],
	]
	for item in variasi:
		var nama: String = item[0]
		t.set_font("font", nama, item[1])
		t.set_font_size("font_size", nama, maxi(9, roundi(float(item[2]) * skala)))
		t.set_color("font_color", nama, item[3])
		t.set_color("font_shadow_color", nama, BAYANGAN_TEKS)
		t.set_constant("shadow_offset_x", nama, 1)
		t.set_constant("shadow_offset_y", nama, 2)
		t.set_constant("shadow_outline_size", nama, 3)

	# Tombol dasar + Type Variation TombolCyber
	for b_type in ["Button", "TombolCyber"]:
		if b_type != "Button":
			t.set_type_variation(b_type, "Button")
		t.set_font("font", b_type, FONT_TEKS_TEBAL)
		t.set_font_size("font_size", b_type, roundi(15.0 * skala))
		t.set_color("font_color", b_type, TEKS)
		t.set_color("font_hover_color", b_type, CYAN)
		t.set_color("font_focus_color", b_type, KUNING)
		t.set_color("font_pressed_color", b_type, TEKS)
		t.set_color("font_outline_color", b_type, BAYANGAN_TEKS)
		t.set_constant("outline_size", b_type, 2)
		for st_nama in ["normal", "hover", "pressed", "focus", "disabled"]:
			if b_type == "TombolCyber":
				var sb_kosong := StyleBoxEmpty.new()
				sb_kosong.content_margin_left = 18.0
				sb_kosong.content_margin_right = 18.0
				sb_kosong.content_margin_top = 9.0
				sb_kosong.content_margin_bottom = 9.0
				t.set_stylebox(st_nama, b_type, sb_kosong)
			else:
				var sb := StyleBoxFlat.new()
				sb.bg_color = LATAR_TOMBOL_HOVER if st_nama in ["hover", "pressed"] else LATAR_TOMBOL
				sb.set_corner_radius_all(3)
				sb.border_width_left = 2
				sb.border_width_top = 1
				sb.border_width_right = 1
				sb.border_width_bottom = 1
				sb.border_color = KUNING if st_nama == "focus" else (CYAN if st_nama in ["hover", "pressed"] else Color(CYAN, 0.45))
				sb.content_margin_left = 14.0
				sb.content_margin_right = 14.0
				sb.content_margin_top = 7.0
				sb.content_margin_bottom = 7.0
				t.set_stylebox(st_nama, b_type, sb)
