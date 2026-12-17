extends SceneTree
# Foto close-up warga & kendaraan lalu lintas kota OSM (polish tahap D).
var out := "res://preview/polish-d/"

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = "res://preview/" + a.substr(6) + "/"
	uji.call_deferred()

func uji() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	var osm = current_scene.get_node("Peta/PetaOSM")
	var hidup = get_first_node_in_group("kehidupan_osm")
	var kurir: Node3D = current_scene.get_node("MC")
	kurir.set_physics_process(false)
	var kamera := Camera3D.new()
	current_scene.add_child(kamera)
	kamera.make_current()
	var titik := Vector3(180, 0, 60)
	kurir.global_position = titik + Vector3(0, 0.1, 0)
	kamera.global_position = titik + Vector3(0, 2, 0)
	await osm.muat_chunk("1,0")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 9000:
		await process_frame
	# Warga terdekat
	var terbaik := -1
	var d_min := INF
	for i in hidup.slot_warga.size():
		var st: Dictionary = hidup.slot_warga[i]
		if bool(st["aktif"]):
			var d: float = (st["pos"] as Vector3).distance_to(kamera.global_position)
			if d < d_min:
				d_min = d
				terbaik = i
	if terbaik >= 0:
		await foto_ikut(kamera, func() -> Vector3: return hidup.slot_warga[terbaik]["pos"], 3.6, 1.3, "warga")
	# Dari depan (wajah, ritsleting): kamera 2,2 m di depan arah jalan beberapa warga.
	var n_depan := 0
	for i in hidup.slot_warga.size():
		var st: Dictionary = hidup.slot_warga[i]
		if not bool(st["aktif"]) or n_depan >= 3:
			continue
		n_depan += 1
		for f in 45:
			var yaw := float(hidup.slot_warga[i]["yaw"])
			var maju := Vector3(sin(yaw), 0.0, cos(yaw))
			var p: Vector3 = hidup.slot_warga[i]["pos"]
			kamera.make_current()
			kamera.global_position = p + maju * 2.2 + Vector3.UP * 1.55
			kamera.look_at(p + Vector3.UP * 1.25)
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		img.save_jpg(out + "closeup-warga-depan-%d.jpg" % n_depan, 0.9)
		print("FOTO warga depan ", n_depan)
	var sudah := {}
	for i in hidup.kendaraan_osm.size():
		var k: Dictionary = hidup.kendaraan_osm[i]
		var jenis := "motor" if bool(k["motor"]) else "angkot"
		if not bool(k["aktif"]) or sudah.has(jenis):
			continue
		sudah[jenis] = true
		var node: Node3D = k["node"]
		var jauh := 6.5 if jenis == "angkot" else 4.0
		await foto_lokal(kamera, node, Vector3(jauh * 0.55, 1.6, jauh), jenis + "-depan")
		await foto_lokal(kamera, node, Vector3(-0.8, 1.2, -jauh * 0.55), jenis + "-belakang")
	quit()

func foto_lokal(kamera: Camera3D, node: Node3D, lokal: Vector3, nama: String) -> void:
	for n in 45:
		kamera.global_position = node.global_transform * lokal
		kamera.look_at(node.global_position + Vector3.UP * 0.7)
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	img.save_jpg(out + "closeup-" + nama + ".jpg", 0.9)
	print("FOTO ", nama)

func foto_ikut(kamera: Camera3D, posisi: Callable, jarak: float, tinggi: float, nama: String) -> void:
	for n in 40:
		var p: Vector3 = posisi.call()
		kamera.global_position = p + Vector3(jarak * 0.8, tinggi, jarak * 0.6)
		kamera.look_at(p + Vector3.UP * 0.8)
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	img.save_jpg(out + "closeup-" + nama + ".jpg", 0.9)
	print("FOTO ", nama)
