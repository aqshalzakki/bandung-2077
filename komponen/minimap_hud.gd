extends CanvasLayer
## Minimap cyberpunk pojok kanan atas berbasis data OpenStreetMap Bandung
## Peta jalan & taman dirender ke satu tekstur ImageTexture di awal (hemat ~780 draw call).

const FONT_MONO := preload("res://assets/fonts/ShareTechMono-Regular.ttf")
const TEMA := preload("res://ui/tema_cyber.gd")
const PANEL := preload("res://ui/panel_chamfer.gd")

class KanvasMinimap extends Control:
	var jalan: Array = []
	var taman: Array = []
	var tanda: Array = []
	var pos_pemain := Vector3(18.0, 0.0, 7.5)
	var arah_yaw := 0.0
	var skala := 0.56 # piksel layar per meter (0.56 pada 172 px -> cakupan ~307 m)
	var zoom_jauh := false
	var target_misi_aktif := false
	var pos_target_misi := Vector3.ZERO
	var warna_target_misi := Color("FFD166")
	var peta_tex: ImageTexture
	var tex_pusat := Vector2.ZERO
	var tex_span := 1200.0
	var tex_px := 1536

	func bangkitkan_tekstur(bounds: Dictionary) -> void:
		if bounds.is_empty():
			return
		var bx0 := float(bounds.get("min_x", -550.0))
		var bx1 := float(bounds.get("max_x", 400.0))
		var bz0 := float(bounds.get("min_z", -300.0))
		var bz1 := float(bounds.get("max_z", 760.0))
		tex_pusat = Vector2((bx0 + bx1) * 0.5, (bz0 + bz1) * 0.5)
		tex_span = maxf(1.0, maxf(bx1 - bx0, bz1 - bz0)) * 1.08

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
		var pemain := Vector2(pos_pemain.x, pos_pemain.z)
		var fokus := tex_pusat if zoom_jauh else pemain
		draw_rect(Rect2(Vector2.ZERO, uk), TEMA.LATAR_PANEL, true)

		var s := (uk.y - 24.0) / tex_span if zoom_jauh else skala
		if peta_tex != null:
			var asal := tex_pusat - Vector2(tex_span * 0.5, tex_span * 0.5)
			var top_left_w := fokus - pusat / s
			var uv_pos := (top_left_w - asal) * (float(tex_px) / tex_span)
			var uv_size := (uk / s) * (float(tex_px) / tex_span)
			draw_texture_rect_region(peta_tex, Rect2(Vector2.ZERO, uk), Rect2(uv_pos, uv_size))

		# Label penanda lokasi di sekitar pemain
		var to_map := func(wx: float, wz: float) -> Vector2:
			return pusat + (Vector2(wx, wz) - fokus) * s
		var wilayah_label: Array[Rect2] = []
		for t in tanda:
			var p: Array = t.get("pos", [0.0, 0.0])
			var mp: Vector2 = to_map.call(float(p[0]), float(p[1]))
			var nama := str(t.get("nama", ""))
			var lebar := FONT_MONO.get_string_size(nama, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			var kiri := clampf(mp.x + 4.0, 6.0, uk.x - lebar - 6.0)
			if not Rect2(Vector2(4, 20), uk - Vector2(8, 24)).has_point(mp):
				continue
			draw_circle(mp, 1.8, TEMA.KUNING)
			for geser in [0.0, 11.0, -11.0]:
				var atas: float = mp.y - 10.0 + geser
				var label := Rect2(Vector2(kiri, atas), Vector2(lebar + 3.0, 11.0))
				if atas < 20.0 or label.end.y > uk.y - 4.0:
					continue
				if wilayah_label.any(func(r: Rect2) -> bool: return r.intersects(label)):
					continue
				wilayah_label.append(label)
				draw_string_outline(FONT_MONO, Vector2(kiri, atas + 8.5), nama, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 2, TEMA.BAYANGAN_TEKS)
				draw_string(FONT_MONO, Vector2(kiri, atas + 8.5), nama, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, TEMA.KUNING)
				break

		# Penanda tujuan Gig / Ekstraksi (berkedip, tertahan di tepi peta jika jauh)
		if target_misi_aktif:
			var pt_m: Vector2 = to_map.call(pos_target_misi.x, pos_target_misi.z).clamp(Vector2(8, 22), uk - Vector2(8, 8))
			var denyut := 4.5 + sin(float(Time.get_ticks_msec()) * 0.008) * 2.0
			draw_arc(pt_m, denyut, 0.0, TAU, 16, warna_target_misi, 1.6, true)
			draw_circle(pt_m, 2.8, warna_target_misi)

		# Panah pemain (menghadap arah kamera/kurir)
		var maju := Vector2(-sin(arah_yaw), -cos(arah_yaw))
		var kanan := Vector2(maju.y, -maju.x)
		var panah := (pusat + (pemain - fokus) * s).clamp(Vector2(7, 22), uk - Vector2(7, 7))
		var tri := PackedVector2Array([
			panah + maju * 7.0,
			panah - maju * 4.2 + kanan * 4.2,
			panah - maju * 2.0,
			panah - maju * 4.2 - kanan * 4.2,
		])
		draw_colored_polygon(tri, TEMA.CYAN)
		draw_rect(Rect2(Vector2.ZERO, uk), Color(TEMA.CYAN, 0.45), false, 1.0)
		var sudut := TEMA.CYAN
		for jalur in [
			[Vector2(1.0, 11.0), Vector2(1.0, 1.0), Vector2(11.0, 1.0)],
			[Vector2(uk.x - 11.0, 1.0), Vector2(uk.x - 1.0, 1.0), Vector2(uk.x - 1.0, 11.0)],
			[Vector2(1.0, uk.y - 11.0), Vector2(1.0, uk.y - 1.0), Vector2(11.0, uk.y - 1.0)],
			[Vector2(uk.x - 11.0, uk.y - 1.0), Vector2(uk.x - 1.0, uk.y - 1.0), Vector2(uk.x - 1.0, uk.y - 11.0)],
		]:
			draw_polyline(PackedVector2Array(jalur), sudut, 2.0, false)

var kanvas: KanvasMinimap
var label_info: Label
var peta_osm: Node
var kurir: Node3D
var wadah: Control
var banner: MarginContainer
var label_banner: Label
var mode := 0
var kawasan_aktif := ""
var sisa_banner := 0.0
var jeda_banner := 0.0
const RINGKAS_KAWASAN := {
	"Alun-Alun Kota Bandung": "ALUN-ALUN BANDUNG",
	"Jalan Asia Afrika": "JL. ASIA AFRIKA",
	"Gedung Merdeka": "GEDUNG MERDEKA",
	"Taman Braga": "TAMAN BRAGA",
	"Jalan Braga": "JL. BRAGA",
	"Jalan Naripan": "JL. NARIPAN",
	"Jalan Lembong": "JL. LEMBONG",
	"Masjid Raya Bandung": "MASJID RAYA",
	"Taman Cikapundung Riverside": "CIKAPUNDUNG",
	"Jalan Alun-alun Timur": "ALUN-ALUN TIMUR",
	"Masjid Al-Imtizaj": "MASJID AL-IMTIZAJ",
}

func _ready() -> void:
	layer = 5
	peta_osm = get_node_or_null("../Peta/PetaOSM")
	kurir = get_node_or_null("../Kurir") as Node3D

	wadah = Control.new()
	wadah.name = "WadahMinimap"
	wadah.theme = TEMA.dapatkan_tema()
	wadah.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wadah.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	wadah.offset_left = -190
	wadah.offset_top = 18
	wadah.offset_right = -18
	wadah.offset_bottom = 190
	add_child(wadah)

	kanvas = KanvasMinimap.new()
	kanvas.name = "KanvasMinimap"
	kanvas.position = Vector2.ZERO
	kanvas.size = Vector2(172, 172)
	kanvas.clip_contents = true
	kanvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wadah.add_child(kanvas)

	var atas := ColorRect.new()
	atas.color = Color(0.031, 0.055, 0.106, 0.85)
	atas.position = Vector2(1, 1)
	atas.size = Vector2(170, 18)
	atas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wadah.add_child(atas)

	label_info = Label.new()
	label_info.theme_type_variation = &"DataKecil"
	label_info.add_theme_color_override("font_color", TEMA.TEKS)
	label_info.position = Vector2(6, 2)
	wadah.add_child(label_info)

	if peta_osm != null and peta_osm.has_method("data_peta"):
		var d: Dictionary = peta_osm.data_peta()
		var bounds := siapkan_data_peta(d)
		kanvas.call_deferred("bangkitkan_tekstur", bounds)

	siapkan_banner_kawasan()

func siapkan_banner_kawasan() -> void:
	banner = PANEL.new()
	banner.name = "BannerKawasan"
	banner.potong = 8.0
	banner.warna_tepi = TEMA.CYAN
	banner.aturlah_margin(16, 16, 5, 5)
	banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	var pembungkus := CenterContainer.new()
	pembungkus.name = "WadahBannerKawasan"
	pembungkus.theme = TEMA.dapatkan_tema()
	pembungkus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pembungkus.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	pembungkus.offset_top = 18
	pembungkus.offset_bottom = 48
	add_child(pembungkus)
	pembungkus.add_child(banner)

	label_banner = Label.new()
	label_banner.theme_type_variation = &"JudulCyber"
	label_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(label_banner)
	banner.modulate.a = 0.0
	banner.visible = false

func siapkan_data_peta(d: Dictionary) -> Dictionary:
	var batas := Rect2()
	var pertama := true
	for chunk in d.get("chunks", {}).values():
		for seg in chunk.get("jalan", []):
			var pts := [seg.a, seg.b]
			kanvas.jalan.append({"pts": pts, "kelas": seg.kelas, "lebar": seg.lebar})
			for p in pts:
				var pos := Vector2(p[0], p[1])
				batas = Rect2(pos, Vector2.ZERO) if pertama else batas.expand(pos)
				pertama = false
		for taman in chunk.get("taman", []):
			kanvas.taman.append(taman.pts)
	var semua: Array = d.get("tanda", [])
	for nama in ["Jalan Braga", "Jalan Asia Afrika", "Alun-Alun Kota Bandung"]:
		for tanda in semua:
			if tanda.nama == nama:
				kanvas.tanda.append(tanda)
	for tanda in semua:
		if not kanvas.tanda.has(tanda):
			kanvas.tanda.append(tanda)
	if pertama:
		return {}
	return {"min_x": batas.position.x, "max_x": batas.end.x,
		"min_z": batas.position.y, "max_z": batas.end.y}

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_M and event.pressed and not event.echo:
		atur_mode((mode + 1) % 3)
		get_viewport().set_input_as_handled()

func atur_mode(pilihan: int) -> void:
	mode = pilihan
	wadah.visible = mode != 2
	kanvas.zoom_jauh = mode == 1

func nama_kawasan_aktif(pos: Vector3) -> String:
	if absf(pos.x) < 3.4 and pos.z >= -16.0 and pos.z <= 16.5:
		return "GANG BRAGA"
	if pos.x >= -8.0 and pos.x <= 27.0 and pos.z >= -28.0 and pos.z < -15.0:
		return "SIMPANG CIKAPUNDUNG"
	if pos.x >= 11.0 and pos.x <= 26.0 and pos.z >= -15.0 and pos.z <= 32.0:
		return "JL. BRAGA"
	if pos.x >= -7.0 and pos.x < 12.0 and pos.z > 15.0 and pos.z <= 21.5:
		return "GANG KEDUA"
	if kanvas == null or kanvas.tanda.is_empty():
		return "BANDUNG PUSAT"
	var p2 := Vector2(pos.x, pos.z)
	var d2_terbaik := 220.0 * 220.0
	var nama_terbaik := ""
	for t in kanvas.tanda:
		var arr: Array = t.get("pos", [])
		if arr.size() < 2:
			continue
		var d2 := p2.distance_squared_to(Vector2(float(arr[0]), float(arr[1])))
		if d2 < d2_terbaik:
			d2_terbaik = d2
			nama_terbaik = str(t.get("nama", ""))
	if nama_terbaik.is_empty():
		return "BANDUNG PUSAT"
	return str(RINGKAS_KAWASAN.get(nama_terbaik, nama_terbaik.to_upper()))

func _process(dt: float) -> void:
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

	var g_list := get_tree().get_nodes_in_group("sistem_gig")
	if not g_list.is_empty() and g_list[0].has_method("info_misi"):
		var im: Dictionary = g_list[0].call("info_misi")
		kanvas.target_misi_aktif = true
		kanvas.pos_target_misi = im["target_pos"]
		kanvas.warna_target_misi = im["warna"]
	else:
		kanvas.target_misi_aktif = false

	var kawasan := nama_kawasan_aktif(kanvas.pos_pemain)
	jeda_banner = maxf(0.0, jeda_banner - dt)
	if kawasan_aktif.is_empty():
		kawasan_aktif = kawasan
	elif kawasan != kawasan_aktif and jeda_banner <= 0.0:
		kawasan_aktif = kawasan
		sisa_banner = 2.6
		jeda_banner = 4.0
		if label_banner != null:
			label_banner.text = kawasan

	if banner != null:
		if sisa_banner > 0.0:
			sisa_banner = maxf(0.0, sisa_banner - dt)
			var t_masuk := clampf((2.6 - sisa_banner) / 0.35, 0.0, 1.0)
			var t_keluar := clampf(sisa_banner / 0.65, 0.0, 1.0)
			var alpha := minf(t_masuk, t_keluar)
			banner.modulate.a = alpha
			banner.visible = alpha > 0.01
		else:
			banner.visible = false

	if mode == 2:
		return
	label_info.text = "%s  •  M" % (kawasan if mode == 0 else "PETA KOTA BANDUNG")
	kanvas.queue_redraw()
