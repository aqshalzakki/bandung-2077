extends Node

enum Preset { RENDAH, SEDANG, TINGGI }
const NAMA := ["rendah", "sedang", "tinggi"]

## Argumen --preset=... mengesampingkan pilihan Inspector saat game dimulai.
@export var preset_awal: Preset = Preset.SEDANG
var aktif: Preset
var indikator := ""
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
		indikator = "%s   ·   %.0f FPS   ·   %.1f ms/frame" % [
			NAMA[aktif].capitalize(), 1000.0 / ms_per_frame, ms_per_frame
		]
		awal_sampel_usec = sekarang
		jumlah_frame = 0

func _ready() -> void:
	var pilihan := preset_awal
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--preset="):
			var indeks := NAMA.find(arg.trim_prefix("--preset=").to_lower())
			if indeks >= 0:
				pilihan = indeks as Preset
			else:
				push_warning("Pilih --preset=rendah, sedang, atau tinggi.")
	terapkan(pilihan)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		terapkan(((aktif + 1) % NAMA.size()) as Preset)
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_DPAD_DOWN:
		terapkan(((aktif + 1) % NAMA.size()) as Preset)
		get_viewport().set_input_as_handled()

func terapkan(pilihan: Preset) -> void:
	aktif = pilihan
	var viewport := get_viewport()
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if aktif == Preset.RENDAH else Viewport.SCREEN_SPACE_AA_DISABLED
	viewport.use_taa = aktif != Preset.RENDAH
	viewport.msaa_3d = Viewport.MSAA_2X if aktif == Preset.TINGGI else Viewport.MSAA_DISABLED
	match aktif:
		Preset.RENDAH:
			viewport.scaling_3d_scale = 0.8
			viewport.positional_shadow_atlas_size = 1024
			viewport.anisotropic_filtering_level = Viewport.ANISOTROPY_2X
			RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
		Preset.SEDANG:
			viewport.scaling_3d_scale = 1.0
			viewport.positional_shadow_atlas_size = 2048
			viewport.anisotropic_filtering_level = Viewport.ANISOTROPY_8X
			RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
		Preset.TINGGI:
			viewport.scaling_3d_scale = 1.25
			viewport.positional_shadow_atlas_size = 4096
			viewport.anisotropic_filtering_level = Viewport.ANISOTROPY_16X
			RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	awal_sampel_usec = 0
	jumlah_frame = 0
	indikator = "%s   ·   — FPS   ·   — ms/frame" % NAMA[aktif].capitalize()
	print("Preset grafis ", NAMA[aktif])
