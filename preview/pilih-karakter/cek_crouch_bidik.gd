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
	var mc := current_scene.get_node_or_null("MC") as CharacterBody3D
	var cam := Camera3D.new()
	cam.fov = 52.0
	current_scene.add_child(cam)
	cam.current = true

	var ev_ctrl := InputEventKey.new()
	ev_ctrl.keycode = KEY_CTRL
	ev_ctrl.physical_keycode = KEY_CTRL
	ev_ctrl.pressed = true
	Input.parse_input_event(ev_ctrl)

	var ev_w := InputEventKey.new()
	ev_w.keycode = KEY_W
	ev_w.physical_keycode = KEY_W
	ev_w.pressed = true
	Input.parse_input_event(ev_w)

	var ev_rmb := InputEventMouseButton.new()
	ev_rmb.button_index = MOUSE_BUTTON_RIGHT
	ev_rmb.pressed = true
	Input.parse_input_event(ev_rmb)

	for item in [[0, "sesudah_crouch_female.png"], [1, "sesudah_crouch_male.png"]]:
		if kwal != null and kwal.has_method("atur_karakter"):
			kwal.call("atur_karakter", item[0], false)
		for _i in 22:
			await process_frame
		cam.global_position = mc.global_position + Vector3(-1.1, 1.15, -1.9)
		cam.look_at(mc.global_position + Vector3(0.0, 0.78, 0.0), Vector3.UP)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("preview/pilih-karakter/" + item[1])
		print("SAVED ", item[1])

	ev_rmb.pressed = false; Input.parse_input_event(ev_rmb)
	ev_w.pressed = false; Input.parse_input_event(ev_w)
	for _i in 24:
		await process_frame
	cam.global_position = mc.global_position + Vector3(-1.1, 1.15, -1.9)
	cam.look_at(mc.global_position + Vector3(0.0, 0.78, 0.0), Vector3.UP)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("preview/pilih-karakter/sesudah_crouch_idle_male.png")
	print("SAVED sesudah_crouch_idle_male.png")
	ev_ctrl.pressed = false; Input.parse_input_event(ev_ctrl)
	cam.current = false
	var mc_cam := mc.get("cam") as Camera3D
	if mc_cam != null:
		mc_cam.current = true
	for _s in 7:
		var ev_sc := InputEventMouseButton.new()
		ev_sc.button_index = MOUSE_BUTTON_WHEEL_UP
		ev_sc.pressed = true
		Input.parse_input_event(ev_sc)
	for _i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("preview/pilih-karakter/sesudah_closeup_cam.png")
	print("SAVED sesudah_closeup_cam.png jarak=", mc.get("jarak_kamera"))
	quit(0)
