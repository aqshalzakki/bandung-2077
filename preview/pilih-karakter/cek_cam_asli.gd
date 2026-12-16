extends SceneTree

func _initialize() -> void:
	call_deferred("ambil")

func ambil() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	for _i in 10:
		await process_frame

	var menu := current_scene.get_node_or_null("MenuCyber")
	if menu != null and menu.has_method("tutup_menu"):
		menu.call("tutup_menu")
	var kwal := current_scene.get_node_or_null("Kualitas")
	var mc := current_scene.get_node_or_null("MC") as CharacterBody3D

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

	for item in [[0, "cam_crouch_female.png"], [1, "cam_crouch_male.png"]]:
		if kwal != null and kwal.has_method("atur_karakter"):
			kwal.call("atur_karakter", item[0], false)
		for _i in 22:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("preview/pilih-karakter/" + item[1])
		print("SAVED ", item[1])

	ev_rmb.pressed = false; Input.parse_input_event(ev_rmb)
	ev_w.pressed = false; Input.parse_input_event(ev_w)
	ev_ctrl.pressed = false; Input.parse_input_event(ev_ctrl)
	quit(0)
