extends SceneTree

const TITIK := [
	["awal", Vector3(-0.32, 0.01, 11.2), 0.0, -0.07],
	["cyber_masuk", Vector3(17.6, 0.01, -0.3), PI, 0.06],
	["cyber_toko", Vector3(17.5, 0.01, 6.1), PI / 2.0, 0.18],
	["cyber_balik", Vector3(18.7, 0.01, 14.2), 0.0, 0.11],
	["cyber_lintas", Vector3(18, 0.01, 1.0), PI, 0.05],
	["art_deco_barat", Vector3(20.6, 0.01, 7.9), -1.1, 0.54],
	["art_deco_timur", Vector3(15.5, 0.01, 2.4), -2.14, 0.58],
	["art_deco_atap", Vector3(18, 0.01, 10), PI, 0.05],
	["utara", Vector3(18, 0.01, -12), PI, -0.07],
	["selatan", Vector3(18, 0.01, 27), 0.0, -0.07],
	["simpang", Vector3(4, 0.01, -19.5), -PI / 2, -0.07],
	["kopi", Vector3(16.5, 0.01, 3.8), PI / 2, 0.12],
	["bank", Vector3(21, 0.01, -10.2), -PI / 2, -0.01],
	["rialto", Vector3(16.8, 0.01, 24), PI / 2, 0.1],
	["warga", Vector3(16.3, 0.01, 1.2), PI / 2, 0.05],
	["kendaraan", Vector3(17.8, 0.01, 14.4), 0.0, -0.07],
	["angkot", Vector3(19.9, 0.01, -0.5), 0.0, 0.02],
	["motor", Vector3(16.1, 0.01, 11.5), PI, -0.06],
	["suasana", Vector3(18.6, 0.01, -4.5), PI + 0.16, 0.04],
	["hologram", Vector3(16.2, 0.01, 5.1), PI / 2, 0.26],
	["drone", Vector3(18.1, 0.01, -2.4), PI, 0.36],
	["kucing", Vector3(15.1, 0.01, 21.4), PI / 2, -0.24],
	["ujung", Vector3(17.9, 0.01, 24.4), PI, 0.03],
]
var kurir: CharacterBody3D
var kamera_atap: Camera3D
var tujuan := ""
var foto := PackedStringArray()
var titik: Array = []
var indeks := 0
var ambil_setelah := 0
var waktu_ukur := 0
var interval: Array[float] = []
var drawcall := 0
var objek := 0

func _initialize() -> void:
	var pilih := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			tujuan = arg.trim_prefix("--out=")
		if arg.begins_with("--shots="):
			foto = arg.trim_prefix("--shots=").split(",", false)
		if arg.begins_with("--points="):
			pilih = arg.trim_prefix("--points=")
	var nama := pilih.split(",", false)
	for data in TITIK:
		if data[0] in ["cyber_lintas", "art_deco_atap"] and data[0] not in nama:
			continue
		if nama.is_empty() or data[0] in nama:
			titik.append(data)
	if titik.is_empty():
		push_error("Daftar titik benchmark kosong.")
		quit(1)
	muat_braga.call_deferred()

func muat_braga() -> void:
	var braga := preload("res://Braga.tscn").instantiate()
	if "--tanpa-relief" in OS.get_cmdline_user_args():
		var jalan := braga.find_child("ChunkJalanBraga", true, false)
		for gedung in jalan.get_children():
			if gedung.get("fasad_berelief") == true:
				gedung.set("fasad_berelief", false)
	change_scene_to_node(braga)

func _process(_delta: float) -> bool:
	if kurir == null:
		kurir = root.find_child("Kurir", true, false)
		if kurir == null:
			return false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		print("BASE_SCENE_LOADED viewport=", root.size, " gpu=", RenderingServer.get_video_adapter_name())
		pindah(7.0)
		return false

	if titik[indeks][0] == "drone":
		lihat_drone()
	var sekarang := Time.get_ticks_usec()
	if sekarang < ambil_setelah:
		return false
	if waktu_ukur == 0:
		waktu_ukur = sekarang
		interval.append(sekarang)
		if titik[indeks][0] == "cyber_lintas":
			tombol(KEY_SHIFT, true)
			tombol(KEY_UP, true)
		return false
	interval.append(sekarang)
	drawcall = maxi(drawcall, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	objek = maxi(objek, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME))
	var lintas: bool = titik[indeks][0] == "cyber_lintas"
	if sekarang - waktu_ukur < (4_000_000 if lintas else 3_000_000):
		return false
	if lintas:
		tombol(KEY_UP, false)
		tombol(KEY_SHIFT, false)
		print("LINTAS akhir=", kurir.global_position)
		if kurir.global_position.z < 15.0 or absf(kurir.global_position.y) > 0.15:
			push_error("Kurir belum melewati blok contoh.")
			quit(1)
			return false

	var n := interval.size() - 1
	if titik[indeks][0] == "utara":
		lihat_variasi_npc()
	var ms := (sekarang - waktu_ukur) / (1000.0 * n)
	var frame: Array[float] = []
	for i in range(1, interval.size()):
		frame.append((interval[i] - interval[i - 1]) / 1000.0)
	frame.sort()
	print("UKUR %-8s %5.1f FPS %5.2f ms p95 %5.2f ms max %5.2f draw %d objek %d" % [titik[indeks][0], 1000.0 / ms, ms, frame[floori(0.95 * (n - 1))], frame.back(), drawcall, objek])
	if tujuan != "" and (foto.is_empty() or titik[indeks][0] in foto):
		var screenshot := root.get_texture().get_image()
		if screenshot != null:
			screenshot.save_png(tujuan + "_" + titik[indeks][0] + ".png")
	indeks += 1
	if indeks == titik.size():
		quit()
		return false
	pindah(1.75)
	return false

func pindah(pemanasan: float) -> void:
	var titik_ini: Array = titik[indeks]
	if kamera_atap != null:
		kamera_atap.clear_current()
		kamera_atap.queue_free()
		kamera_atap = null
	kurir.position = titik_ini[1]
	kurir.velocity = Vector3.ZERO
	kurir.rig.rotation.y = titik_ini[2]
	kurir.arm.rotation.x = titik_ini[3]
	if titik_ini[0] == "art_deco_atap":
		kamera_atap = Camera3D.new()
		current_scene.add_child(kamera_atap)
		kamera_atap.global_position = Vector3(20.1, 23.4, 19.0)
		kamera_atap.look_at(Vector3(18, 14.2, 6.8))
		kamera_atap.fov = 53.0
		kamera_atap.make_current()
	if titik_ini[0] in ["angkot", "motor"]:
		arah_foto_kendaraan(titik_ini[0])
	ambil_setelah = Time.get_ticks_usec() + roundi(pemanasan * 1_000_000.0)
	interval.clear()
	waktu_ukur = 0
	drawcall = 0
	objek = 0

func tombol(kode: Key, tekan: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = kode
	event.physical_keycode = kode
	event.pressed = tekan
	Input.parse_input_event(event)



func lihat_variasi_npc() -> void:
	var npc := root.find_child("PejalanBraga", true, false)
	if npc == null:
		return
	var jaket := npc.get_node("Warga/Jaket") as MultiMeshInstance3D
	var payung := npc.get_node("Warga/Payung") as MultiMeshInstance3D
	var warna := {}
	var tinggi := {}
	for i in jaket.multimesh.instance_count:
		warna[jaket.multimesh.get_instance_color(i)] = true
		tinggi[roundi(jaket.multimesh.get_instance_transform(i).basis.y.length() * 100.0)] = true
	print("VARIASI GPU NPC warna=%d tinggi=%d payung=%d" % [warna.size(), tinggi.size(), payung.multimesh.instance_count])


func arah_foto_kendaraan(nama: String) -> void:
	var lalu := root.find_child("LaluLintasBraga", true, false) as Node3D
	if lalu == null:
		return
	var badan := lalu.get_node("AngkotListrik" if nama == "angkot" else "MotorLintas") as Node3D
	var tujuan_jalan: Vector3 = lalu.posisi_rute(float(badan.get("jarak")) + 5.75)
	var p := lalu.to_global(tujuan_jalan) + Vector3.UP * 0.01
	kurir.global_position = p
	var arah := p.direction_to(badan.global_position)
	kurir.rig.rotation.y = atan2(-arah.x, -arah.z)

func lihat_drone() -> void:
	var drone := root.find_child("Drone", true, false) as Node3D
	if drone == null:
		return
	var p := drone.global_position
	var geser := -8.3 if p.z > -6.0 else 8.3
	kurir.global_position = Vector3(18.1, 0.01, p.z + geser)
	kurir.velocity = Vector3.ZERO
	var arah := kurir.global_position.direction_to(p)
	kurir.rig.rotation.y = atan2(-arah.x, -arah.z)
