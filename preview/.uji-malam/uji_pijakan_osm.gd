extends SceneTree

func _initialize() -> void:
	call_deferred("uji")

func uji() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	var peta := current_scene.get_node("Peta/PetaOSM")
	var kamera := Camera3D.new()
	current_scene.add_child(kamera)
	kamera.make_current()
	var gagal := 0
	for p in [Vector3(-335.769, 0, 720.31), Vector3(491.89, 0, 642.4), Vector3(371.393, 0, 959.741)]:
		kamera.global_position = p + Vector3.UP * 2
		for i in 14:
			await process_frame
		await physics_frame
		var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.25, p - Vector3.UP * 0.35, 1)
		var hasil := kamera.get_world_3d().direct_space_state.intersect_ray(ray)
		var ok: bool = not hasil.is_empty() and hasil.collider.name == "LantaiChunk"
		gagal += int(not ok)
		print("PIJAKAN ", p, " ", ok)
	print("STREAMING ", peta.jumlah_chunk_aktif(), "/", peta.chunks_data.size())
	quit(gagal)
