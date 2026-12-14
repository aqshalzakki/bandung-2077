extends CanvasLayer
## Minimap cyberpunk pojok kanan atas berbasis data OpenStreetMap Bandung
## + kredit wajib "© OpenStreetMap contributors".
## Peta jalan & taman dirender ke satu tekstur ImageTexture di awal (hemat ~780 draw call).

const FONT_CYBER := preload("res://assets/fonts/ChakraPetch-Bold.ttf")
const FONT_MONO := preload("res://assets/fonts/ShareTechMono-Regular.ttf")

class KanvasMinimap extends Control:
	var jalan: Array = []
	var taman: Array = []
	var tanda: Array = []
	var pos_pemain := Vector3(18.0, 0.0, 7.5)
	var arah_yaw := 0.0
	var skala := 0.68 # piksel layar per meter (0.68 -> cakupan ~320 m)
	var zoom_jauh := false
	var peta_tex: ImageTexture
	var tex_pusat := Vector2.ZERO
	var tex_span := 1200.0
	var tex_px := 1024

	func bangkitkan_tekstur(bounds: Dictionary) -> void:
		if bounds.is_empty():
			return
		var bx0 := float(bounds.get("min_x", -550.0))
		var bx1 := float(bounds.get("max_x", 400.0))
		var bz0 := float(bounds.get("min_z", -300.0))
		var bz1 := float(bounds.get("max_z", 760.0))
		tex_pusat = Vector2((bx0 + bx1) * 0.5, (bz0 + bz1) * 0.5)
		tex_span = maxf(bx1 - bx0, bz1 - bz0) * 1.08

		var vp := SubViewport.new()
		vp.size = Vector2i(tex_px, tex_px)
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var c := Control.new()
		c.size = Vector2(tex_px, tex_px)
		vp.add_child(c)
		c.draw.connect(_gambar_statis.bind(c))
		add_child(vp)
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		if img != null:
			peta_tex = ImageTexture.create_from_image(img)
		vp.queue_free()

	func _gambar_statis(c: Control) -> void:
		var s := float(tex_px) / tex_span
		var asal := tex_pusat - Vector2(tex_span * 0.5, tex_span * 0.5)
		var to_tex := func(wx: float, wz: float) -> Vector2:
			return (Vector2(wx, wz) - asal) * s

		for pk in taman:
			var pts := PackedVector2Array()
			for p in pk:
				pts.append(to_tex.call(float(p[0]), float(p[1])))
			if pts.size() >= 3:
				c.draw_colored_polygon(pts, Color("296b47c8"))

		for r in jalan:
			var pts_raw: Array = r.get("pts", [])
			if pts_raw.size() < 2:
				continue
			var kls := str(r.get("kelas", ""))
			var lebar := maxf(1.5, float(r.get("lebar", 6.0)) * s)
			var col := Color("556d8c") if kls in ["primary", "secondary", "tertiary"] else Color("35455a")
			var pts := PackedVector2Array()
			for p in pts_raw:
				pts.append(to_tex.call(float(p[0]), float(p[1])))
			c.draw_polyline(pts, col, lebar, false)

		var core := PackedVector2Array([
			to_tex.call(-6.0, -27.0),
			to_tex.call(26.0, -27.0),
			to_tex.call(26.0, 30.0),
			to_tex.call(-6.0, 30.0),
		])
		c.draw_polyline(core + PackedVector2Array([core[0]]), Color("42fff0a8"), 2.0, false)

	func _draw() -> void:
		var uk := size
		var pusat := uk * 0.5
		draw_rect(Rect2(Vector2.ZERO, uk), Color("0c1320e2"), true)

		var s := 0.28 if zoom_jauh else skala
		if peta_tex != null:
			var asal := tex_pusat - Vector2(tex_span * 0.5, tex_span * 0.5)
			var top_left_w := Vector2(pos_pemain.x, pos_pemain.z) - pusat / s
			var uv_pos := (top_left_w - asal) * (float(tex_px) / tex_span)
			var uv_size := (uk / s) * (float(tex_px) / tex_span)
			draw_texture_rect_region(peta_tex, Rect2(Vector2.ZERO, uk), Rect2(uv_pos, uv_size))

		# Label penanda lokasi di sekitar pemain
		var to_map := func(wx: float, wz: float) -> Vector2:
			return pusat + Vector2(wx - pos_pemain.x, wz - pos_pemain.z) * s
		for t in tanda:
			var p: Array = t.get("pos", [0.0, 0.0])
			var mp: Vector2 = to_map.call(float(p[0]), float(p[1]))
			if Rect2(Vector2(6, 16), uk - Vector2(12, 24)).has_point(mp):
				draw_string(FONT_MONO, mp + Vector2(4, -2), str(t.get("nama", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("ffd27d"))

		# Panah pemain (menghadap arah kamera/kurir)
		var maju := Vector2(-sin(arah_yaw), -cos(arah_yaw))
		var kanan := Vector2(maju.y, -maju.x)
		var tri := PackedVector2Array([
			pusat + maju * 8.5,
			pusat - maju * 5.0 + kanan * 5.2,
			pusat - maju * 2.5,
			pusat - maju * 5.0 - kanan * 5.2,
		])
		draw_colored_polygon(tri, Color("42fff0"))
		draw_rect(Rect2(Vector2.ZERO, uk), Color("42fff0cc"), false, 2.0)

var kanvas: KanvasMinimap
var label_info: Label
var label_kredit: Label
var peta_osm: Node
var kurir: Node3D
var minimap_tampil := true

func _ready() -> void:
	layer = 5
	peta_osm = get_node_or_null("../Peta/PetaOSM")
	kurir = get_node_or_null("../Kurir") as Node3D

	var wadah := Control.new()
	wadah.name = "WadahMinimap"
	wadah.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	wadah.offset_left = -244
	wadah.offset_top = 20
	wadah.offset_right = -24
	wadah.offset_bottom = 276
	add_child(wadah)

	kanvas = KanvasMinimap.new()
	kanvas.name = "KanvasMinimap"
	kanvas.position = Vector2.ZERO
	kanvas.size = Vector2(220, 214)
	kanvas.clip_contents = true
	wadah.add_child(kanvas)

	label_info = Label.new()
	label_info.add_theme_font_override("font", FONT_MONO)
	label_info.add_theme_font_size_override("font_size", 10)
	label_info.modulate = Color("a8e8ff")
	label_info.position = Vector2(6, 4)
	wadah.add_child(label_info)

	label_kredit = Label.new()
	label_kredit.name = "KreditOSM"
	label_kredit.add_theme_font_override("font", FONT_CYBER)
	label_kredit.add_theme_font_size_override("font_size", 10)
	label_kredit.modulate = Color("d8e4f5d8")
	label_kredit.text = "© OpenStreetMap contributors  •  M Zoom"
	label_kredit.position = Vector2(-40, 218)
	label_kredit.size = Vector2(260, 20)
	label_kredit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	wadah.add_child(label_kredit)

	if peta_osm != null and peta_osm.has_method("data_peta"):
		var d: Dictionary = peta_osm.data_peta()
		kanvas.jalan = d.get("jalan_ringkas", [])
		kanvas.taman = d.get("taman_ringkas", [])
		kanvas.tanda = d.get("tanda", [])
		var bounds: Dictionary = d.get("meta", {}).get("bounds", {})
		kanvas.call_deferred("bangkitkan_tekstur", bounds)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_M and event.pressed and not event.echo:
		if not kanvas.zoom_jauh:
			kanvas.zoom_jauh = true
		else:
			kanvas.zoom_jauh = false
			minimap_tampil = not minimap_tampil
			kanvas.visible = minimap_tampil
		get_viewport().set_input_as_handled()

func _process(_dt: float) -> void:
	if not visible or kanvas == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var fwd := -cam.global_transform.basis.z
		kanvas.arah_yaw = atan2(-fwd.x, -fwd.z)
	if kurir != null and is_instance_valid(kurir):
		kanvas.pos_pemain = kurir.global_position
	elif cam != null:
		kanvas.pos_pemain = cam.global_position
	var j_chunk := int(peta_osm.jumlah_chunk_aktif()) if peta_osm != null and peta_osm.has_method("jumlah_chunk_aktif") else 0
	label_info.text = "BRAGA - ASIA AFRIKA  •  Chunk %d" % j_chunk
	kanvas.queue_redraw()
