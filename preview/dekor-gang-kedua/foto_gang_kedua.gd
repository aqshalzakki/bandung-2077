extends SceneTree

func _initialize() -> void:
	call_deferred("ambil")

func ambil() -> void:
	var prefix := "sebelum_"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--prefix="):
			prefix = arg.trim_prefix("--prefix=")
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	for _i in 18:
		await process_frame
	var cam := Camera3D.new()
	cam.fov = 62.0
	current_scene.add_child(cam)
	cam.current = true
	var sudut := [
		["gang2_masuk", Vector3(11.6, 1.65, 17.3), Vector3(3.0, 1.9, 17.2)],
		["gang2_pelataran", Vector3(-4.2, 1.65, 17.6), Vector3(7.5, 2.0, 17.2)],
	]
	for s in sudut:
		cam.global_position = s[1]
		cam.look_at(s[2], Vector3.UP)
		for _j in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		if img != null:
			img.save_png("preview/dekor-gang-kedua/" + prefix + s[0] + ".png")
			print("SAVED ", prefix + s[0] + ".png")
	quit(0)
