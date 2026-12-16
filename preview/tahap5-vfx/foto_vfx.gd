extends SceneTree

const VFX := preload("res://komponen/vfx_tempur.gd")

func _initialize() -> void:
	call_deferred("ambil")

func ambil() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	var kurir := current_scene.get_node("Kurir") as CharacterBody3D
	kurir.global_position = Vector3(17.8, 0.01, 4.0)
	kurir.set("velocity", Vector3.ZERO)
	kurir.get("rig").rotation.y = PI
	kurir.get("arm").rotation.x = 0.0
	for _i in 30:
		await process_frame
	# Picu ledakan EMP kuat + percikan EMP & API tepat di depan kamera Jalan Braga
	VFX.ledak_cyber(current_scene, Vector3(17.8, 1.15, 7.6), true)
	VFX.percik(current_scene, Vector3(17.1, 1.2, 7.2), Vector3(0.4, 0.8, -0.3), "EMP")
	VFX.percik(current_scene, Vector3(18.5, 1.2, 7.2), Vector3(-0.4, 0.8, -0.3), "API")
	for _i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png("preview/tahap5-vfx/vfx_aksi.png")
		print("SAVED vfx_aksi.png")
	quit(0)
