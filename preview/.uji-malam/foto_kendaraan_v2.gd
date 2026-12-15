extends SceneTree

func _initialize() -> void:
	foto.call_deferred()

func foto() -> void:
	if "--dunia" in OS.get_cmdline_user_args():
		await foto_dalam_game()
		return
	var dunia := Node3D.new()
	root.add_child(dunia)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("161f2b")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c2d4e8")
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment.ssao_enabled = true
	root.msaa_3d = Viewport.MSAA_4X
	dunia.add_child(env)
	for info in [[Vector3(-32, -35, 0), Color("fff1da"), 2.6], [Vector3(-25, 135, 0), Color("86cfff"), 1.4]]:
		var lampu := DirectionalLight3D.new()
		lampu.rotation_degrees = info[0]
		lampu.light_color = info[1]
		lampu.light_energy = info[2]
		lampu.shadow_enabled = true
		dunia.add_child(lampu)
	var lantai := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(200, 200)
	lantai.mesh = mesh
	lantai.position.y = 0.10
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("222e3a")
	mat.roughness = 0.7
	lantai.material_override = mat
	dunia.add_child(lantai)
	var kamera := Camera3D.new()
	kamera.fov = 38
	dunia.add_child(kamera)
	kamera.make_current()
	var prefix := "sebelum"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--prefix="):
			prefix = arg.trim_prefix("--prefix=")
	for jenis in [0, 1]:
		var kendaraan = load("res://komponen/KendaraanKendarai.tscn").instantiate()
		kendaraan.jenis = jenis
		kendaraan.freeze = true
		kendaraan.warna_bodi = "b84938" if jenis == 1 else "b8c0bd"
		kendaraan.warna_aksen = "76ded0"
		dunia.add_child(kendaraan)
		kendaraan.set_physics_process(false)
		for mi in kendaraan.find_children("*", "MeshInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var nama := "motor" if jenis == 1 else "mobil"
		for sudut in ["depan", "belakang"]:
			var jarak := 0.67 if jenis == 1 else 1.0
			kamera.position = Vector3(4.2, 2.7, 5.8 if sudut == "depan" else -5.8) * jarak * 0.72
			kamera.look_at(Vector3(0, 0.66, 0))
			await create_timer(0.5).timeout
			await RenderingServer.frame_post_draw
			var jalur := "res://preview/kendaraan-v2/%s_%s_%s.png" % [prefix, nama, sudut]
			root.get_texture().get_image().save_png(jalur)
			print("FOTO_KENDARAAN ", jalur)
		kendaraan.queue_free()
		await process_frame
	dunia.queue_free()
	await create_timer(0.2).timeout
	quit()

func foto_dalam_game() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	var kurir := current_scene.get_node("Kurir")
	kurir.set_physics_process(false)
	kurir.visible = false
	var kamera := Camera3D.new()
	kamera.fov = 48
	current_scene.add_child(kamera)
	kamera.make_current()
	await create_timer(2.0).timeout
	for nama in ["MotorBraga", "MobilBraga"]:
		var kendaraan := current_scene.find_child(nama, true, false) as Node3D
		var jarak := 0.67 if nama == "MotorBraga" else 1.0
		kamera.global_position = kendaraan.to_global(Vector3(3.4, 2.0, 4.2) * jarak)
		kamera.look_at(kendaraan.to_global(Vector3(0, 0.65, 0)))
		await create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://preview/kendaraan-v2/game_" + nama + ".png")
		print("FOTO_GAME ", nama)
	quit()
