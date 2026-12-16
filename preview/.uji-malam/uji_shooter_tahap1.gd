extends SceneTree

var gagal := 0
const FOLDER := "res://preview/shooter-tahap-1/"

func _initialize() -> void:
	uji.call_deferred()

func cek(ok: bool, pesan: String) -> void:
	print(("OK " if ok else "GAGAL ") + pesan)
	gagal += int(not ok)

func simpan_shot(nama: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(FOLDER + nama + ".png")

func ukur_fps(label: String, durasi := 3.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var dt_list: Array[float] = []
	var t_mulai := Time.get_ticks_usec()
	var t_lalu := t_mulai
	while float(Time.get_ticks_usec() - t_mulai) / 1000000.0 < durasi:
		await process_frame
		var t_kini := Time.get_ticks_usec()
		dt_list.append(float(t_kini - t_lalu) / 1000.0)
		t_lalu = t_kini
	if dt_list.is_empty():
		return
	var jumlah := 0.0
	var maks := 0.0
	for d in dt_list:
		jumlah += d
		maks = maxf(maks, d)
	var rata_ms := jumlah / float(dt_list.size())
	var fps := 1000.0 / maxf(0.001, rata_ms)
	dt_list.sort()
	var p95 := dt_list[mini(dt_list.size() - 1, int(floor(float(dt_list.size()) * 0.95)))]
	print("FPS %s rata=%.1f ms=%.2f p95=%.2f maks=%.2f sampel=%d" % [label, fps, rata_ms, p95, maks, dt_list.size()])

func uji() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	await create_timer(0.8).timeout

	var menu := current_scene.get_node_or_null("MenuCyber")
	if menu != null and menu.has_method("tutup_menu"):
		menu.call("tutup_menu")
	elif menu != null:
		menu.visible = false
	var hud := current_scene.get_node_or_null("HudCyber")
	if hud != null:
		hud.visible = true

	var kurir := current_scene.get_node("Kurir")
	var st: Node3D = kurir.get("sistem_tembak")
	cek(st != null, "SistemTembak terpasang pada Kurir")
	cek(st.get("pivot_senjata") != null, "Model PistolKujang9 terpasang pada tulang tangan kanan")
	var sfx_dict: Dictionary = st.get("cache_sfx")
	var semua_ogg: bool = sfx_dict.size() >= 7
	for k in sfx_dict:
		if not (sfx_dict[k] is AudioStreamOggVorbis):
			semua_ogg = false
	cek(semua_ogg, "Seluruh 7 aset audio CC0 OGG berhasil dimuat (bukan sintetis)")

	# Ukur FPS dasar di awal gang
	await create_timer(0.8).timeout
	await ukur_fps("gang_awal", 3.0)

	# 1. Uji kamera Over-the-Shoulder (bidik) lewat loop _physics_process asli
	st.set("paksa_bidik", true)
	for _i in 35:
		await process_frame
	cek(kurir.arm.position.x > 0.48 and kurir.arm.spring_length < 1.95 and kurir.cam.fov < 56.0, "Kamera Over-the-Shoulder mendekat dan FOV mengecil saat bidik")
	cek(bool(st.get("pivot_senjata").visible), "Model pistol tampil saat siaga/membidik")
	await simpan_shot("bidik")

	# 2. Uji tembak, recoil, muzzle flash, dan cooldown
	var ditembak := {"ok": false}
	st.tembakan_dilepas.connect(func(_p, _n, _k, _s): ditembak["ok"] = true)
	var peluru_awal := int(st.senjata_aktif["peluru"])
	var tembak_ok := bool(st.call("coba_tembak"))
	cek(tembak_ok and ditembak["ok"], "Tembakan pertama berhasil dilepas dan memancarkan sinyal")
	cek(int(st.senjata_aktif["peluru"]) == peluru_awal - 1, "Peluru berkurang 1 setelah menembak")
	cek(float(st.get("kick_senjata")) > 0.5, "Recoil kick senjata aktif saat menembak")
	cek(not bool(st.call("coba_tembak")), "Cooldown fire_rate mencegah tembakan instan ganda")
	await simpan_shot("tembak")

	# 3. Foto pose samping karakter saat membidik (close-up tangan & grip)
	var cam_samping := Camera3D.new()
	cam_samping.fov = 40.0
	current_scene.add_child(cam_samping)
	cam_samping.make_current()
	cam_samping.global_position = kurir.global_position + Vector3(0.95, 1.28, -0.45)
	cam_samping.look_at(kurir.global_position + Vector3(0.05, 1.20, -0.25))
	await process_frame
	await process_frame
	await simpan_shot("samping_pose")

	# 3b. Foto pose low-ready saat lari & saat melompat (tanpa bidik)
	st.set("paksa_bidik", false)
	st.set("sisa_pose_tembak", 0.0)
	st.call("aktifkan_siaga")
	kurir.tree.set("parameters/gerak/blend_position", 4.2)
	st.set("kecepatan_kurir", 4.2)
	for _i in 20:
		await process_frame
	cam_samping.global_position = kurir.global_position + Vector3(1.35, 1.18, -0.55)
	cam_samping.look_at(kurir.global_position + Vector3(0.0, 1.02, -0.10))
	await simpan_shot("low_ready_lari")

	kurir.playback.travel("lompat_udara")
	st.set("sedang_lompat", true)
	for _i in 12:
		await process_frame
	await simpan_shot("lompat_siaga")
	st.set("sedang_lompat", false)
	kurir.playback.travel("gerak")
	kurir.tree.set("parameters/gerak/blend_position", 0.0)
	st.set("paksa_bidik", true)
	for _i in 20:
		await process_frame

	kurir.cam.make_current()
	cam_samping.queue_free()

	# 4. Uji reload
	var mulai_rel := bool(st.call("minta_reload"))
	cek(mulai_rel and bool(st.get("sedang_reload")), "Reload dimulai saat peluru kurang dari kapasitas")
	await create_timer(0.55).timeout
	await simpan_shot("reload")
	await create_timer(0.85).timeout
	cek(not bool(st.get("sedang_reload")) and int(st.senjata_aktif["peluru"]) == int(st.senjata_aktif["kapasitas_mag"]), "Reload selesai dan magasin penuh kembali")
	cek(int(st.senjata_aktif["cadangan"]) == 71, "Amunisi cadangan berkurang sesuai jumlah isi ulang")

	# 5. Uji dash
	var dash_ok := bool(st.call("minta_dash", Vector3(0.0, 0.0, -1.0)))
	cek(dash_ok and bool(st.get("sedang_dash")), "Dash aktif dan mengunci cooldown")
	cek(not bool(st.call("minta_dash", Vector3(0.0, 0.0, -1.0))), "Cooldown mencegah dash beruntun")

	# 6. Uji FPS saat membidik
	await ukur_fps("gang_bidik", 3.0)
	st.set("paksa_bidik", false)

	# 7. Uji HUD saat mengemudi
	if hud != null:
		cek(bool(hud.get("panel_senjata").visible), "PanelSenjata tampil saat berjalan kaki")
		kurir.set("sedang_mengemudi", true)
		await process_frame
		await process_frame
		cek(not bool(hud.get("panel_senjata").visible), "PanelSenjata tersembunyi saat mengemudi")
		kurir.set("sedang_mengemudi", false)

	print("UJI_SHOOTER_TAHAP1 gagal=", gagal)
	var peta := current_scene.get_node_or_null("Peta/PetaOSM")
	if peta != null:
		peta.set_process(false)
		peta.muatan.clear()
		for _i in 600:
			if peta.chunk_sedang_muat == "":
				break
			await process_frame
	current_scene.queue_free()
	current_scene = null
	await create_timer(0.2).timeout
	quit(mini(gagal, 1))
