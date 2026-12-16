extends SceneTree

func _initialize() -> void:
	call_deferred("_uji")

func _tunggu_diam(kend: Node, maks := 120) -> void:
	for _i in maks:
		await physics_frame
		if int(kend.get("transisi")) == 0:
			break
	for _i in 4:
		await process_frame

func _uji() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	for _i in 10:
		await physics_frame

	var kwal := current_scene.get_node_or_null("Kualitas")
	var mc := current_scene.get_node_or_null("MC") as CharacterBody3D
	var mobil: Node3D = null
	var motor: Node3D = null
	for k in get_nodes_in_group("kendaraan_kendarai"):
		if int(k.get("jenis")) == 0 and mobil == null:
			mobil = k as Node3D
		elif int(k.get("jenis")) == 1 and motor == null:
			motor = k as Node3D
	if mobil == null or motor == null or mc == null:
		print("GAGAL kendaraan/MC tidak ditemukan: mobil=", mobil, " motor=", motor)
		quit(1)
		return

	var cam := Camera3D.new()
	cam.fov = 48.0
	current_scene.add_child(cam)
	cam.current = true

	for item in [[1, "male"], [0, "female"]]:
		var idx: int = item[0]
		var label: String = item[1]
		if kwal != null and kwal.has_method("atur_karakter"):
			kwal.call("atur_karakter", idx, false)
		for _i in 8:
			await process_frame

		# 1. Uji Motor
		mc.global_position = motor.global_position + motor.global_basis.x * 0.95
		motor.call("naik")
		if idx == 1:
			for _f in 6:
				await physics_frame
			await process_frame
			cam.global_position = motor.global_position + motor.global_basis.x * 2.3 + motor.global_basis.z * 0.8 + Vector3.UP * 1.15
			cam.look_at(motor.global_position + Vector3.UP * 0.85, Vector3.UP)
			cam.current = true
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("preview/pilih-karakter/sesudah_motor_awal_male.png")
			print("SAVED sesudah_motor_awal_male.png")
			for _f in 24:
				await physics_frame
			await process_frame
			cam.global_position = motor.global_position + motor.global_basis.x * 2.3 + motor.global_basis.z * 0.8 + Vector3.UP * 1.15
			cam.look_at(motor.global_position + Vector3.UP * 0.85, Vector3.UP)
			cam.current = true
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("preview/pilih-karakter/sesudah_motor_naik_male.png")
			print("SAVED sesudah_motor_naik_male.png")
		await _tunggu_diam(motor)
		await process_frame
		cam.global_position = motor.global_position + motor.global_basis.x * 2.2 + motor.global_basis.z * 1.1 + Vector3.UP * 1.15
		cam.look_at(motor.global_position + Vector3.UP * 0.85, Vector3.UP)
		cam.current = true
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("preview/pilih-karakter/sesudah_motor_" + label + ".png")
		print("SAVED sesudah_motor_%s.png" % label)
		motor.call("turun")
		await _tunggu_diam(motor)

		# 2. Uji Mobil
		mc.global_position = mobil.global_position + mobil.global_basis.x * 1.15
		mobil.call("naik")
		await _tunggu_diam(mobil)
		await process_frame
		# Cek posisi kepala vs atap mobil
		var skel := mc.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var h_idx := skel.find_bone("mixamorig_Head")
		var head_pos := skel.to_global(skel.get_bone_global_pose(h_idx).origin)
		var bodi := mobil.get_node("Visual").find_children("*", "MeshInstance3D", false, false)[0] as MeshInstance3D
		var roof_y := (bodi.global_transform * bodi.get_aabb()).end.y
		print("CEK_MOBIL %s head_origin_y=%.3f roof_y=%.3f selisih=%.3f" % [label, head_pos.y, roof_y, roof_y - head_pos.y])

		cam.global_position = mobil.global_position + mobil.global_basis.x * 2.55 + mobil.global_basis.z * 0.95 + Vector3.UP * 1.18
		cam.look_at(mobil.global_position + Vector3.UP * 0.92, Vector3.UP)
		cam.current = true
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("preview/pilih-karakter/sesudah_mobil_" + label + ".png")
		print("SAVED sesudah_mobil_%s.png" % label)
		mobil.call("turun")
		await _tunggu_diam(mobil)

	quit(0)
