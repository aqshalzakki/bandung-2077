extends SceneTree

const TEMA := preload("res://ui/tema_cyber.gd")

func _initialize() -> void:
	call_deferred("uji")

func uji() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame

	var gagal := 0
	var root := current_scene
	var tema: Theme = TEMA.dapatkan_tema()
	if tema == null:
		push_error("tema_cyber.tres gagal dimuat.")
		quit(1)
		return

	var f_judul := tema.get_font("font", "JudulCyber")
	var f_teks := tema.get_font("font", "TeksDialog")
	var f_mono := tema.get_font("font", "DataKecil")
	if f_judul == null or not f_judul.resource_path.ends_with("Rajdhani-Bold.ttf"):
		push_error("Font JudulCyber bukan Rajdhani-Bold.ttf: %s" % str(f_judul))
		gagal += 1
	if f_teks == null or not f_teks.resource_path.contains("Exo2"):
		push_error("Font TeksDialog bukan Exo 2: %s" % str(f_teks))
		gagal += 1
	if f_mono == null or not f_mono.resource_path.contains("ShareTechMono"):
		push_error("Font DataKecil bukan ShareTechMono: %s" % str(f_mono))
		gagal += 1

	var hud := root.get_node_or_null("HudCyber")
	var menu := root.get_node_or_null("MenuCyber")
	var kualitas := root.get_node_or_null("Kualitas")
	if hud == null or menu == null or kualitas == null:
		push_error("HudCyber / MenuCyber / Kualitas tidak ditemukan.")
		quit(1)
		return

	# Cek panel HUD dasar
	var p_lok := hud.get("panel_lokasi") as Control
	var p_hp := hud.get("panel_hp") as Control
	var p_kec := hud.get("panel_kecepatan") as Control
	var p_dbg := hud.get("panel_debug") as Control
	var p_hint := hud.get("panel_petunjuk") as Control
	var p_dlg := hud.get("panel_dialog") as Control
	if p_lok == null or p_hp == null or p_kec == null or p_dbg == null or p_hint == null or p_dlg == null:
		push_error("Komponen HudCyber tidak lengkap.")
		gagal += 1
	else:
		if p_kec.visible:
			push_error("Speedometer seharusnya tersembunyi saat jalan kaki.")
			gagal += 1
		if p_dbg.visible:
			push_error("Debug seharusnya tersembunyi secara default sebelum F3.")
			gagal += 1
		hud.call("toggle_debug")
		if not p_dbg.visible:
			push_error("Debug gagal muncul saat F3 / toggle_debug().")
			gagal += 1
		hud.call("toggle_debug")
		if p_dbg.visible:
			push_error("Debug gagal sembunyi saat F3 kedua.")
			gagal += 1

		hud.call("toggle_petunjuk")
		if not p_hint.visible:
			push_error("Petunjuk F1 gagal tampil.")
			gagal += 1
		hud.call("toggle_petunjuk")
		if p_hint.visible:
			push_error("Petunjuk F1 gagal tutup.")
			gagal += 1

		hud.call("tampilkan_dialog", "PAK UJANG", "Batagor panas dulu, Neng!", TEMA.CYAN, 0.0)
		if not p_dlg.visible:
			push_error("DialogCyber gagal tampil.")
			gagal += 1
		hud.call("tutup_dialog")
		if p_dlg.visible:
			push_error("DialogCyber gagal tutup.")
			gagal += 1

	# Cek MenuCyber & Pengaturan Ukuran Teks (tanpa menulis preferensi)
	menu.call("buka_menu_utama")
	if not bool(menu.visible) or not paused:
		push_error("Menu Utama gagal membuka atau mem-pause game.")
		gagal += 1
	menu.call("buka_pengaturan", 1)
	if not bool((menu.get("panel_pengaturan") as Control).visible):
		push_error("Panel Pengaturan gagal tampil.")
		gagal += 1

	kualitas.call("atur_skala_teks", 0, false)
	var sz_kecil := tema.get_font_size("font_size", "JudulCyber")
	kualitas.call("atur_skala_teks", 1, false)
	var sz_sedang := tema.get_font_size("font_size", "JudulCyber")
	kualitas.call("atur_skala_teks", 2, false)
	var sz_besar := tema.get_font_size("font_size", "JudulCyber")
	if not (sz_kecil < sz_sedang and sz_sedang < sz_besar):
		push_error("Skala ukuran teks tidak urut: %d / %d / %d" % [sz_kecil, sz_sedang, sz_besar])
		gagal += 1
	kualitas.call("atur_skala_teks", 1, false)

	menu.call("tutup_menu")
	if paused:
		push_error("Game masih paused setelah tutup_menu().")
		gagal += 1
	menu.call("buka_pause")
	if not paused or not bool((menu.get("panel_pause") as Control).visible):
		push_error("Menu Pause gagal tampil.")
		gagal += 1
	menu.call("tutup_menu")

	print("UJI_UI_CYBER skala=%d/%d/%d gagal=%d" % [sz_kecil, sz_sedang, sz_besar, gagal])
	quit(gagal)
