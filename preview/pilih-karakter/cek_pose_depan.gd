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

	var mc := current_scene.get_node_or_null("MC") as CharacterBody3D
	var cam := Camera3D.new()
	cam.fov = 52.0
	current_scene.add_child(cam)
	cam.current = true
	cam.global_position = mc.global_position + Vector3(-1.1, 1.35, -2.0)
	cam.look_at(mc.global_position + Vector3(0.0, 1.05, 0.0), Vector3.UP)

	var st: Node = mc.get("sistem_tembak") as Node
	if st != null:
		st.call("aktifkan_siaga")
	for _i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("preview/pilih-karakter/cek_male_idle.png")

	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_RIGHT
	ev.pressed = true
	Input.parse_input_event(ev)
	for _i in 25:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("preview/pilih-karakter/cek_male_bidik.png")
	ev.pressed = false
	Input.parse_input_event(ev)
	print("SAVED cek_male_idle & cek_male_bidik")
	quit(0)
