extends SceneTree

func _initialize() -> void:
	call_deferred("ambil")

func ambil() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	for _i in 12:
		await process_frame

	var menu := current_scene.get_node_or_null("MenuCyber")
	var kwal := current_scene.get_node_or_null("Kualitas")

	# 1. Screenshot Menu Utama dengan pemilih KARAKTER (Female / Male)
	if menu != null and menu.has_method("buka_menu_utama"):
		menu.call("buka_menu_utama")
	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("preview/pilih-karakter/menu_pilih_karakter.png")
	print("SAVED menu_pilih_karakter.png")

	# 2. Tutup menu, foto MC Female
	if menu != null and menu.has_method("tutup_menu"):
		menu.call("tutup_menu")
	if kwal != null and kwal.has_method("atur_karakter"):
		kwal.call("atur_karakter", 0, false)
	for _i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("preview/pilih-karakter/mc_female.png")
	print("SAVED mc_female.png")

	# 3. Ganti ke MC Male (Neon Sentinel), siaga senjata, lalu foto
	if kwal != null and kwal.has_method("atur_karakter"):
		kwal.call("atur_karakter", 1, false)
	for _i in 10:
		await process_frame
	var mc := current_scene.get_node_or_null("MC")
	if mc != null:
		var st: Node = mc.get("sistem_tembak") as Node
		if st != null and st.has_method("aktifkan_siaga"):
			st.call("aktifkan_siaga")
	for _i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("preview/pilih-karakter/mc_male.png")
	print("SAVED mc_male.png")
	quit(0)
