extends SceneTree

var osm
var kamera: Camera3D
var kurir: CharacterBody3D
var fps_min := INF
var gagal := 0

func _initialize() -> void:
	call_deferred("uji")

func uji() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	osm = current_scene.get_node("Peta/PetaOSM")
	kurir = current_scene.get_node("Kurir")
	kurir.set_physics_process(false)
	kamera = Camera3D.new()
	kamera.far = 450.0
	current_scene.add_child(kamera)
	kamera.make_current()
	var args := OS.get_cmdline_user_args()
	var folder := "res://preview/osm-semua/"
	for arg in args:
		if arg.begins_with("--out="):
			folder = "res://preview/" + arg.trim_prefix("--out=") + "/"
	DirAccess.make_dir_recursive_absolute(folder)
	var target: Array = osm.chunks_data.keys()
	target.sort()
	if "--baseline" in args:
		target = ["gang", "0,0", "1,0", "0,2"]
	elif "--sampel" in args:
		target = ["gang", "0,0", "1,0", "0,2", "-1,-1", "1,2"]
	elif "--motor" in args:
		target = ["0,0"]
	elif "--blok" in args:
		target = ["gang", "0,0"]
	elif "--atap" in args:
		target = ["0,0"]
	elif "--plaza" in args:
		target = ["gang", "0,2", "-2,4"]
	elif "--peta" in args:
		target = ["0,0", "-2,4", "7,4"]
		current_scene.get_node("MinimapHUD").atur_mode(1)
	for arg in args:
		if arg.begins_with("--chunk="):
			target = Array(arg.trim_prefix("--chunk=").split(";", false))
	for k in target:
		var titik := Vector3(-0.32, 0.0, 11.2)
		var arah := Vector3.FORWARD
		if k != "gang":
			var data: Dictionary = osm.chunks_data[k]
			var skor := -1.0
			for seg in data.get("jalan", []):
				var a := Vector3(seg.a[0], 0, seg.a[1])
				var b := Vector3(seg.b[0], 0, seg.b[1])
				var p := a.lerp(b, 0.4)
				if Rect2(-20, -36, 64, 72).has_point(Vector2(p.x, p.z)):
					continue
				var nilai := a.distance_to(b) * 0.2 + float(seg.lebar) * 4.0
				if nilai > skor:
					skor = nilai
					titik = p
					arah = a.direction_to(b)
			if skor < 0:
				var id := str(k).split(",")
				titik = Vector3((int(id[0]) + 0.5) * 120.0, 0, (int(id[1]) + 0.5) * 120.0)
				if not data.get("gedung", []).is_empty():
					var pusat: Array = data.gedung[0].pusat
					titik = Vector3(pusat[0], 0, pusat[1] + 30)
					arah = Vector3.FORWARD
		if "--plaza" in args and k == "0,2":
			titik = Vector3(99.5, 0.22, 258.3)
			arah = Vector3.BACK
		elif "--plaza" in args and k == "-2,4":
			titik = Vector3(-209.3, 0.22, 475.0)
			arah = Vector3.BACK
		kurir.global_position = titik + arah * 3.2
		kurir.rotation.y = atan2(-arah.x, -arah.z)
		kamera.global_position = titik + Vector3.UP * (2.35 if k != "gang" else 1.65)
		kamera.look_at(kamera.global_position + arah * 12.0 + Vector3.DOWN * 1.25)
		if "--atap" in args:
			kamera.global_position = titik + Vector3.UP * 34.0 - arah * 13.0 + Vector3(12, 0, 0)
			kamera.look_at(titik + arah * 20.0 + Vector3.UP * 3.0)
		if "--motor" in args:
			var motor := current_scene.find_child("MotorBraga", true, false) as RigidBody3D
			motor.freeze = true
			motor.set_physics_process(false)
			motor.global_position = titik + arah * 5.2 + Vector3(-arah.z, 0, arah.x) * 1.0 + Vector3.UP * 0.23
			motor.global_rotation = Vector3(0, atan2(-arah.x, -arah.z), 0)
		var min_waktu := 0.8 if target.size() > 6 else 2.0
		if k == target[0]:
			min_waktu = 4.0
		await create_timer(min_waktu).timeout
		if k != "gang" and "--baseline" not in args:
			if not osm.chunk_aktif.has(k):
				await osm.muat_chunk(k)
			var chunk: Node3D = osm.chunk_aktif[k]
			var detail = chunk.get_node("DetailOSM")
			var gedung := 0
			for b in osm.chunks_data[k].get("gedung", []):
				var di_inti := false
				for p in b.pts:
					if p[0] >= -18.0 and p[0] <= 42.0 and p[1] >= -34.0 and p[1] <= 33.0:
						di_inti = true
				gedung += int(not di_inti and b.pts.size() >= 3)
			print("CAKUPAN ", k, " gedung=", gedung, " toko=", detail.jumlah_toko,
				" lampu=", detail.calon_jalan.size(), " jalan=", chunk.has_node("JalanOSM"))
			gagal += int(detail.jumlah_toko < gedung or not chunk.has_node("JalanOSM") or detail.calon_jalan.is_empty())
		var stamp := Time.get_ticks_usec()
		var frame := 0
		var durasi := 600_000 if target.size() > 6 else 2_000_000
		while Time.get_ticks_usec() - stamp < durasi:
			await RenderingServer.frame_post_draw
			frame += 1
		var fps := frame * 1000000.0 / (Time.get_ticks_usec() - stamp)
		fps_min = minf(fps_min, fps)
		gagal += int(fps < 60.0)
		var gambar := root.get_texture().get_image()
		var prefix := "awal-" if "--baseline" in args else ("sampel-" if "--sampel" in args else "chunk-")
		if "--motor" in args:
			prefix = "motor-"
		elif "--atap" in args:
			prefix = "atap-"
		if target.size() > 6:
			gambar.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		var jalur := folder + prefix + str(k).replace(",", "_") + ".jpg"
		var simpan := gambar.save_jpg(jalur, 0.84)
		gagal += int(simpan != OK)
		print("OSM ", k, " ", snappedf(fps, 0.1), " FPS gambar=", simpan)
	print("AUDIT viewport=", root.size, " titik=", target.size(), " min FPS=", snappedf(fps_min, 0.1), " gagal=", gagal)
	quit(gagal)
