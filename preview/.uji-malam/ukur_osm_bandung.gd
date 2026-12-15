extends SceneTree

const TITIK := [
	["braga_selatan", Vector3(61.0, 0.05, 165.0), -2.85, -0.04],
	["gedung_merdeka", Vector3(-12.0, 0.05, 432.0), -1.25, -0.04],
	["jpo_asia_afrika", Vector3(-36.0, 0.05, 429.0), 1.45, 0.03],
	["alun_alun", Vector3(-205.0, 0.05, 472.0), 1.55, 0.04],
]

var kurir: CharacterBody3D
var peta: Node
var tujuan := "preview/bandung-dekor"
var indeks := 0
var fase := 0 # 0: tunggu streaming, 1: pemanasan, 2: ukur
var batas_waktu := 0
var waktu_ukur := 0
var interval: Array[float] = []
var drawcall := 0
var objek := 0

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			tujuan = arg.trim_prefix("--out=")
	call_deferred("siapkan")

func siapkan() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	kurir = current_scene.get_node_or_null("Kurir") as CharacterBody3D
	peta = current_scene.get_node_or_null("Peta/PetaOSM")
	var kualitas := current_scene.get_node_or_null("Kualitas")
	if kualitas != null:
		kualitas.call("terapkan", 1) # Sedang
	if kurir == null or peta == null:
		quit(1)
		return
	kurir.set_process_unhandled_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	pindah_titik()

func pindah_titik() -> void:
	var item: Array = TITIK[indeks]
	kurir.global_position = item[1]
	kurir.velocity = Vector3.ZERO
	kurir.rig.rotation.y = item[2]
	kurir.arm.rotation.x = item[3]
	peta.call("perbarui_streaming", true)
	fase = 0
	batas_waktu = Time.get_ticks_usec() + 500_000
	interval.clear()
	drawcall = 0
	objek = 0

func _process(_dt: float) -> bool:
	if kurir == null or peta == null:
		return false
	var sekarang := Time.get_ticks_usec()
	if fase == 0:
		var muatan: Array = peta.get("muatan")
		var sedang := str(peta.get("chunk_sedang_muat"))
		if (muatan.is_empty() and sedang.is_empty() and sekarang >= batas_waktu) or sekarang >= batas_waktu + 3_500_000:
			fase = 1
			batas_waktu = sekarang + 1_500_000
		return false
	if fase == 1:
		if sekarang >= batas_waktu:
			fase = 2
			waktu_ukur = sekarang
			interval.append(sekarang)
		return false

	interval.append(sekarang)
	drawcall = maxi(drawcall, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	objek = maxi(objek, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME))
	if sekarang - waktu_ukur < 3_000_000:
		return false

	var n := interval.size()
	var total := (interval[n - 1] - interval[0]) / 1000.0
	var ms := total / maxf(1.0, float(n - 1))
	var frame: Array[float] = []
	for i in range(1, n):
		frame.append((interval[i] - interval[i - 1]) / 1000.0)
	frame.sort()
	var nama: String = TITIK[indeks][0]
	var lewat := frame.filter(func(v): return v > 16.67).size()
	print("UKUR_OSM %-12s %5.1f FPS %5.2f ms p95 %5.2f ms max %5.2f draw %d objek %d lewat16_67=%d/%d" % [
		nama, 1000.0 / ms, ms, frame[floori(0.95 * (n - 1))], frame.back(), drawcall, objek, lewat, frame.size()])

	DirAccess.make_dir_recursive_absolute(tujuan)
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png("%s/%s.png" % [tujuan, nama])

	indeks += 1
	if indeks >= TITIK.size():
		quit()
		return false
	pindah_titik()
	return false
