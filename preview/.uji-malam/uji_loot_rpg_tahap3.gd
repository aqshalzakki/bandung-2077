extends SceneTree

var gagal := 0
const FOLDER := "res://preview/loot-tahap-3/"
const TMP_SAVE := "user://uji_save_rpg_tmp.json"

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

func ukur_fps(label: String, durasi := 2.5) -> void:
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
	var rpg: Node = kurir.get("data_rpg") as Node
	var st: Node3D = kurir.get("sistem_tembak") as Node3D
	var zona := current_scene.get_node("ZonaKonflikBraga")
	cek(rpg != null, "DataRPG terpasang pada Kurir")
	rpg.set("auto_save", false)

	var sfx_d: Dictionary = st.get("cache_sfx")
	cek(sfx_d.has("tembak_smg") and sfx_d.has("tembak_shotgun"), "Audio CC0 SMG dan Shotgun termuat di SistemTembak")

	# Pindahkan kurir ke Jalan Braga dan tumbangkan musuh untuk memunculkan pilar loot 3D
	kurir.global_position = Vector3(17.8, 0.05, -14.8)
	kurir.rig.rotation.y = PI
	kurir.model.rotation.y = PI
	await process_frame

	# Munculkan 4 pilar loot dari 4 tier berbeda di depan kamera untuk uji visual & pickup
	var loot_cls := preload("res://komponen/loot_dunia.gd")
	var contoh: Array[Dictionary] = [
		rpg.call("buat_senjata", "UMUM", "PISTOL", ""),
		rpg.call("buat_senjata", "LANGKA", "SMG", "EMP"),
		rpg.call("buat_senjata", "EPIK", "SHOTGUN", "API"),
		rpg.call("buat_cyberware", "LEGENDARIS", "RANGKA"),
	]
	for i in contoh.size():
		var l := loot_cls.new()
		zona.add_child(l)
		l.inisialisasi(contoh[i], Vector3(16.0 + float(i) * 1.15, 0.05, -10.5), Vector3(0.0, 0.0, 0.2))
	await create_timer(0.95).timeout
	var jml_loot := get_nodes_in_group("loot_dunia").size()
	cek(jml_loot >= 4, "Pilar loot 3D 4 tier muncul di dunia")
	await simpan_shot("loot_pilar")
	await ukur_fps("braga_loot", 2.5)

	# Uji ambil loot -> masuk Tas Misi
	for ln in get_nodes_in_group("loot_dunia"):
		ln.call("ambil")
	await process_frame
	var tas: Array = rpg.get("tas_misi")
	cek(tas.size() >= 4, "Seluruh loot masuk ke Tas Misi setelah diambil")

	# Uji equip Shotgun SG-12 BRAGA dan cek model 3D berbeda
	var sg_id := str(contoh[2]["id"])
	cek(bool(rpg.call("pasang_item", sg_id, false)), "Shotgun Epik SG-12 BRAGA berhasil di-equip")
	cek(bool(st.get("model_shotgun").visible) and not bool(st.get("model_pistol").visible), "Model 3D Shotgun aktif menggantikan model Pistol")

	# Foto pose Shotgun SG-12 dari samping
	st.set("paksa_bidik", true)
	for _i in 15:
		await process_frame
	var cam_sg := Camera3D.new()
	cam_sg.fov = 42.0
	current_scene.add_child(cam_sg)
	cam_sg.make_current()
	cam_sg.global_position = kurir.global_position + Vector3(-1.15, 1.32, 0.35)
	cam_sg.look_at(kurir.global_position + Vector3(0.0, 1.18, 0.25))
	await process_frame
	await process_frame
	await simpan_shot("shotgun_model")
	kurir.cam.make_current()
	cam_sg.queue_free()
	st.set("paksa_bidik", false)

	# Uji loot dari Drone (ketinggian 2.5m) mendarat di tanah, tidak nyangkut di langit-langit
	var l_drone := loot_cls.new()
	zona.add_child(l_drone)
	l_drone.inisialisasi(rpg.call("buat_senjata", "EPIK", "SMG", "EMP"), Vector3(18.0, 2.55, -10.0), Vector3(0.2, 0.0, 0.2))
	await create_timer(1.1).timeout
	cek(l_drone.global_position.y < 0.40, "Loot dari Drone (y=2.55m) jatuh mendarat di lantai jalan")
	l_drone.queue_free()

	# Uji equip SMG EMP dan Cyberware Rangka Legendaris
	var smg_id := str(contoh[1]["id"])
	var cyb_id := str(contoh[3]["id"])
	cek(bool(rpg.call("pasang_item", smg_id, false)), "SMG Langka (EMP) berhasil di-equip")
	cek(str(st.get("senjata_aktif")["jenis"]) == "SMG" and bool(st.get("senjata_aktif")["otomatis"]) and bool(st.get("model_smg").visible), "SistemTembak beralih ke mode SMG full-auto dengan model 3D SMG")
	cek(bool(rpg.call("pasang_item", cyb_id, false)), "Cyberware Rangka Legendaris berhasil di-equip")
	cek(float(kurir.get("hp_maks")) > 130.0, "Cyberware Rangka menambah HP maksimum pemain")

	# Uji buka UI Inventori & screenshot
	var inv := hud.get("inventori") as CanvasLayer
	cek(inv != null, "InventoriCyber tersedia di HudCyber")
	inv.call("buka")
	await process_frame
	await process_frame
	await simpan_shot("inventori")
	inv.call("tutup")

	# Uji pindah Tas Misi -> Stash dan save/load JSON sementara
	var dipindah := int(rpg.call("pindahkan_tas_ke_stash"))
	cek(dipindah > 0 and (rpg.get("tas_misi") as Array).is_empty(), "Tas Misi berhasil dipindahkan ke Stash aman")
	var kredit_uji := int(rpg.get("kredit")) + 250
	rpg.set("kredit", kredit_uji)
	cek(bool(rpg.call("simpan_progres", TMP_SAVE)), "Simpan progres RPG ke JSON berhasil")
	rpg.set("kredit", 0)
	rpg.get("stash").clear()
	cek(bool(rpg.call("muat_progres", TMP_SAVE)), "Muat ulang progres RPG dari JSON berhasil")
	cek(int(rpg.get("kredit")) == kredit_uji and not (rpg.get("stash") as Array).is_empty(), "Kredit dan Stash pulih identik setelah muat ulang")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP_SAVE))

	# Uji EMP bonus damage ke Drone
	var daftar: Array = zona.get("daftar_musuh")
	var drone: Node3D = daftar[3]
	var hp_d0 := float(drone.get("hp"))
	drone.call("terima_tembakan", 20.0, drone.global_position + Vector3(0.0, 0.35, 0.0), Vector3.FORWARD, Vector3.BACK, "EMP", 0.0)
	cek(float(drone.get("hp")) == hp_d0 - 29.0, "Elemen EMP memberi bonus +45% damage pada Drone (29)")

	print("UJI_LOOT_RPG_TAHAP3 gagal=", gagal)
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
