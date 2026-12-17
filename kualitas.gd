extends Node

enum Preset { RENDAH, SEDANG, TINGGI }
const PREFERENSI := "user://preferensi.cfg"
const TEMA := preload("res://ui/tema_cyber.gd")
const NAMA := ["rendah", "sedang", "tinggi"]

## Argumen --preset=... mengesampingkan pilihan Inspector saat game dimulai.
@export var preset_awal: Preset = Preset.SEDANG
var aktif: Preset
var indikator := ""
var darah_aktif := true
var skala_teks_indeks := 1
var karakter_indeks := 0
var label_setelan: Label
var awal_sampel_usec := 0
var jumlah_frame := 0

func _process(_delta: float) -> void:
	var sekarang := Time.get_ticks_usec()
	if awal_sampel_usec == 0:
		awal_sampel_usec = sekarang
		return

	jumlah_frame += 1
	var durasi := sekarang - awal_sampel_usec
	if durasi >= 500_000:
		var ms_per_frame := durasi / (1000.0 * jumlah_frame)
		indikator = "%s · %.0f FPS · %.1f ms" % [
			NAMA[aktif].capitalize(), 1000.0 / ms_per_frame, ms_per_frame
		]
		awal_sampel_usec = sekarang
		jumlah_frame = 0

func _ready() -> void:
	var pengaturan := ConfigFile.new()
	if pengaturan.load(PREFERENSI) == OK:
		darah_aktif = bool(pengaturan.get_value("tampilan", "efek_darah", true))
		skala_teks_indeks = clampi(int(pengaturan.get_value("tampilan", "skala_teks", 1)), 0, TEMA.SKALA_TEKS.size() - 1)
		karakter_indeks = clampi(int(pengaturan.get_value("tampilan", "karakter", 0)), 0, 1)
	atur_skala_teks(skala_teks_indeks, false)
	var pilihan := preset_awal
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--preset="):
			var indeks := NAMA.find(arg.trim_prefix("--preset=").to_lower())
			if indeks >= 0:
				pilihan = indeks as Preset
			else:
				push_warning("Pilih --preset=rendah, sedang, atau tinggi.")
		elif arg.begins_with("--karakter="):
			var k_arg := arg.trim_prefix("--karakter=").to_lower()
			karakter_indeks = 1 if k_arg == "male" else 0
	terapkan(pilihan)

func atur_karakter(indeks: int, simpan := true) -> void:
	karakter_indeks = clampi(indeks, 0, 1)
	var mc := get_parent().get_node_or_null("MC")
	if mc == null:
		mc = get_parent().get_node_or_null("MC")
	if mc != null and mc.has_method("ganti_karakter"):
		mc.call("ganti_karakter", karakter_indeks)
	if simpan:
		var pengaturan := ConfigFile.new()
		pengaturan.load(PREFERENSI)
		pengaturan.set_value("tampilan", "karakter", karakter_indeks)
		pengaturan.save(PREFERENSI)

func atur_skala_teks(indeks: int, simpan := true) -> void:
	skala_teks_indeks = clampi(indeks, 0, TEMA.SKALA_TEKS.size() - 1)
	TEMA.terapkan_skala(TEMA.dapatkan_tema(), TEMA.SKALA_TEKS[skala_teks_indeks])
	if simpan:
		var pengaturan := ConfigFile.new()
		pengaturan.load(PREFERENSI)
		pengaturan.set_value("tampilan", "skala_teks", skala_teks_indeks)
		pengaturan.save(PREFERENSI)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F4:
		terapkan(((aktif + 1) % NAMA.size()) as Preset)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F6:
		atur_darah(not darah_aktif)
		tampilkan_status_darah()
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_DPAD_DOWN:
		terapkan(((aktif + 1) % NAMA.size()) as Preset)
		get_viewport().set_input_as_handled()

func atur_darah(aktif: bool, simpan := true) -> void:
	darah_aktif = aktif
	if not aktif:
		for efek in get_tree().get_nodes_in_group("efek_gore"):
			efek.bersihkan_darah()
	if simpan:
		var pengaturan := ConfigFile.new()
		pengaturan.load(PREFERENSI)
		pengaturan.set_value("tampilan", "efek_darah", aktif)
		var hasil := pengaturan.save(PREFERENSI)
		if hasil != OK:
			push_warning("Preferensi efek darah belum tersimpan: %s" % error_string(hasil))

func tampilkan_status_darah() -> void:
	if label_setelan == null:
		var layer := CanvasLayer.new()
		layer.layer = 6
		add_child(layer)
		label_setelan = Label.new()
		label_setelan.name = "StatusEfekDarah"
		label_setelan.theme = TEMA.dapatkan_tema()
		label_setelan.theme_type_variation = &"DataKecil"
		label_setelan.add_theme_color_override("font_color", TEMA.TEKS)
		var bg := StyleBoxFlat.new()
		bg.bg_color = TEMA.LATAR_PANEL
		bg.set_corner_radius_all(3)
		bg.border_width_left = 2
		bg.border_width_top = 1
		bg.border_width_right = 1
		bg.border_width_bottom = 1
		bg.border_color = TEMA.CYAN
		for sisi in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
			bg.set_content_margin(sisi, 12.0 if sisi < 2 else 6.0)
		label_setelan.add_theme_stylebox_override("normal", bg)
		label_setelan.position = Vector2(18, 80)
		layer.add_child(label_setelan)
	label_setelan.text = "F6  •  Efek darah %s" % ("aktif" if darah_aktif else "mati")
	label_setelan.show()
	var teks := label_setelan.text
	await get_tree().create_timer(2.8).timeout
	if label_setelan.text == teks:
		label_setelan.hide()

func terapkan(pilihan: Preset) -> void:
	aktif = pilihan
	var viewport := get_viewport()
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if aktif == Preset.RENDAH else Viewport.SCREEN_SPACE_AA_DISABLED
	viewport.use_taa = aktif != Preset.RENDAH
	viewport.msaa_3d = Viewport.MSAA_2X if aktif == Preset.TINGGI else Viewport.MSAA_DISABLED
	var dunia := get_parent().get_node_or_null("WorldEnvironment") as WorldEnvironment
	if dunia != null and dunia.environment != null:
		dunia.environment.ssr_max_steps = [48, 48, 128][aktif]
		dunia.environment.ssil_enabled = (aktif == Preset.TINGGI)
		# Pantulan cahaya global (neon & iklan memantul ke dinding/aspal) hanya di Tinggi: terlalu mahal untuk Sedang.
		dunia.environment.sdfgi_enabled = (aktif == Preset.TINGGI)
		dunia.environment.sdfgi_use_occlusion = true
		dunia.environment.sdfgi_cascades = 4
		dunia.environment.sdfgi_energy = 1.2
	var ukuran_kabut := 48 if aktif == Preset.SEDANG else int(ProjectSettings.get_setting("rendering/environment/volumetric_fog/volume_size"))
	var kedalaman_kabut := int(ProjectSettings.get_setting("rendering/environment/volumetric_fog/volume_depth"))
	RenderingServer.environment_set_volumetric_fog_volume_size(ukuran_kabut, kedalaman_kabut)
	match aktif:
		Preset.RENDAH:
			viewport.scaling_3d_scale = 0.8
			viewport.mesh_lod_threshold = 2.5
			viewport.positional_shadow_atlas_size = 1024
			viewport.anisotropic_filtering_level = Viewport.ANISOTROPY_2X
			RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
			RenderingServer.directional_shadow_atlas_set_size(1024, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
		Preset.SEDANG:
			# UI tetap setajam resolusi layar. Buffer 3D punya ruang untuk
			# lonjakan beban di gang sempit yang dipenuhi lampu dan pantulan.
			viewport.scaling_3d_scale = 0.9
			viewport.mesh_lod_threshold = 1.5
			viewport.positional_shadow_atlas_size = 2048
			viewport.anisotropic_filtering_level = Viewport.ANISOTROPY_8X
			RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
			RenderingServer.directional_shadow_atlas_set_size(1024, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
		Preset.TINGGI:
			viewport.scaling_3d_scale = 1.25
			viewport.mesh_lod_threshold = 1.0
			viewport.positional_shadow_atlas_size = 4096
			viewport.anisotropic_filtering_level = Viewport.ANISOTROPY_16X
			RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
			RenderingServer.directional_shadow_atlas_set_size(4096, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
			RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_MEDIUM, true, 0.5, 4, 50.0, 300.0)
	awal_sampel_usec = 0
	jumlah_frame = 0
	indikator = "%s   ·   — FPS   ·   — ms/frame" % NAMA[aktif].capitalize()
	print("Preset grafis ", NAMA[aktif])
