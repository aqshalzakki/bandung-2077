extends SceneTree

func _initialize() -> void:
	call_deferred("ambil")

func ambil() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	for _i in 20:
		await process_frame
	var pb := current_scene.find_child("PejalanBraga", true, false)
	var target := Vector3(14.8, 1.15, 1.2)
	if pb != null:
		var pos_arr = pb.get("posisi_pejalan")
		if pos_arr is PackedVector3Array and pos_arr.size() > 0:
			var p: Vector3 = pos_arr[0]
			target = Vector3(p.x, 1.15, p.z)
	var cam := Camera3D.new()
	cam.fov = 42.0
	current_scene.add_child(cam)
	cam.global_position = target + Vector3(1.85, 0.35, 1.15)
	cam.look_at(target, Vector3.UP)
	cam.current = true
	for _i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png("preview/overhaul-npc/npc_closeup.png")
		print("SAVED npc_closeup.png")
	quit(0)
