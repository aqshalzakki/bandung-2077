extends SceneTree

const TEMA := preload("res://ui/tema_cyber.gd")

func _initialize() -> void:
	call_deferred("jalankan")

func tunggu(frame_n: int) -> void:
	for _i in frame_n:
		await process_frame

func simpan_foto(nama: String) -> void:
	DirAccess.make_dir_recursive_absolute("res://preview/ui-cyber/")
	await tunggu(3)
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png("res://preview/ui-cyber/%s.png" % nama)
		print("FOTO_UI ", nama)

func jalankan() -> void:
	change_scene_to_file("res://Braga.tscn")
	await tunggu(4)

	var kualitas := current_scene.get_node("Kualitas")
	kualitas.call("terapkan", 1) # Sedang
	var hud := current_scene.get_node("HudCyber")
	var menu := current_scene.get_node("MenuCyber")
	var kurir := current_scene.get_node("Kurir") as CharacterBody3D

	# 1. Menu Utama
	menu.call("buka_menu_utama")
	await tunggu(6)
	await simpan_foto("menu_utama")

	# 2. Menu Pengaturan
	menu.call("buka_pengaturan", 1)
	await tunggu(4)
	await simpan_foto("menu_pengaturan")

	# 3. HUD Jalan Kaki bersih (tanpa debug, petunjuk habis)
	menu.call("tutup_menu")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.set("sisa_petunjuk", 0.0)
	hud.set("petunjuk_terkunci", false)
	(hud.get("panel_petunjuk") as Control).visible = false
	kurir.global_position = Vector3(-0.32, 0.01, 11.2)
	kurir.rig.rotation.y = 0.0
	kurir.arm.rotation.x = -0.07
	await tunggu(20)
	await simpan_foto("hud_jalan")

	# 4. Dialog Cyberpunk di atas neon Gang Braga
	hud.call("tampilkan_dialog", "MANG DADANG · BATAGOR", "Malam ini Braga ramai, Neng. Hati-hati di tikungan Jalan Asia Afrika, aspalnya lagi licin sehabis hujan.", TEMA.CYAN, 0.0)
	await tunggu(4)
	await simpan_foto("dialog_cyber")
	hud.call("tutup_dialog")

	# 5. HUD Berkendara + Debug F3 + Petunjuk F1
	var motor := current_scene.find_child("MotorBraga", true, false) as RigidBody3D
	if motor != null:
		motor.global_transform = Transform3D(Basis(Vector3.UP, 0.0), Vector3(17.5, 0.45, -4.0))
		motor.linear_velocity = Vector3.ZERO
		kurir.global_position = Vector3(18.4, 0.05, -4.0)
		await tunggu(4)
		motor.call("naik")
		for _w in 90:
			if bool(motor.get("dikendarai")):
				break
			await process_frame
		motor.set("gas_uji", 0.85)
		await tunggu(110)
	hud.call("toggle_debug")
	hud.call("toggle_petunjuk")
	await tunggu(8)
	await simpan_foto("hud_berkendara_debug")

	quit(0)
