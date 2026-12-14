extends SceneTree

var gagal := 0

func cek(kondisi: bool, pesan: String) -> void:
	print("OK " if kondisi else "GAGAL ", pesan)
	if not kondisi:
		gagal += 1

func _initialize() -> void:
	call_deferred("uji")

func uji() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	var scene := current_scene
	var mobil := scene.find_child("MobilBraga", true, false) as RigidBody3D
	var motor := scene.find_child("MotorBraga", true, false) as RigidBody3D
	for kendaraan in get_nodes_in_group("kendaraan_kendarai"):
		kendaraan.set_physics_process(false)
		kendaraan.freeze = true
		kendaraan.global_position = Vector3(2000, 2, 2000)
	var daftar := scene.find_children("TiangRusak", "", true, false)
	cek(daftar.size() >= 12, "Semua lampu klasik dan jalan memiliki TiangRusak: %d" % daftar.size())
	for tiang in daftar:
		tiang.set_physics_process(false)
	var jumlah := 0
	for tiang in daftar:
		var pos: Vector3 = tiang.tiang.global_position
		# Bumper mobil menyentuh, pusat masih 1.95 m dari tiang.
		mobil.global_rotation = Vector3.ZERO
		mobil.global_position = pos + Vector3(0, 0.4, 1.95)
		mobil.linear_velocity = Vector3(0, 0, -5)
		tiang._physics_process(1.0 / 60.0)
		cek(tiang.roboh and not tiang.lampu.visible, "Bumper mobil merobohkan dan memadamkan " + str(tiang.get_parent().get_path()))
		tiang._physics_process(0.3)
		cek(tiang.sudut_roboh > 0.1, "Tiang bergerak jatuh")
		tiang.pulihkan()
		cek(not tiang.roboh and tiang.lampu.visible, "Tiang pulih dan menyala")
		jumlah += 1
	mobil.global_position = Vector3(2000, 2, 2000)
	var tr = daftar[0]
	var p: Vector3 = tr.tiang.global_position
	motor.global_position = p + Vector3(0, 0.4, 1.25)
	motor.global_rotation = Vector3.ZERO
	motor.linear_velocity = Vector3(0, 0, -1.5)
	tr._physics_process(1.0 / 60.0)
	cek(not tr.roboh, "Benturan pelan tidak merobohkan tiang")
	motor.linear_velocity = Vector3(0, 0, -4)
	tr._physics_process(1.0 / 60.0)
	cek(tr.roboh, "Roda depan motor merobohkan tiang")
	tr.pulihkan()
	motor.global_position = p + Vector3(2.5, 0.4, 0)
	motor.linear_velocity = Vector3(0, 0, -5)
	tr._physics_process(1.0 / 60.0)
	cek(not tr.roboh, "Kendaraan melintas jauh tidak merobohkan tiang")
	cek(scene.find_child("KreditOSM", true, false) == null, "Footer atribusi tidak menutupi minimap")
	var osm := scene.get_node("Peta/PetaOSM")
	cek(osm.mat_gedung_osm is ShaderMaterial, "Gedung OSM menggunakan fasad berjendela")
	var kolam := get_first_node_in_group("kolam_serpihan")
	cek(kolam != null and kolam.jumlah_aktif() > 0, "Serpihan kaca aktif dalam pool")
	for i in 620:
		kolam._process(1.0 / 60.0)
	cek(kolam.jumlah_aktif() == 0, "Serpihan kembali ke pool setelah 10 detik")
	print("HASIL lampu=", jumlah, " gagal=", gagal)
	quit(0 if gagal == 0 else 1)
