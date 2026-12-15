extends Button
class_name TombolCyber
## Tombol menu bergaya cyberpunk dengan bingkai chamfered, glow halus saat hover/fokus,
## dan navigasi keyboard + mouse yang mulus.

const PANEL_SCRIPT := preload("res://ui/panel_chamfer.gd")

@export var aksen := Color("00E5FF")
@export var sorot_aktif := false:
	set(v):
		sorot_aktif = v
		_segarkan()

var _latar: MarginContainer
var _hover_t := 0.0

func _init(label_teks := "") -> void:
	if not label_teks.is_empty():
		text = label_teks
	theme_type_variation = &"TombolCyber"
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _ready() -> void:
	_latar = PANEL_SCRIPT.new()
	_latar.name = "LatarChamfer"
	_latar.show_behind_parent = true
	_latar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_latar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_latar.potong = 8.0
	_latar.tebal_tepi = 1.5
	_latar.glow = true
	_latar.aksen_kiri = false
	add_child(_latar)
	_segarkan()

func _process(dt: float) -> void:
	var aktif := is_hovered() or has_focus() or sorot_aktif
	var target := 1.0 if aktif else 0.0
	if not is_equal_approx(_hover_t, target):
		_hover_t = move_toward(_hover_t, target, dt * 8.0)
		_segarkan()

func _segarkan() -> void:
	if _latar == null:
		return
	var fokus := has_focus()
	var warna := Color("FFD23F") if (fokus and not sorot_aktif) else aksen
	var base := Color(0.031, 0.055, 0.106, 0.80)
	var hover := Color(0.055, 0.125, 0.215, 0.92)
	_latar.warna_latar = base.lerp(hover, _hover_t)
	_latar.warna_tepi = Color(warna.r, warna.g, warna.b, lerpf(0.42, 1.0, _hover_t))
	_latar.tebal_tepi = lerpf(1.2, 2.0, _hover_t)
	_latar.aksen_kiri = _hover_t > 0.25 or sorot_aktif
	_latar.glow = _hover_t > 0.1
	_latar.queue_redraw()
