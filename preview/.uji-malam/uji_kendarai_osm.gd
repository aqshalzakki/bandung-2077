extends SceneTree

const KENDARAAN := preload("res://komponen/KendaraanKendarai.tscn")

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
	if "--batas-laju" in OS.get_cmdline_user_args():
		await uji_batas_laju(kurir)
		print("HASIL gagal=", gagal)
		quit(mini(gagal, 1))
		return
	var kamera: Camera3D = get_root().get_camera_3d()
	var lintas_cepat := "--lintas-cepat" in OS.get_cmdline_user_args()
	var lintas := lintas_cepat or "--lintas" in OS.get_cmdline_user_args()
	var asal := Vector3(44.93, 0.53, 110.0) if lintas else Vector3(36.3, 0.53, 78.0)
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
		await tunggu(70)
		cek(kendaraan.dikendarai and root.get_camera_3d() == kendaraan.cam, nama + " naik dan pakai kamera kendaraan")
		var p: Vector3 = kendaraan.global_position
		kendaraan.gas_uji = 1.0 if lintas_cepat else 0.78
		if lintas_cepat:
			var v_awal := arah * float(kendaraan.batas_kecepatan()) * 0.93
			kendaraan.vel_lalu = v_awal
			kendaraan.linear_velocity = v_awal
		else:
			await tunggu(48)
		var awal := Time.get_ticks_usec()
		var frame := 0
		if ada_render:
			var terakhir := awal
			var durasi_frame: Array[float] = []
			while Time.get_ticks_usec() - awal < 2_500_000:
				await RenderingServer.frame_post_draw
				var sekarang := Time.get_ticks_usec()
				durasi_frame.append((sekarang - terakhir) / 1000.0)
				terakhir = sekarang
				frame += 1
			var fps := frame * 1000000.0 / (Time.get_ticks_usec() - awal)
			durasi_frame.sort()
			var p95 := durasi_frame[floori((durasi_frame.size() - 1) * 0.95)]
			cek(fps >= 60.0, "%s berjalan %.1f FPS, p95 %.2f ms, maksimum %.2f ms" %
				[nama, fps, p95, durasi_frame.back()])
			var folder := "res://preview/malam-p4a/"
			for arg in OS.get_cmdline_user_args():
				if arg.begins_with("--out="):
					folder = arg.trim_prefix("--out=").trim_suffix("/") + "/"
			DirAccess.make_dir_recursive_absolute(folder)
			var prefix := "lintas-" if lintas else ""
			root.get_texture().get_image().save_jpg(folder+"%s%s.jpg" % [prefix, nama], 0.86)
		else:
			await tunggu(76 if lintas_cepat else 145)
		var jarak: float = p.distance_to(kendaraan.global_position)
		var menyentuh := false
		for roda in kendaraan.find_children("*", "VehicleWheel3D", true, false):
			menyentuh = menyentuh or roda.is_in_contact()
		cek(jarak > 7.0 and menyentuh, "%s bergerak %.1f m dengan roda menyentuh jalan, y bodi %.2f" % [nama, jarak, kendaraan.global_position.y])
		if lintas:
			cek(p.z < 120.0 and kendaraan.global_position.z > 120.0, nama + " melewati batas chunk z 120")
		kendaraan.turun()
		cek(kendaraan.dikendarai and kendaraan.minta_turun, nama + " rem sebelum turun")
		kendaraan.gas_uji = 0.0
		await tunggu(155)
		cek(not kendaraan.dikendarai and not kurir.sedang_mengemudi and root.get_camera_3d() == kamera, nama + " keluar dan kembali ke kamera kurir")
		cek(kurir.global_position.y >= -0.08, nama + " turun di permukaan")
	print("HASIL gagal=", gagal)
	quit(mini(gagal, 1))

func uji_batas_laju(kurir: CharacterBody3D) -> void:
	var asal := Vector3(2000, 0, 0)
	var lantai := StaticBody3D.new()
	var bentuk := BoxShape3D.new()
	bentuk.size = Vector3(44, 1, 700)
	var tabrak := CollisionShape3D.new()
	tabrak.shape = bentuk
	lantai.add_child(tabrak)
	current_scene.add_child(lantai)
	lantai.position = asal + Vector3(0, -0.5, 220)
	var nama_kendaraan := ["Mobil", "Motor", "Angkot"]
	for jenis in nama_kendaraan.size():
		var kendaraan = KENDARAAN.instantiate()
		kendaraan.jenis = jenis
		kendaraan.position = asal + Vector3.UP * 0.6
		current_scene.add_child(kendaraan)
		kurir.global_position = asal + Vector3(1.4, 0.05, 0)
		await tunggu(35)
		kendaraan.naik()
		await tunggu(50)
		var batas: float = kendaraan.batas_kecepatan()
		kendaraan.gas_uji = 1.0
		var puncak := 0.0
		for i in 600:
			await physics_frame
			puncak = maxf(puncak, laju_datar(kendaraan))
		cek(puncak >= batas * 0.88 and puncak <= batas + 0.14,
			"%s gas penuh %.1f km/j dengan batas %.1f km/j" % [nama_kendaraan[jenis], puncak * 3.6, batas * 3.6])
		# Impuls horizontal mewakili dorongan yang bisa melewati batas daya mesin.
		kendaraan.linear_velocity = Vector3(0, 0, batas + 5.0)
		await tunggu(5)
		cek(laju_datar(kendaraan) <= batas + 0.14, nama_kendaraan[jenis] + " kembali ke batas setelah didorong")
		kendaraan.gas_uji = 0.0
		kendaraan.turun()
		await tunggu(260)
		cek(not kendaraan.dikendarai and laju_datar(kendaraan) < 0.6, nama_kendaraan[jenis] + " berhenti dan turun dari laju tinggi")
		kendaraan.queue_free()
		await process_frame

func laju_datar(kendaraan: VehicleBody3D) -> float:
	return Vector2(kendaraan.linear_velocity.x, kendaraan.linear_velocity.z).length()
