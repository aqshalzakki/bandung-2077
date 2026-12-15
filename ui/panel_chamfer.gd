extends MarginContainer
class_name PanelChamfer
## Panel bergaya cyberpunk dengan sudut terpotong (chamfer), garis tepi 1-2 px,
## dan glow tipis di sekeliling bingkai.

@export var warna_latar := Color(0.031, 0.055, 0.106, 0.80):
	set(v):
		warna_latar = v
		queue_redraw()
@export var warna_tepi := Color("00E5FF"):
	set(v):
		warna_tepi = v
		queue_redraw()
@export var tebal_tepi := 1.5:
	set(v):
		tebal_tepi = v
		queue_redraw()
@export var potong := 10.0:
	set(v):
		potong = v
		queue_redraw()
@export var glow := true:
	set(v):
		glow = v
		queue_redraw()
@export var aksen_kiri := false:
	set(v):
		aksen_kiri = v
		queue_redraw()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	aturlah_margin(12, 12, 8, 8)

func aturlah_margin(kiri: int, kanan: int, atas: int, bawah: int) -> void:
	add_theme_constant_override("margin_left", kiri)
	add_theme_constant_override("margin_right", kanan)
	add_theme_constant_override("margin_top", atas)
	add_theme_constant_override("margin_bottom", bawah)

func _poligon_chamfer(rect: Rect2, c_besar: float, c_kecil: float) -> PackedVector2Array:
	var x0 := rect.position.x
	var y0 := rect.position.y
	var x1 := rect.end.x
	var y1 := rect.end.y
	var cb := minf(c_besar, minf(rect.size.x, rect.size.y) * 0.42)
	var ck := minf(c_kecil, minf(rect.size.x, rect.size.y) * 0.25)
	return PackedVector2Array([
		Vector2(x0 + cb, y0),
		Vector2(x1 - ck, y0),
		Vector2(x1, y0 + ck),
		Vector2(x1, y1 - cb),
		Vector2(x1 - cb, y1),
		Vector2(x0 + ck, y1),
		Vector2(x0, y1 - ck),
		Vector2(x0, y0 + cb),
	])

func _draw() -> void:
	if size.x < 4.0 or size.y < 4.0:
		return
	var r := Rect2(Vector2.ZERO, size)
	var c_kecil := minf(potong * 0.35, 4.0)

	if glow:
		for lapis in [[5.0, 0.06], [2.5, 0.14]]:
			var pad: float = lapis[0]
			var pts_g := _poligon_chamfer(r.grow(pad), potong + pad * 0.6, c_kecil + pad * 0.3)
			pts_g.append(pts_g[0])
			draw_polyline(pts_g, Color(warna_tepi.r, warna_tepi.g, warna_tepi.b, float(lapis[1])), 2.0, true)

	var pts := _poligon_chamfer(r, potong, c_kecil)
	draw_colored_polygon(pts, warna_latar)

	var batas := pts.duplicate()
	batas.append(pts[0])
	draw_polyline(batas, warna_tepi, tebal_tepi, true)

	if aksen_kiri:
		var p_atas := r.position.y + potong + 2.0
		var p_bawah := r.end.y - c_kecil - 2.0
		if p_bawah > p_atas:
			draw_line(Vector2(r.position.x + 2.0, p_atas), Vector2(r.position.x + 2.0, p_bawah), warna_tepi, 2.5, true)
