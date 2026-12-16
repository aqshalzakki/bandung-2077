extends SceneTree

var gagal := 0
const FOLDER := "res://preview/gig-tahap-4/"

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
	rpg.set("auto_save", false)
	var sg := current_scene.get_node_or_null("SistemGig")
	cek(sg != null, "SistemGig terpasang di Braga.tscn")
	cek(sg.get("terminal_fixer") != null, "Terminal Fixer Kang Raka terpasang di Gang Braga")

	# 1. Foto Terminal Fixer di Gang Braga & ukur FPS awal gang
	await ukur_fps("gang_fixer", 2.5)
	await simpan_shot("terminal_fixer")

	# 2. Uji buka UI Terminal Fixer & beli Medkit
	var fx := hud.get("fixer_ui") as CanvasLayer
	cek(fx != null, "FixerCyber UI tersedia di HudCyber")
	rpg.set("kredit", 1000)
	fx.call("buka")
	await process_frame
	await process_frame
	await simpan_shot("ui_fixer")
	var med_awal := int(kurir.get("medkit"))
	fx.call("_beli_medkit")
	cek(int(kurir.get("medkit")) == med_awal + 1 and int(rpg.get("kredit")) == 880, "Beli Medkit di Toko Fixer berhasil dan memotong 120 Kredit")
	var stash_awal := (rpg.get("stash") as Array).size()
	fx.call("_beli_peti")
	cek((rpg.get("stash") as Array).size() == stash_awal + 1 and int(rpg.get("kredit")) == 430, "Beli Peti Misteri Epik/Legendaris masuk ke Stash")
	fx.call("tutup")

	# 3. Mulai Gig 01 (Braga Utara) dan cek Bos Elite + PanelMisi
	cek(bool(sg.call("mulai_gig", "gig_braga_utara")), "Kontrak Gig 01 Braga Utara berhasil dimulai")
	cek(int(sg.call("jumlah_musuh_gig")) == 5, "Skuad Gig 01 memunculkan 5 musuh termasuk 1 Bos Elite")
	var daftar_m: Array = sg.get("musuh_gig")
	var bos: Node3D = daftar_m[4]
	cek(bool(bos.get("is_elite")) and float(bos.get("hp_maks")) >= 180.0, "Bos Elite memiliki HP tebal dan penanda elite")

	kurir.global_position = Vector3(17.8, 0.05, -13.5)
	kurir.rig.rotation.y = PI
	kurir.model.rotation.y = PI
	await process_frame
	await process_frame
	await simpan_shot("gig_bos")
	await ukur_fps("gig_tempur", 2.5)

	# 4. Uji penalti mati Extraction (Tas Misi hangus, Stash aman)
	rpg.call("tambah_ke_tas", rpg.call("buat_senjata", "EPIK", "SMG", "EMP"))
	var stash_sblm := (rpg.get("stash") as Array).size()
	cek(not (rpg.get("tas_misi") as Array).is_empty(), "Item uji masuk ke Tas Misi")
	kurir.set("kebal_sisa", 0.0)
	kurir.call("terima_damage", 999.0, Vector3.ZERO)
	cek((rpg.get("tas_misi") as Array).is_empty(), "Isi Tas Misi hangus saat pemain mati sebelum ekstraksi")
	cek((rpg.get("stash") as Array).size() == stash_sblm, "Stash Aman tetap utuh saat pemain mati")

	# 5. Tumbangkan seluruh skuad Gig -> fase EKSTRAKSI -> pulang ke Gang Braga -> hadiah cair
	kurir.global_position = Vector3(17.8, 0.05, -13.5)
	for m in daftar_m:
		if is_instance_valid(m) and bool(m.get("hidup")):
			m.call("terima_tembakan", 500.0, m.global_position + Vector3(0.0, 1.0, 0.0), Vector3.FORWARD, Vector3.BACK)
	await process_frame
	cek(int(sg.get("fase")) == 2, "Fase berubah ke EKSTRAKSI setelah seluruh musuh & Bos tumbang")

	# Ambil 1 loot lalu pulang ke Pos Aman Gang Braga
	rpg.call("tambah_ke_tas", rpg.call("buat_cyberware", "LEGENDARIS", "OPTIK"))
	var kr_sblm := int(rpg.get("kredit"))
	var st_sblm := (rpg.get("stash") as Array).size()
	kurir.global_position = Vector3(0.0, 0.05, 10.5)
	await process_frame
	await process_frame
	cek(int(sg.get("fase")) == 0, "Ekstraksi selesai dan kembali ke fase BEBAS saat pulang ke Gang Braga")
	cek(int(rpg.get("kredit")) == kr_sblm + 350, "Hadiah +350 Kredit Gig cair saat ekstraksi")
	cek((rpg.get("stash") as Array).size() == st_sblm + 1 and (rpg.get("tas_misi") as Array).is_empty(), "Loot Tas Misi aman dipindahkan ke Stash saat ekstraksi")

	# 6. Uji jual item di Inventori
	var id_jual := str((rpg.get("stash") as Array)[-1]["id"])
	var dapat := int(rpg.call("jual_item", id_jual, true))
	cek(dapat >= 500, "Jual item Legendaris dari Stash menambah Kredit (+550)")

	print("UJI_GIG_EKSTRAKSI_TAHAP4 gagal=", gagal)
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
