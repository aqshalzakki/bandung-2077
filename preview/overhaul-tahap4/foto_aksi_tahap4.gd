extends SceneTree

func _initialize() -> void:
	call_deferred("ambil")

func ambil() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	var zona := current_scene.get_node_or_null("ZonaKonflikBraga")
	if zona != null and zona.has_method("munculkan_skuad"):
		zona.call("munculkan_skuad")
	var kurir := current_scene.get_node("Kurir") as CharacterBody3D
	kurir.global_position = Vector3(17.6, 0.01, -4.2)
	kurir.set("velocity", Vector3.ZERO)
	kurir.get("rig").rotation.y = 0.0
	kurir.get("arm").rotation.x = 0.0
	for _i in 24:
		await process_frame
	var st: Node = kurir.get("sistem_tembak") as Node
	if st != null and st.has_method("coba_tembak"):
		st.call("aktifkan_siaga")
		for _j in 6:
			await process_frame
		st.call("coba_tembak")
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png("preview/overhaul-tahap4/vfx_musuh_aksi.png")
		print("SAVED vfx_musuh_aksi.png")
	quit(0)
