extends SceneTree

const GORE := preload("res://komponen/efek_gore.gd")
var gagal := 0

func _initialize() -> void:
	call_deferred("uji")

func cek(ok: bool, pesan: String) -> void:
	print(("OK " if ok else "GAGAL ") + pesan)
	gagal += int(not ok)

func uji() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	var scene := current_scene
	var kualitas = scene.get_node("Kualitas")
	var kurir = scene.get_node("Kurir")
	kurir.set_physics_process(false)
	var kamera := Camera3D.new()
	scene.add_child(kamera)
	kamera.make_current()
	kamera.global_position = Vector3(99.5, 2.57, 257.9)
	kamera.look_at(Vector3(99.6, 1.05, 269.0))
	kurir.global_position = Vector3(99.0, 0.26, 260.7)
	await create_timer(0.65).timeout
	var pot = scene.find_child("PotPlaza", true, false)
	var peti = scene.find_child("PetiPlaza", true, false)
	cek(pot != null and peti != null, "Pot dan peti tersedia di plaza aktif")
	if pot == null or peti == null:
		quit(1)
		return
	pot.set_physics_process(false)
	peti.set_physics_process(false)
	var mobil = scene.find_child("MobilBraga", true, false)
	var motor = scene.find_child("MotorBraga", true, false)
	for veh in [mobil, motor]:
		veh.set_physics_process(false)
		veh.freeze = true
		veh.picu_tabrakan(1.4)
		cek(veh.kerusakan == null, "%s sentuhan ringan tidak merusak" % veh.name)
		for tingkat in [1, 2, 3]:
			veh.jeda_tabrak = 0.0
			veh.picu_tabrakan(9.5)
			cek(veh.kerusakan.tingkat_kerusakan() == tingkat, "%s tingkat %d" % [veh.name, tingkat])
		cek(veh.kerusakan.asap.emitting and is_zero_approx(veh.lampu_sorot.light_energy), "%s asap dan lampu rusak" % veh.name)
	mobil.global_rotation = Vector3.ZERO
	mobil.global_position = pot.global_position + Vector3(0, 0.15, -0.85)
	mobil.linear_velocity = Vector3(0, 0, 4.0)
	pot._physics_process(1.0 / 60.0)
	cek(pot.sudah_hancur and not pot.visual_utuh.visible, "Benturan dengan mobil memecahkan pot plaza")
	mobil.global_position = Vector3(103.1, 0.05, 262.8)
	mobil.global_rotation.y = 0.44
	motor.global_position = peti.global_position + Vector3(0, 0.15, -0.7)
	motor.global_rotation = Vector3.ZERO
	motor.linear_velocity = Vector3(0, 0, 4.5)
	peti._physics_process(1.0 / 60.0)
	cek(peti.sudah_hancur and not peti.visual_utuh.visible, "Benturan dengan motor memecahkan peti plaza")
	motor.global_position = Vector3(96.8, 0.12, 263.0)
	var kolam = get_first_node_in_group("kolam_serpihan")
	cek(kolam != null and kolam.jumlah_aktif() > 0, "Pool pecahan dipakai di game utama")
	var gore = GORE.dapatkan(scene)
	var lokasi: Vector3 = kurir.global_position
	kualitas.atur_darah(true, false)
	gore.picu_tabrak_npc(lokasi, Vector3.BACK, 0.7, true)
	cek(gore.jumlah_genangan_aktif() == 1, "Efek tampil ketika diaktifkan")
	kualitas.atur_darah(false, false)
	cek(gore.jumlah_genangan_aktif() == 0, "Mematikan efek membersihkan genangan aktif")
	gore.picu_tabrak_npc(lokasi, Vector3.BACK, 0.7, true)
	gore.tambah_genangan(lokasi, 0.8)
	cek(gore.jumlah_genangan_aktif() == 0 and gore.jumlah_pemicu == 2, "Darah mati tanpa mematikan pemicu audio")
	var tampil := DisplayServer.get_name() != "headless"
	if tampil:
		kualitas.tampilkan_status_darah()
		var mulai := Time.get_ticks_usec()
		var frame := 0
		while Time.get_ticks_usec() - mulai < 2_000_000:
			await RenderingServer.frame_post_draw
			frame += 1
		var fps := frame * 1000000.0 / (Time.get_ticks_usec() - mulai)
		cek(fps >= 60.0, "Plaza dengan kerusakan dan pecahan %.1f FPS" % fps)
		DirAccess.make_dir_recursive_absolute("res://preview/malam-p4b/")
		root.get_texture().get_image().save_jpg("res://preview/malam-p4b/plaza-destruksi.jpg", 0.86)
	for i in 620:
		kolam._process(1.0 / 60.0)
	cek(kolam.jumlah_aktif() == 0, "Serpihan kembali ke pool setelah 10 detik")
	print("HASIL gagal=", gagal)
	quit(mini(gagal, 1))
