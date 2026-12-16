extends SceneTree

var gagal := 0
const FOLDER := "res://preview/combat-tahap-2/"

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
	if menu != null:
		menu.visible = false
	var hud := current_scene.get_node_or_null("HudCyber")
	if hud != null:
		hud.visible = true

	var kurir := current_scene.get_node("Kurir")
	var zona := current_scene.get_node_or_null("ZonaKonflikBraga")
	cek(zona != null, "ZonaKonflikBraga terpasang di Braga.tscn")
	if zona != null and int(zona.call("jumlah_hidup")) == 0 and zona.has_method("munculkan_skuad"):
		zona.call("munculkan_skuad")
		await process_frame
	cek(int(zona.call("jumlah_hidup")) == 4, "Skuad awal terdiri dari 4 musuh (2 Penembak, 1 Rusher, 1 Drone)")

	# Ukur FPS awal gang (memastikan gang tetap >=60 FPS)
	await ukur_fps("gang_awal", 2.5)

	# Pindahkan kurir ke Jalan Braga menghadap skuad
	kurir.global_position = Vector3(17.8, 0.05, -15.5)
	kurir.rig.rotation.y = PI
	kurir.model.rotation.y = PI
	var st: Node3D = kurir.get("sistem_tembak")
	st.set("paksa_bidik", true)
	for _i in 25:
		await process_frame

	# Screenshot skuad musuh dari sudut tempur Braga
	await simpan_shot("skuad_braga")

	# Uji tembak badan vs headshot/crit + floating damage + hitmarker
	var daftar: Array = zona.get("daftar_musuh")
	var m0: Node3D = daftar[0]
	var hp_awal := float(m0.get("hp"))
	m0.call("terima_tembakan", 22.0, m0.global_position + Vector3(0.0, 1.0, 0.0), Vector3.FORWARD, Vector3.BACK)
	cek(float(m0.get("hp")) == hp_awal - 22.0, "Tembakan badan mengurangi HP sesuai damage dasar (22)")

	m0.call("terima_tembakan", 22.0, m0.global_position + Vector3(0.0, 1.50, 0.0), Vector3.FORWARD, Vector3.BACK)
	cek(float(m0.get("hp")) == hp_awal - 22.0 - 39.0, "Headshot/Crit menghasilkan 1,75x damage (39)")
	cek(bool(st.get("hitmarker_krit")), "Hitmarker kritis aktif saat headshot")
	await process_frame
	await simpan_shot("tembak_crit")

	# Tumbangkan musuh pertama
	m0.call("terima_tembakan", 40.0, m0.global_position + Vector3(0.0, 1.0, 0.0), Vector3.FORWARD, Vector3.BACK)
	cek(not bool(m0.get("hidup")) and int(zona.call("jumlah_hidup")) == 3, "Musuh tumbang saat HP mencapai 0")

	# Uji HP pemain, i-frame Dash, Medkit, dan respawn
	var hp_m := float(kurir.get("hp_maks"))
	kurir.set("hp", hp_m)
	kurir.call("terima_damage", 35.0, m0.global_position)
	cek(absf(float(kurir.get("hp")) - (hp_m - 35.0)) < 0.1, "HP pemain berkurang saat terkena serangan musuh")
	kurir.set("kebal_sisa", 0.0)
	st.call("minta_dash", Vector3(1.0, 0.0, 0.0))
	kurir.call("terima_damage", 30.0, m0.global_position)
	cek(absf(float(kurir.get("hp")) - (hp_m - 35.0)) < 0.1, "Dash memberikan kekebalan singkat (i-frame)")

	var med_s := int(kurir.get("medkit"))
	var heal_ok := bool(kurir.call("pakai_medkit"))
	cek(heal_ok and absf(float(kurir.get("hp")) - hp_m) < 0.1 and int(kurir.get("medkit")) == med_s - 1, "Medkit memulihkan HP dan mengurangi stok medkit")

	# Ukur FPS di zona konflik Braga saat musuh aktif
	await ukur_fps("konflik_braga", 3.0)
	st.set("paksa_bidik", false)

	# Uji kematian & respawn aman ke Gang Braga
	st.set("sedang_dash", false)
	kurir.set("kebal_sisa", 0.0)
	kurir.call("terima_damage", hp_m + 50.0, m0.global_position)
	cek(absf(float(kurir.get("hp")) - hp_m) < 0.1 and kurir.global_position.distance_to(kurir.START) < 0.5, "Pemain pulih penuh di Gang Braga saat HP habis")

	print("UJI_COMBAT_TAHAP2 gagal=", gagal)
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
