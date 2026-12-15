extends SceneTree

var gagal := 0
const FOLDER := "res://preview/pengemudi-mobil/"

func _initialize() -> void:
	uji.call_deferred()

func cek(ok: bool, pesan: String) -> void:
	print(("OK " if ok else "GAGAL ") + pesan)
	gagal += int(not ok)

func uji() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	var mobil := current_scene.find_child("MobilBraga", true, false)
	var kurir := current_scene.get_node("Kurir")
	var kamera_kurir: Camera3D = kurir.arm.get_child(0)
	kurir.global_position = mobil.global_position + mobil.global_basis.x * 1.2
	await create_timer(.7).timeout
	mobil.naik()
	await create_timer(1.05).timeout
	cek(mobil.dikendarai and mobil.transisi == 0, "Transisi naik selesai")
	cek(kurir.is_visible_in_tree() and kurir.model.is_visible_in_tree(), "Pengemudi terlihat")
	cek(kurir.process_mode != Node.PROCESS_MODE_DISABLED, "Rig aktif di dalam mobil")
	cek(mobil.kurir_col.disabled and not kurir.tree.active, "Collision jalan dan animasi jalan dinonaktifkan saat duduk")
	mobil.freeze = true
	mobil.set_physics_process(false)
	var sk: Skeleton3D = mobil.kurir_skel
	var kamera := Camera3D.new()
	kamera.fov = 46
	current_scene.add_child(kamera)
	kamera.make_current()
	for sudut in [0.0, -.768, .768]:
		# Frame terakhir juga memeriksa body roll/pitch saat kendaraan menikung.
		if sudut > .7:
			mobil.visual.rotation = Vector3(.028, 0, .04)
		mobil.setir_mobil.rotation.z = sudut
		await process_frame
		await process_frame
		for nama in ["Hips", "Head", "LeftHand", "RightHand", "LeftLeg", "RightLeg", "LeftFoot", "RightFoot"]:
			var idx := sk.find_bone("mixamorig_"+nama)
			var p: Vector3 = mobil.visual.to_local(sk.to_global(sk.get_bone_global_pose(idx).origin))
			print("POSE_MOBIL ", sudut, " ", nama, " ", p)
		var hips: Vector3 = mobil.visual.to_local(sk.to_global(sk.get_bone_global_pose(sk.find_bone("mixamorig_Hips")).origin))
		var kepala: Vector3 = mobil.visual.to_local(sk.to_global(sk.get_bone_global_pose(sk.find_bone("mixamorig_Head")).origin))
		cek(absf(hips.x - .32) < .03 and hips.y > .46 and hips.y < .56 and hips.z < -.20, "Panggul di atas bantalan jok")
		cek(kepala.y < 1.08 and kepala.y > .94, "Kepala di bawah atap kabin (ruang rambut 0,15 m)")
		for info in [["Left", 1.0], ["Right", -1.0]]:
			var nama: String = info[0]
			var sisi: float = info[1]
			var arah: Vector3 = (mobil.setir_mobil.global_basis * Vector3(-sisi*.25,-.15,1)).normalized()
			var target: Vector3 = mobil.setir_mobil.to_global(Vector3(sisi*.145,.045,0)) - arah*.055
			var tangan := sk.to_global(sk.get_bone_global_pose(sk.find_bone("mixamorig_"+nama+"Hand")).origin)
			var galat := tangan.distance_to(target)
			print("GALAT_SETIR ", sudut," ",nama," meter=",galat)
			cek(galat < .02, "Tangan mengikuti rim setir")
			var kaki := sk.to_global(sk.get_bone_global_pose(sk.find_bone("mixamorig_"+nama+"Foot")).origin)
			cek(kaki.distance_to(mobil.visual.to_global(Vector3(.32+sisi*.095,.46,.40))) < .008, "Kaki di ruang pedal")
			var lutut: Vector3 = mobil.visual.to_local(sk.to_global(sk.get_bone_global_pose(sk.find_bone("mixamorig_"+nama+"Leg")).origin))
			cek(lutut.y < .68 and lutut.x > .12 and lutut.x < .52, "Lutut di bawah setir dan di dalam ruang pengemudi")
		for shot in [
			["pintu", Vector3(2.05,1.23,.38), Vector3(.30,.85,-.10), -1.08],
			["depan", Vector3(1.5,1.65,2.6), Vector3(.1,.80,-.10), 0.0],
			["kabin", Vector3(-.36,1.13,-.70), Vector3(.34,.94,.06), 0.0],
		]:
			mobil.pintu_kiri.rotation.y = shot[3]
			kamera.global_position = mobil.to_global(shot[1])
			kamera.look_at(mobil.to_global(shot[2]))
			await create_timer(.15).timeout
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(FOLDER+shot[0]+"_"+str(sudut)+".png")
	mobil.setir_mobil.rotation.z = 0
	mobil.visual.rotation = Vector3.ZERO
	mobil.linear_velocity = Vector3.ZERO
	mobil.angular_velocity = Vector3.ZERO
	mobil.turun()
	for i in 60:
		if mobil.transisi != 0:
			mobil.proses_transisi(1.0/60.0)
		await process_frame
	cek(not mobil.dikendarai and not kurir.sedang_mengemudi, "Status jalan pulih setelah turun")
	cek(not mobil.kurir_col.disabled and kurir.tree.active, "Collision dan animasi jalan pulih")
	cek(kurir.visible and kurir.model.visible and root.get_camera_3d() == kamera_kurir, "Karakter terlihat dan kamera kurir kembali")
	# Ulangi siklus dengan update physics asli agar status tersembunyi tidak tertinggal.
	mobil.set_physics_process(true)
	mobil.naik()
	kamera.make_current()
	kamera.global_position = mobil.to_global(Vector3(2.05,1.23,.38))
	kamera.look_at(mobil.to_global(Vector3(.3,.85,-.1)))
	for i in 3:
		await create_timer(.19).timeout
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(FOLDER+"naik_"+str(i)+".png")
	await create_timer(.48).timeout
	cek(mobil.dikendarai and kurir.is_visible_in_tree(), "Naik kembali tetap terlihat")
	mobil.turun()
	await create_timer(.95).timeout
	cek(not kurir.sedang_mengemudi and kurir.tree.active, "Siklus kedua pulih")
	print("UJI_PENGEMUDI_MOBIL gagal=", gagal)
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
	quit(mini(gagal,1))
