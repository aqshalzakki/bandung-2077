extends SceneTree

func _initialize() -> void:
	call_deferred("ambil")

func ambil() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	for _i in 10:
		await process_frame

	var kwal := current_scene.get_node_or_null("Kualitas")
	if kwal != null and kwal.has_method("atur_karakter"):
		kwal.call("atur_karakter", 1, false)
	for _i in 10:
		await process_frame

	var mc := current_scene.get_node_or_null("MC")
	var st: Node = mc.get("sistem_tembak") as Node
	if st != null:
		st.call("aktifkan_siaga")
		st.set("membidik", true)
	for _i in 18:
		await process_frame
	if st != null:
		st.call("coba_tembak")
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("preview/pilih-karakter/male_tembak.png")
	print("SAVED male_tembak.png")

	if st != null:
		st.set("membidik", false)
		st.call("minta_reload")
	for _i in 22:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("preview/pilih-karakter/male_reload.png")
	print("SAVED male_reload.png")
	quit(0)
