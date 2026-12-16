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
	if menu != null and menu.has_method("buka_kredit"):
		menu.call("buka_kredit", 1)
	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png("preview/menu-kredit/layar_kredit.png")
		print("SAVED layar_kredit.png")
	quit(0)
