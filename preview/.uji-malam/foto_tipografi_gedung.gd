extends SceneTree

func _initialize() -> void:
	call_deferred("jalankan")

func tunggu(frame_n: int) -> void:
	for _i in frame_n:
		await process_frame

func simpan_foto(cam: Camera3D, nama: String, pos: Vector3, target: Vector3, fov := 54.0) -> void:
	DirAccess.make_dir_recursive_absolute("res://preview/tipografi-gedung/")
	cam.global_position = pos
	cam.look_at(target, Vector3.UP)
	cam.fov = fov
	cam.make_current()
	await tunggu(12)
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png("res://preview/tipografi-gedung/%s.png" % nama)
		print("FOTO_TIPOGRAFI ", nama)

func jalankan() -> void:
	change_scene_to_file("res://Braga.tscn")
	await tunggu(6)

	var kualitas := current_scene.get_node("Kualitas")
	kualitas.call("terapkan", 1) # Sedang
	var menu := current_scene.get_node_or_null("MenuCyber")
	if menu != null:
		menu.call("tutup_menu")
	var hud := current_scene.get_node_or_null("HudCyber")
	if hud != null:
		hud.visible = false
	var mini := current_scene.find_child("MinimapHUD", true, false)
	if mini != null:
		mini.visible = false

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var cam := Camera3D.new()
	current_scene.add_child(cam)

	await simpan_foto(cam, "gang_bengkel_neon", Vector3(0.45, 1.75, 14.0), Vector3(-1.3, 2.1, 7.5), 55.0)
	await simpan_foto(cam, "braga_etalase_miring", Vector3(16.0, 2.35, -3.5), Vector3(12.2, 2.8, 2.5), 52.0)
	await simpan_foto(cam, "braga_mahkota_gedung", Vector3(18.5, 5.5, -2.5), Vector3(12.0, 13.6, -11.0), 50.0)

	quit(0)
