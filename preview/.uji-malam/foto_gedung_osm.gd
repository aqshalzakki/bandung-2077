extends SceneTree
# Foto close-up clutter gedung kota OSM (tangga darurat jeruji, iklan raksasa, seng).
var out := "res://preview/gaya-3/"

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = "res://preview/" + a.substr(6) + "/"
	uji.call_deferred()

func uji() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	var osm = current_scene.get_node("Peta/PetaOSM")
	var kurir: Node3D = current_scene.get_node("MC")
	kurir.set_physics_process(false)
	kurir.visible = false
	var kamera := Camera3D.new()
	current_scene.add_child(kamera)
	kamera.make_current()
	for k in ["1,0", "1,2"]:
		await osm.muat_chunk(k)
	await physics_frame
	var ruang := kamera.get_world_3d().direct_space_state
	for jenis in ["Jeruji", "Iklan", "Seng"]:
		var dapat := false
		for k in ["1,0", "1,2"]:
			if dapat:
				break
			var mmi := osm.chunk_aktif[k].get_node("DetailOSM").find_child(jenis, true, false) as MultiMeshInstance3D
			if mmi == null:
				continue
			var mm := mmi.multimesh
			for i in range(0, mm.instance_count, maxi(1, mm.instance_count / 40)):
				var tf := mm.get_instance_transform(i)
				var luar := tf.basis.z
				luar.y = 0.0
				if luar.length() < 0.01:
					continue
				luar = luar.normalized()
				var p := tf.origin
				var jarak := 8.0 if jenis != "Iklan" else 14.0
				var cam := Vector3(p.x, 0, p.z) + luar * jarak + Vector3.UP * 1.7
				var q := PhysicsRayQueryParameters3D.create(cam, p + luar * 0.4)
				if not ruang.intersect_ray(q).is_empty():
					continue
				kamera.global_position = cam
				kamera.look_at(p + Vector3.UP * (0.0 if jenis != "Seng" else 0.5))
				for n in 90:
					await process_frame
				var img := root.get_viewport().get_texture().get_image()
				DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
				img.save_jpg(out + "closeup-" + jenis.to_lower() + ".jpg", 0.9)
				print("FOTO ", jenis, " di ", p)
				dapat = true
				break
		if not dapat:
			print("TIDAK ADA ", jenis)
	quit()
