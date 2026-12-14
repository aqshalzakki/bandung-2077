extends SceneTree

var gagal := 0
var ada_render := DisplayServer.get_name() != "headless"

func _initialize() -> void:
	call_deferred("uji")

func cek(ok: bool, pesan: String) -> void:
	print(("OK " if ok else "GAGAL ") + pesan)
	gagal += int(not ok)

func tunggu(tick: int) -> void:
	for i in tick:
		await physics_frame

func uji() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	var kurir = current_scene.get_node("Kurir")
	var kamera: Camera3D = get_root().get_camera_3d()
	var asal := Vector3(36.3, 0.53, 78.0)
	var arah := Vector3(48.05 - 34.32, 0, 121.57 - 70.71).normalized()
	for nama in ["MotorBraga", "MobilBraga"]:
		var kendaraan = current_scene.find_child(nama, true, false)
		kurir.global_position = asal + Vector3.RIGHT * 0.9
		await tunggu(18)
		kendaraan.global_transform = Transform3D(Basis(Vector3.UP, atan2(arah.x, arah.z)), asal)
		kendaraan.linear_velocity = Vector3.ZERO
		kendaraan.angular_velocity = Vector3.ZERO
		kendaraan.sleeping = false
		await tunggu(25)
		kendaraan.naik()
		await tunggu(48)
		cek(kendaraan.dikendarai and root.get_camera_3d() == kendaraan.cam, nama + " naik dan pakai kamera kendaraan")
		var p: Vector3 = kendaraan.global_position
		kendaraan.gas_uji = 0.78
		await tunggu(48)
		var awal := Time.get_ticks_usec()
		var frame := 0
		if ada_render:
			while Time.get_ticks_usec() - awal < 2_500_000:
				await RenderingServer.frame_post_draw
				frame += 1
			var fps := frame * 1000000.0 / (Time.get_ticks_usec() - awal)
			cek(fps >= 60.0, "%s berjalan %.1f FPS" % [nama, fps])
			DirAccess.make_dir_recursive_absolute("res://preview/malam-p4a/")
			root.get_texture().get_image().save_jpg("res://preview/malam-p4a/%s.jpg" % nama, 0.86)
		else:
			await tunggu(145)
		var jarak: float = p.distance_to(kendaraan.global_position)
		var menyentuh := false
		for roda in kendaraan.find_children("*", "VehicleWheel3D", true, false):
			menyentuh = menyentuh or roda.is_in_contact()
		cek(jarak > 7.0 and menyentuh, "%s bergerak %.1f m dengan roda menyentuh jalan, y bodi %.2f" % [nama, jarak, kendaraan.global_position.y])
		kendaraan.turun()
		cek(kendaraan.dikendarai and kendaraan.minta_turun, nama + " rem sebelum turun")
		kendaraan.gas_uji = 0.0
		await tunggu(155)
		cek(not kendaraan.dikendarai and not kurir.sedang_mengemudi and root.get_camera_3d() == kamera, nama + " keluar dan kembali ke kamera kurir")
		cek(kurir.global_position.y >= -0.08, nama + " turun di permukaan")
	print("HASIL gagal=", gagal)
	quit(mini(gagal, 1))
