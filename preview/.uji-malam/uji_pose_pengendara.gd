extends SceneTree

var folder := "res://preview/pose-pengendara/"
var prefix := "sesudah"
var gagal := 0

func cek(ok: bool, pesan: String) -> void:
	if not ok:
		gagal += 1
		push_error(pesan)

func _initialize() -> void:
	uji.call_deferred()

func uji() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--prefix="):
			prefix = arg.trim_prefix("--prefix=")
	DirAccess.make_dir_recursive_absolute(folder)
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	var kurir := current_scene.get_node("Kurir")
	var motor := current_scene.find_child("MotorBraga", true, false)
	kurir.global_position = motor.global_position + Vector3(1.1,0,0)
	await create_timer(0.5).timeout
	motor.naik()
	await create_timer(1.05).timeout
	motor.freeze = true
	motor.set_physics_process(false)
	var kamera := Camera3D.new()
	kamera.fov = 42
	current_scene.add_child(kamera)
	kamera.make_current()
	var sk: Skeleton3D = motor.kurir_skel
	for nama in ["LeftHand","LeftHandIndex1","LeftHandMiddle1","LeftHandPinky1","LeftFoot","LeftToeBase"]:
		var idx := sk.find_bone("mixamorig_"+nama)
		if idx >= 0:
			print("REST ", nama, " ", sk.get_bone_rest(idx), " SK=",sk.global_transform)
	for belok in [0.0, -0.65, 0.65]:
		motor.sudut_stang = belok
		motor.stang_motor.rotation.y = belok
		await process_frame
		await process_frame
		for nama in ["Hips","LeftHand","RightHand","LeftUpLeg","LeftLeg","LeftFoot","RightFoot"]:
			var idx := sk.find_bone("mixamorig_"+nama)
			var p: Vector3 = motor.to_local(sk.to_global(sk.get_bone_global_pose(idx).origin))
			print("POSE ", belok, " ", nama, " ", p)
		if prefix == "sesudah":
			for info in [["Left",1.0],["Right",-1.0]]:
				var nama: String = info[0]
				var sisi: float = info[1]
				var wrist := sk.to_global(sk.get_bone_global_pose(sk.find_bone("mixamorig_"+nama+"Hand")).origin)
				var arah: Vector3 = (motor.stang_motor.global_basis * Vector3(0,-0.15,1)).normalized()
				var target: Vector3 = motor.stang_motor.to_global(Vector3(sisi*.26,.10,-.09)) - arah*.055 + motor.stang_motor.global_basis.y*.012
				var error := wrist.distance_to(target)
				print("GALAT_TANGAN ",nama," belok=",belok," meter=",error)
				cek(error < .02, "Tangan lepas dari grip saat belok.")
				var kaki := sk.to_global(sk.get_bone_global_pose(sk.find_bone("mixamorig_"+nama+"Foot")).origin)
				cek(kaki.distance_to(motor.visual.to_global(Vector3(sisi*.255,.43,-.18))) < .008, "Kaki tidak mengikuti pijakan.")
				var lutut: Vector3 = motor.to_local(sk.to_global(sk.get_bone_global_pose(sk.find_bone("mixamorig_"+nama+"Leg")).origin))
				cek(lutut.x * sisi > .26, "Lutut menyilang atau masuk bodi.")
		for info in [["samping",Vector3(3.3,1.45,0.1)],["depan",Vector3(2.5,1.8,3.3)]]:
			kamera.global_position = motor.to_global(info[1])
			kamera.look_at(motor.to_global(Vector3(0,1.0,0)))
			await create_timer(0.12).timeout
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(folder+prefix+"_"+info[0]+"_"+str(belok)+".png")
	if prefix == "sesudah":
		motor.turun()
		for i in 60:
			if motor.transisi != 0:
				motor.proses_transisi(1.0/60.0)
			cek(kurir.global_position.is_finite(), "Posisi turun tidak valid.")
			await process_frame
		cek(not kurir.sedang_mengemudi and not motor.kurir_col.disabled and kurir.tree.active, "Kontrol jalan belum kembali setelah turun.")
		motor.naik()
		for i in 65:
			if motor.transisi != 0:
				motor.proses_transisi(1.0/60.0)
			if i in [15,30,45] and DisplayServer.get_name() != "headless":
				kamera.make_current()
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(folder+"naik_"+str(i)+".png")
			await process_frame
		cek(motor.dikendarai and motor.transisi == 0, "Naik belum selesai.")
	print("POSE_SELESAI gagal=",gagal)
	var peta := current_scene.get_node("Peta/PetaOSM")
	peta.set_process(false)
	peta.muatan.clear()
	for _i in 600:
		if peta.chunk_sedang_muat == "":
			break
		await process_frame
	current_scene.queue_free()
	current_scene = null
	await create_timer(.2).timeout
	quit(gagal)
