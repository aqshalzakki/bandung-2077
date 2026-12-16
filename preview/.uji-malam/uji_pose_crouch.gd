extends SceneTree
## Audit pose yang benar-benar dikirim ke skin, bukan pose animasi sebelum modifier.
var gagal := 0
var k: CharacterBody3D
var st: Node3D
var skel: Skeleton3D
var tulang_akhir: Dictionary = {}
var mode_bidik := false
var laju := 0.0
var siaga := false
var kamera_pose: Camera3D
var folder := "res://preview/perbaikan-crouch/"
const GRIP := Transform3D(Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3(0.015, 0.068, 0.018))

func _initialize() -> void:
	node_added.connect(func(n: Node):
		if n.name == "DataRPG":
			n.set("auto_save", false)
			n.set("jalur_save", "user://uji_pose_crouch_tanpa_save.json"))
	uji.call_deferred()

func cek(ok: bool, pesan: String) -> void:
	print(("OK " if ok else "GAGAL ") + pesan)
	gagal += int(not ok)

func rekam_pose() -> void:
	for nama in ["Hips", "Spine2", "Head", "RightHand", "LeftHand", "LeftFoot", "RightFoot"]:
		var idx := skel.find_bone("mixamorig_" + nama)
		tulang_akhir[nama] = skel.global_transform * skel.get_bone_global_pose(idx)

func perbarui_input() -> void:
	if st == null:
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if siaga:
		st.call("aktifkan_siaga")
	st.call("perbarui_fisika", 1.0 / Engine.physics_ticks_per_second, mode_bidik, false, laju, false)

func blok_input_desktop(node: Node) -> void:
	node.set_process_input(false)
	node.set_process_unhandled_input(false)
	node.set_process_unhandled_key_input(false)
	for anak in node.get_children():
		blok_input_desktop(anak)

func tunggu(durasi: float) -> void:
	for _i in ceili(durasi * Engine.physics_ticks_per_second):
		await physics_frame
	await process_frame
	await process_frame

func ukur(nama: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await create_timer(1.0).timeout
	var t := Time.get_ticks_usec()
	var n := 0
	while Time.get_ticks_usec() - t < 3000000:
		await process_frame
		n += 1
	var ms := float(Time.get_ticks_usec() - t) / 1000.0 / n
	print("FPS %s %.1f / %.2f ms" % [nama, 1000.0 / ms, ms])
	cek(1000.0 / ms >= 60.0, "FPS rata-rata >=60 " + nama)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder + "fps_" + nama + ".png")

func foto(nama: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	# Foto pose terpisah dari sampel FPS: readback/penulisan PNG membebani frame.
	var debug: Control = current_scene.get_node("HudCyber").get("panel_debug")
	debug.visible = false
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder + nama + ".png")
	debug.visible = true

func uji_sampel(nama: String, wajib_bungkuk: bool, durasi := 0.5) -> void:
	cek(not k.sedang_mengemudi and root.get_camera_3d() == kamera_pose, nama + " kondisi audit tetap berjalan kaki")
	var terjauh := 0.0
	var terkecil := 90.0
	var salah_basis := 0.0
	for _i in ceili(durasi * Engine.physics_ticks_per_second):
		await process_frame
		# Attachment diperbarui setelah sinyal skeleton_updated, jadi bandingkan
		# hasil frame lengkap. process_frame sendiri terjadi sebelum update itu.
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
		if not tulang_akhir.has("RightHand"):
			continue
		var tangan: Transform3D = tulang_akhir["RightHand"]
		tangan.basis = tangan.basis.orthonormalized() # Skala impor rig bukan satuan model senjata.
		var target := tangan * GRIP
		terjauh = maxf(terjauh, target.origin.distance_to(st.pivot_senjata.global_position))
		for kolom in 3:
			salah_basis = maxf(salah_basis, target.basis[kolom].distance_to(st.pivot_senjata.global_basis[kolom]))
		var delta: Vector3 = tulang_akhir["Spine2"].origin - tulang_akhir["Hips"].origin
		var maju: Vector3 = -k.model.global_basis.z
		var sudut := rad_to_deg(atan2(maju.dot(delta), Vector3.UP.dot(delta)))
		terkecil = minf(terkecil, sudut)
	print("POSE %s selisih_grip=%.4f m bungkuk_min=%.1f derajat" % [nama, terjauh, terkecil])
	cek(terjauh < 0.025, nama + " senjata menempel tangan akhir (<2.5cm)")
	cek(st.pivot_senjata.is_visible_in_tree() and st.model_pistol.is_visible_in_tree(), nama + " model pistol tetap terlihat")
	cek(salah_basis < 0.005, nama + " orientasi dan ukuran senjata mengikuti grip dalam meter")
	cek(st.ujung_laras.global_position.distance_to(st.pivot_senjata.global_position) > 0.15, nama + " ukuran model senjata tidak mengecil oleh skala impor rig")
	if wajib_bungkuk:
		# Klip Mixamo idle membungkuk ~16°, lebih ringan daripada pose lama ~25°.
		cek(terkecil > 10.0, nama + " torso condong ke depan >10 derajat")
	await foto(nama)

func uji() -> void:
	if "--sebelum" in OS.get_cmdline_user_args():
		folder += "sebelum/"
	else:
		folder += "sesudah/"
	DirAccess.make_dir_recursive_absolute(folder)
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	await create_timer(0.8).timeout
	blok_input_desktop(current_scene)
	k = current_scene.get_node("Kurir")
	k.set_physics_process(false)
	st = k.get("sistem_tembak")
	skel = st.get("skel")
	skel.skeleton_updated.connect(rekam_pose)
	physics_frame.connect(perbarui_input)
	var hud := current_scene.get_node("HudCyber")
	hud.visible = true
	hud.set("sisa_petunjuk", 0.0)
	hud.get("panel_petunjuk").visible = false
	hud.get("panel_debug").visible = true
	hud.set("debug_aktif", true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# Ukur setelah generator chunk startup selesai, bukan ketika world sedang dibangun.
	if DisplayServer.get_name() != "headless":
		var dunia := current_scene.get_node_or_null("Peta/PetaOSM")
		for _i in 1200:
			if dunia == null or (str(dunia.get("chunk_sedang_muat")) == "" and (dunia.get("muatan") as Array).is_empty()):
				break
			await process_frame
		await create_timer(3.0).timeout
	await ukur("awal_gang")
	for m in get_nodes_in_group("musuh_cyber"):
		m.set_physics_process(false)
	k.global_position = Vector3(18.0, 0.05, 1.0)
	k.model.rotation.y = 0.0
	k.model.visible = true
	var kamera := Camera3D.new()
	kamera_pose = kamera
	kamera.fov = 45.0
	current_scene.add_child(kamera)
	# Di celah tengah lajur agar angkot tidak menutup kamera audit pose.
	kamera.global_position = Vector3(19.0, 1.45, -1.6)
	kamera.look_at(k.global_position + Vector3.UP * 0.7)
	kamera.make_current()
	siaga = true
	st.call("aktifkan_siaga")
	await tunggu(0.7)
	await uji_sampel("berdiri", false)
	k.atur_jongkok(true)
	k.bobot_jongkok = 1.0
	await tunggu(0.5)
	await uji_sampel("crouch_diam", true)
	await ukur("crouch_diam")
	laju = 0.95
	k.tree.set("parameters/gerak/blend_position", 0.95)
	k.tree.set("parameters/jongkok/blend_position", 0.95)
	st.call("aktifkan_siaga")
	await tunggu(0.5)
	await uji_sampel("crouch_jalan", true, 1.0)
	mode_bidik = true
	await tunggu(0.6)
	await uji_sampel("crouch_bidik", true)
	await ukur("crouch_bidik")
	cek(st.call("coba_tembak"), "Tembakan saat crouch dilepas")
	await uji_sampel("crouch_recoil", true, 0.35)
	st.senjata_aktif["peluru"] = 2
	cek(st.call("minta_reload"), "Reload saat crouch dimulai")
	await uji_sampel("crouch_reload", true, 1.2)
	k.model.rotation.y = PI * 0.75
	await tunggu(0.4)
	await uji_sampel("crouch_putar", true)
	k.model.rotation.y = 0.0
	# Transisi setengah bobot harus tetap menempel, bukan hanya pose ujung.
	mode_bidik = false
	laju = 0.0
	k.tree.set("parameters/gerak/blend_position", 0.0)
	k.bobot_jongkok = 0.5
	st.call("aktifkan_siaga")
	await tunggu(0.4)
	await uji_sampel("transisi", false)
	k.atur_jongkok(false)
	k.bobot_jongkok = 0.0
	await tunggu(0.6)
	await uji_sampel("berdiri_lagi", false)
	print("UJI_POSE_CROUCH gagal=", gagal)
	physics_frame.disconnect(perbarui_input)
	var peta := current_scene.get_node_or_null("Peta/PetaOSM")
	if peta != null:
		peta.set_process(false)
		peta.muatan.clear()
		for _i in 600:
			if peta.chunk_sedang_muat == "":
				break
			await process_frame
	for jenis in ["AudioStreamPlayer", "AudioStreamPlayer2D", "AudioStreamPlayer3D"]:
		for pemutar in current_scene.find_children("*", jenis, true, false):
			pemutar.call("stop")
			pemutar.set("stream", null)
	current_scene.queue_free()
	current_scene = null
	await create_timer(0.2).timeout
	OS.delay_msec(150)
	quit(mini(gagal, 1))
