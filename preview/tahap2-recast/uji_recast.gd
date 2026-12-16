extends SceneTree

const NAV := preload("res://komponen/navigasi_penjaga.gd")
const PENJAGA := preload("res://komponen/penjaga_neon.gd")

var gagal := 0

func _initialize() -> void:
	call_deferred("uji")

func cek(ok: bool, pesan: String) -> void:
	print(("OK " if ok else "GAGAL ") + pesan)
	gagal += int(not ok)

func tunggu_nav_siap(nav_node: Node) -> bool:
	if nav_node.call("siap"):
		return true
	for _i in 360:
		await physics_frame
		if nav_node.call("siap"):
			return true
	return false

func uji() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	var nav_node := current_scene.find_child("NavigasiBraga", true, false)
	cek(nav_node != null, "Node NavigasiBraga tersedia di Braga.tscn")
	if nav_node == null:
		print("HASIL gagal=", gagal)
		quit(mini(gagal, 1))
		return

	var siap := await tunggu_nav_siap(nav_node)
	cek(siap, "NavMesh Recast selesai dibake async")
	var poli := int(nav_node.call("jumlah_poligon"))
	print("RECAST_POLIGON=", poli)
	cek(poli > 50, "NavMesh Recast memiliki >50 poligon (%d)" % poli)

	# Uji rute lintas koridor: Gang Braga -> Jalan Braga
	var agen := PENJAGA.new()
	current_scene.add_child(agen)
	agen.global_position = Vector3(0.0, 0.1, 5.0)
	await physics_frame
	var rute_lintas := NAV.rute(agen, Vector3(18.0, 0.1, 2.0))
	print("RUTE_LINTAS size=", rute_lintas.size(), " sumber=", NAV.sumber_terakhir)
	cek(NAV.sumber_terakhir == "recast" and rute_lintas.size() >= 2, "Rute Gang->Jalan Braga memakai Recast")

	# Uji rebake saat JalurSenyapNeon aktif & mengitari cover
	var jalur_senyap := current_scene.find_child("JalurSenyapNeon", true, false)
	cek(jalur_senyap != null, "JalurSenyapNeon ditemukan")
	if jalur_senyap != null:
		var selesai_rebake := [false]
		nav_node.connect("bake_selesai", func() -> void: selesai_rebake[0] = true, CONNECT_ONE_SHOT)
		jalur_senyap.call("atur_aktif", true)
		for _i in 360:
			await physics_frame
			if selesai_rebake[0] and nav_node.call("siap"):
				break
		cek(selesai_rebake[0] and nav_node.call("siap"), "NavMesh Recast selesai rebake setelah cover aktif")
		agen.global_position = Vector3(20.1, 0.1, 3.5)
		await physics_frame
		var rute_cover := NAV.rute(agen, Vector3(22.85, 0.1, 3.5))
		print("RUTE_COVER size=", rute_cover.size(), " sumber=", NAV.sumber_terakhir, " titik=", rute_cover)
		cek(NAV.sumber_terakhir == "recast" and rute_cover.size() > 2, "Recast mengitari ujung cover ke belakang panel servis")

	print("HASIL gagal=", gagal)
	quit(mini(gagal, 1))
