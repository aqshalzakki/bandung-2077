extends "res://preview/.uji-malam/uji_pose_crouch.gd"

func _initialize() -> void:
	folder = "res://preview/crouch-mixamo/hasil/"
	if "--tanpa-senjata" in OS.get_cmdline_user_args():
		folder = "res://preview/crouch-tanpa-senjata/hasil/"
	super._initialize()

func sampel_tanpa_senjata(nama: String) -> void:
	var rata := Vector2.ZERO
	var jumlah := 0
	for _i in 90:
		await process_frame
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
		var dada: Vector3 = tulang_akhir["Spine2"].origin
		rata += Vector2(tulang_akhir["LeftHand"].origin.y - dada.y, tulang_akhir["RightHand"].origin.y - dada.y)
		jumlah += 1
	rata /= jumlah
	print("LENGAN_NETRAL ", nama, " tinggi_relatif_dada=", rata)
	cek(rata.x < -0.12 and rata.y < -0.12, nama + " kedua tangan turun, tidak membidik")
	cek(st.bobot_siaga < 0.01 and not st.pivot_senjata.is_visible_in_tree(), nama + " senjata tersimpan dan IK siaga sudah selesai")
	cek(k.playback.get_current_node() == &"jongkok", nama + " tetap memakai klip crouch")
	await foto(nama)

func sampel(nama: String, durasi := 0.6) -> void:
	# Sudut mengikuti klip sumber: idle ~16°, jalan ~30°, tanpa dipaksa ke pose lama.
	await uji_sampel(nama, false, durasi)
	var hips: Vector3 = tulang_akhir["Hips"].origin - k.global_position
	cek(hips.y > 0.35 and hips.y < 0.85, nama + " tinggi pinggul normal, tidak diturunkan dua kali")
	cek(k.playback.get_current_node() == &"jongkok", nama + " memakai state animasi jongkok")
	cek(st.mesh_rok != null and st.bobot_rok_sebelum.length() > 0.05, nama + " koreksi rok mengikuti paha yang terangkat")
	if nama == "crouch_bidik":
		var maju: Vector3 = -k.model.global_basis.z
		var arah: Vector3 = (maju * cos(st.sudut_aim_pitch) + Vector3.UP * sin(st.sudut_aim_pitch)).normalized()
		var target: Vector3 = tulang_akhir["Spine2"].origin + k.model.global_basis.x * 0.10 + arah * 0.37 + Vector3.UP * 0.09
		var selisih: float = tulang_akhir["RightHand"].origin.distance_to(target)
		print("IK_BIDIK selisih_target=", selisih)
		cek(selisih < 0.025, "Tangan kanan mencapai target bidik dada (<2.5cm)")
		cek(st.pivot_senjata.global_basis.z.dot(arah) > 0.99, "Laras mengikuti arah bidik, tidak mengarah ke atas")

func uji() -> void:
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
	hud.get("panel_petunjuk").visible = false
	hud.get("panel_debug").visible = true
	hud.set("debug_aktif", true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if DisplayServer.get_name() != "headless":
		var dunia := current_scene.get_node_or_null("Peta/PetaOSM")
		for _i in 1200:
			if dunia == null or (str(dunia.get("chunk_sedang_muat")) == "" and (dunia.get("muatan") as Array).is_empty()):
				break
			await process_frame
		await create_timer(3.0).timeout
	await ukur("awal_gang")
	var player: AnimationPlayer = k.model.find_child("AnimationPlayer", true, false)
	for nama in ["idle", "walk", "run", "lompat_awal", "lompat_udara", "lompat_mendarat", "crouch_idle", "crouch_walk"]:
		cek(player.has_animation(nama), "Klip tersedia " + nama)
	cek(skel.find_child("PoseJongkok", false, false) == null, "Modifier crouch prosedural sudah diganti")
	for nama in ["crouch_idle", "crouch_walk"]:
		var anim := player.get_animation(nama)
		var ketemu := false
		for i in anim.get_track_count():
			if anim.track_get_type(i) != Animation.TYPE_POSITION_3D or not "Hips" in str(anim.track_get_path(i)):
				continue
			ketemu = true
			var awal: Vector3 = anim.track_get_key_value(i, 0)
			var akhir: Vector3 = anim.track_get_key_value(i, anim.track_get_key_count(i) - 1)
			var delta := skel.global_basis * (akhir - awal)
			var drift := Vector2(delta.x, delta.z).length()
			print("ROOT ", nama, " drift=", drift, " durasi=", anim.length)
			cek(drift < 0.0001, nama + " root motion horizontal <0.1mm")
		cek(ketemu, nama + " mempunyai track root untuk diperiksa")
	for m in get_nodes_in_group("musuh_cyber"):
		m.set_physics_process(false)
	k.global_position = Vector3(18.0, 0.05, 1.0)
	k.model.rotation.y = 0.0
	k.model.visible = true
	kamera_pose = Camera3D.new()
	kamera_pose.fov = 45.0
	current_scene.add_child(kamera_pose)
	kamera_pose.global_position = Vector3(19.0, 1.45, -1.6)
	kamera_pose.look_at(k.global_position + Vector3.UP * 0.7)
	kamera_pose.make_current()
	siaga = true
	await tunggu(0.7)
	await uji_sampel("berdiri", false)
	k.atur_jongkok(true)
	k.bobot_jongkok = 1.0
	await uji_sampel("transisi_crouch", false, 0.2)
	await tunggu(0.6)
	await sampel("crouch_idle")
	await ukur("crouch_idle")
	var asal := k.global_position
	laju = 0.95
	k.tree.set("parameters/jongkok/blend_position", laju)
	await tunggu(0.5)
	await sampel("crouch_walk", 1.6)
	cek(k.global_position == asal, "Animasi jalan tidak menggeser CharacterBody")
	siaga = false
	# Biarkan timeout asli 4,5 detik menyimpan senjata, tanpa memaksa bobot IK.
	await tunggu(5.5)
	await sampel_tanpa_senjata("crouch_walk_tanpa_senjata")
	await ukur("crouch_walk_tanpa_senjata")
	laju = 0.0
	k.tree.set("parameters/jongkok/blend_position", laju)
	await tunggu(0.5)
	await sampel_tanpa_senjata("crouch_idle_tanpa_senjata")
	laju = 0.95
	k.tree.set("parameters/jongkok/blend_position", laju)
	mode_bidik = true
	await tunggu(0.6)
	await sampel("crouch_bidik")
	await ukur("crouch_bidik")
	cek(st.call("coba_tembak"), "Tembak saat crouch")
	await sampel("crouch_recoil", 0.35)
	st.senjata_aktif["peluru"] = 2
	cek(st.call("minta_reload"), "Reload saat crouch")
	await sampel("crouch_reload", 1.3)
	mode_bidik = false
	await tunggu(5.5)
	await sampel_tanpa_senjata("crouch_walk_selesai_bidik")
	mode_bidik = true
	await tunggu(0.6)
	k.model.rotation.y = PI * 0.75
	await tunggu(0.4)
	await sampel("crouch_putar")
	k.model.rotation.y = 0.0
	k.atur_jongkok(false)
	k.bobot_jongkok = 0.0
	await uji_sampel("transisi_berdiri", false, 0.2)
	mode_bidik = false
	laju = 0.0
	await tunggu(0.6)
	cek(k.playback.get_current_node() == &"gerak", "Kembali ke locomotion berdiri")
	await uji_sampel("berdiri_lagi", false)
	cek(st.bobot_rok_sebelum == Vector2.ZERO, "Koreksi rok kembali nol saat berdiri")
	print("UJI_CROUCH_MIXAMO gagal=", gagal)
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
