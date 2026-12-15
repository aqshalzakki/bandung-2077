extends SceneTree

const ARAH := Vector3(13.73, 0, 50.86)
const MONITOR := [
	Performance.TIME_PROCESS, Performance.TIME_PHYSICS_PROCESS,
	Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE,
	Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION
]
var osm
var motor
var gagal := false

func _initialize() -> void:
	call_deferred("uji")

func tunggu(jumlah: int) -> void:
	for i in jumlah:
		await physics_frame

func siap(z: float) -> void:
	var p := Vector3(34.32 + (z - 70.71) * 13.73 / 50.86, 0.53, z)
	motor.gas_uji = 0.0
	motor.global_transform = Transform3D(Basis(Vector3.UP, atan2(ARAH.x, ARAH.z)), p)
	motor.linear_velocity = Vector3.ZERO
	motor.angular_velocity = Vector3.ZERO
	motor.sleeping = false
	await tunggu(30)

func nilai_monitor() -> Array[float]:
	var nilai: Array[float] = []
	for id in MONITOR:
		nilai.append(Performance.get_monitor(id))
	return nilai

func ukur(nama: String, z: float, gas: float, pemanasan: int, detik: float, pindah := true) -> void:
	if pindah:
		await siap(z)
	osm.jejak_chunk.clear()
	var data: Array[Dictionary] = []
	var awal := Time.get_ticks_usec()
	var lalu := awal
	var ms_lalu := nilai_monitor()
	var z_awal: float = motor.global_position.z
	motor.gas_uji = gas
	while Time.get_ticks_usec() - awal < detik * 1000000.0:
		await RenderingServer.frame_post_draw
		var sekarang := Time.get_ticks_usec()
		var monitor := nilai_monitor()
		var pipeline: Array[int] = []
		for i in range(2, monitor.size()):
			pipeline.append(int(monitor[i] - ms_lalu[i]))
		data.append({"ms": (sekarang - lalu) / 1000.0, "z": motor.global_position.z,
			"cam_z": root.get_camera_3d().global_position.z,
			"laju": motor.linear_velocity.length(), "logic_ms": monitor[0] * 1000.0,
			"physics_ms": monitor[1] * 1000.0, "pipeline": pipeline, "chunk": osm.jejak_chunk.duplicate()})
		osm.jejak_chunk.clear()
		lalu = sekarang
		ms_lalu = monitor
	var z_akhir: float = motor.global_position.z
	if nama == "lintas" and not (z_awal < 120.0 and z_akhir > 120.0 and root.get_camera_3d().global_position.z > 120.0):
		push_error("Motor dan kamera harus melintasi z 120.")
		gagal = true
	var waktu: Array[float] = []
	var laju_puncak := 0.0
	for i in data.size():
		if i >= pemanasan:
			waktu.append(data[i].ms)
			laju_puncak = maxf(laju_puncak, data[i].laju)
		if not data[i].chunk.is_empty() or data[i].ms > 16.67:
			print("FRAME ", nama, " ", JSON.stringify(data[i]))
	waktu.sort()
	print("RINGKAS ", nama, " frame=", waktu.size(), " p95=", waktu[floori((waktu.size() - 1)*0.95)],
		" max=", waktu.back(), " lewat16_67=", waktu.filter(func(v): return v > 16.67).size(),
		" kmh_puncak=", snappedf(laju_puncak * 3.6, 0.1), " z=", z_awal, "–", z_akhir)
	if nama == "lintas":
		var dekat := data.filter(func(frame): return absf(frame.z - 120.0) <= 2.0 or absf(frame.cam_z - 120.0) <= 2.0)
		dekat.sort_custom(func(a, b): return a.ms > b.ms)
		if not dekat.is_empty():
			print("BATAS_Z120 ", JSON.stringify(dekat[0]))
	var plaza := current_scene.find_child("PlazaBraga", true, false)
	if plaza != null:
		print("SPAWN_WARGA_PLAZA_US ", plaza.profil_spawn_warga_us)

func uji() -> void:
	var skrip_peta := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--peta-skrip="):
			skrip_peta = arg.trim_prefix("--peta-skrip=")
	if skrip_peta.is_empty():
		change_scene_to_file("res://Braga.tscn")
	else:
		var scene := (load("res://Braga.tscn") as PackedScene).instantiate()
		scene.get_node("Peta/PetaOSM").set_script(load(skrip_peta))
		var pembanding := PackedScene.new()
		pembanding.pack(scene)
		scene.free()
		change_scene_to_packed(pembanding)
	await process_frame
	await process_frame
	osm = current_scene.get_node("Peta/PetaOSM")
	motor = current_scene.find_child("MotorBraga", true, false)
	var kurir := current_scene.get_node("Kurir") as Node3D
	var dingin := "--dingin" in OS.get_cmdline_user_args()
	if dingin:
		# Siapkan lantai sekitar start, tetapi cegah prefetch saat kamera
		# berganti selama animasi naik. Jalur berikut mulai dengan strip +Z dingin.
		osm.set_process(false)
		for x in range(-1, 2):
			for z in range(-1, 2):
				await osm.muat_chunk("%d,%d" % [x, z])
		osm.muatan.clear()
	kurir.global_position = Vector3(44.9, 0.05, 108.0) if dingin else Vector3(38.0, 0.05, 78.0)
	await tunggu(18)
	await siap(108.0 if dingin else 78.0)
	motor.naik()
	await tunggu(65)
	osm.profil_chunk = true
	print("PROFIL_VIEWPORT ", root.size, " GPU ", RenderingServer.get_video_adapter_name())
	if dingin:
		if osm.chunk_aktif.has("0,2"):
			push_error("Strip berikut sudah dimuat sebelum pengukuran.")
			quit(1)
			return
		osm.fokus_lalu = root.get_camera_3d().global_position
		osm.set_process(true)
	if not dingin:
		await ukur("pelan", 74.0, 0.17, 12, 2.6)
		await ukur("ngebut", 71.0, 0.95, 12, 2.75)
	if dingin and "--cepat" in OS.get_cmdline_user_args():
		# Kondisi awal uji, bukan benturan yang perlu dilaporkan oleh kendaraan.
		var v_awal := ARAH.normalized() * float(motor.batas_kecepatan()) * 0.93
		motor.vel_lalu = v_awal
		motor.linear_velocity = v_awal
		await ukur("lintas", 108.0, 1.0, 0, 2.5, false)
	else:
		await ukur("lintas", 108.0, 0.78, 0, 4.4, not dingin)
	var gambar := root.get_texture().get_image()
	var out := "stutter"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--foto="):
			out = arg.trim_prefix("--foto=")
	DirAccess.make_dir_recursive_absolute("res://preview/stutter/")
	gambar.save_jpg("res://preview/stutter/%s.jpg" % out, 0.86)
	quit(int(gagal))
