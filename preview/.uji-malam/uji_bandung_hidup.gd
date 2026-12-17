extends SceneTree

const DETAIL := preload("res://peta/detail_osm.gd")

func _initialize() -> void:
	call_deferred("uji")

func uji() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame

	var gagal := 0
	var root := current_scene
	var cuaca := root.get_node_or_null("Cuaca")
	var kurir := root.get_node_or_null("MC") as CharacterBody3D
	var peta := root.get_node_or_null("Peta/PetaOSM")
	var minimap := root.get_node_or_null("MinimapHUD")
	var kehidupan := root.get_node_or_null("Peta/PetaOSM/KehidupanOSM")
	var plang_wadah := root.get_node_or_null("Peta/PetaOSM/PlangBandung")

	if cuaca == null or kurir == null or peta == null or minimap == null or kehidupan == null or plang_wadah == null:
		push_error("Node inti Bandung hidup tidak lengkap.")
		quit(1)
		return

	# 1. PlangBandung harus berisi 11 plang jalan ikonik & berada di luar gedung/jalan
	var jumlah_plang := plang_wadah.get_child_count()
	if jumlah_plang != 11:
		push_error("PlangBandung: diharapkan 11, terpasang %d" % jumlah_plang)
		gagal += 1
	var cs := float(peta.get("chunk_size"))
	for plang in plang_wadah.get_children():
		var p3 := (plang as Node3D).position
		var cx := floori(p3.x / cs)
		var cz := floori(p3.z / cs)
		if not bool(peta.call("titik_aman_plang", Vector2(p3.x, p3.z), cx, cz)):
			push_error("Plang %s bertabrakan dengan gedung/jalan di %s" % [plang.name, str(p3)])
			gagal += 1

	# 1b. LandmarkBandung & DekorasiKhasBraga harus terpasang
	var landmark_wadah := root.get_node_or_null("Peta/PetaOSM/LandmarkBandung")
	if landmark_wadah == null:
		push_error("LandmarkBandung tidak ditemukan.")
		gagal += 1
	else:
		for nama_lm in ["BenderaKAA", "JPO_KutipanBandung", "MenaraMasjidRaya_0", "MenaraMasjidRaya_1", "HalteTMB_AsiaAfrika", "HalteTMB_Braga"]:
			if landmark_wadah.get_node_or_null(nama_lm) == null:
				push_error("Landmark hilang: " + nama_lm)
				gagal += 1
	if root.get_node_or_null("Peta/ChunkJalanBraga/DekorasiKhasBraga") == null:
		push_error("DekorasiKhasBraga tidak ditemukan di ChunkJalanBraga.")
		gagal += 1

	# 2. Di Gang Awal, warga OSM tersembunyi (lalu lintas OSM kini juga mengisi Jalan Braga)
	await process_frame
	if kehidupan.wadah_warga.visible:
		push_error("Warga OSM seharusnya tersembunyi di Gang Awal.")
		gagal += 1

	# 3. MinimapHUD nama_kawasan_aktif
	var cek_kawasan := [
		[Vector3(-0.32, 0.01, 11.2), "GANG BRAGA"],
		[Vector3(18.0, 0.01, 10.0), "JL. BRAGA"],
		[Vector3(99.5, 0.01, 265.6), "TAMAN BRAGA"],
		[Vector3(10.2, 0.01, 379.1), "GEDUNG MERDEKA"],
		[Vector3(-440.1, 0.01, 381.1), "JL. ASIA AFRIKA"],
		[Vector3(-209.3, 0.01, 482.2), "ALUN-ALUN BANDUNG"],
	]
	for item in cek_kawasan:
		var hasil := str(minimap.call("nama_kawasan_aktif", item[0]))
		if hasil != str(item[1]):
			push_error("Kawasan untuk %s diharapkan %s, dapat %s" % [str(item[0]), str(item[1]), hasil])
			gagal += 1

	# 4. Cuaca di area barat (Alun-alun Bandung)
	kurir.global_position = Vector3(-210.0, 0.05, 480.0)
	var cam := kurir.get("cam") as Camera3D
	if cam != null:
		cam.global_position = Vector3(-210.0, 2.0, 480.0)
	await process_frame
	await process_frame
	var hujan_luar := cuaca.get("hujan_luar") as GPUParticles3D
	if hujan_luar == null or not hujan_luar.visible or not hujan_luar.emitting:
		push_error("HujanLuar tidak aktif di Alun-alun Bandung (area barat).")
		gagal += 1
	cuaca.call("atur_hujan", false)
	await process_frame
	if hujan_luar != null and (hujan_luar.visible or hujan_luar.emitting):
		push_error("HujanLuar masih aktif setelah dimatikan.")
		gagal += 1
	cuaca.call("atur_hujan", true)

	# 5. KehidupanOSM di koridor OSM (Gedung Merdeka / Asia Afrika)
	kurir.global_position = Vector3(10.0, 0.05, 380.0)
	if cam != null:
		cam.global_position = Vector3(10.0, 2.0, 380.0)
	peta.call("perbarui_streaming", true)
	for _i in 12:
		await process_frame

	var n_warga := int(kehidupan.call("jumlah_warga_aktif"))
	var n_kend := int(kehidupan.call("jumlah_kendaraan_aktif"))
	if n_warga <= 0 or n_kend <= 0:
		push_error("KehidupanOSM tidak aktif di Asia Afrika: warga=%d kend=%d" % [n_warga, n_kend])
		gagal += 1

	# Cek tidak ada warga/kendaraan masuk DETAIL.INTI & bergerak
	var pos_awal_warga := PackedVector3Array()
	for st in kehidupan.get("slot_warga"):
		if bool(st["aktif"]):
			var p: Vector3 = st["pos"]
			pos_awal_warga.append(p)
			if DETAIL.INTI.has_point(Vector2(p.x, p.z)):
				push_error("Warga OSM masuk DETAIL.INTI: %s" % str(p))
				gagal += 1
	var pos_awal_kend := PackedVector3Array()
	for k in kehidupan.get("kendaraan_osm"):
		if bool(k["aktif"]):
			var p: Vector3 = k["pos"]
			pos_awal_kend.append(p)
			if DETAIL.INTI.has_point(Vector2(p.x, p.z)):
				push_error("Kendaraan OSM masuk DETAIL.INTI: %s" % str(p))
				gagal += 1

	for _i in 18:
		await process_frame

	var gerak_warga := false
	for idx in kehidupan.get("slot_warga").size():
		var st: Dictionary = kehidupan.get("slot_warga")[idx]
		if bool(st["aktif"]) and idx < pos_awal_warga.size() and (st["pos"] as Vector3).distance_to(pos_awal_warga[idx]) > 0.05:
			gerak_warga = true
			break
	var gerak_kend := false
	var kend_uji: Dictionary = {}
	for k in kehidupan.get("kendaraan_osm"):
		if bool(k["aktif"]):
			kend_uji = k
			if not pos_awal_kend.is_empty() and (k["pos"] as Vector3).distance_to(pos_awal_kend[0]) > 0.1:
				gerak_kend = true
	if not gerak_warga or not gerak_kend:
		push_error("Pergerakan KehidupanOSM kurang: warga=%s kend=%s" % [str(gerak_warga), str(gerak_kend)])
		gagal += 1

	# 6. Uji rem otomatis kendaraan OSM saat kurir berada tepat di depannya
	if not kend_uji.is_empty():
		var a: Vector3 = kend_uji["a"]
		var b: Vector3 = kend_uji["b"]
		var u := a.direction_to(b)
		var pos_k: Vector3 = kend_uji["pos"]
		var laju_sebelum := float(kend_uji["laju"])
		kurir.global_position = pos_k + u * 3.2
		for _i in 45:
			await process_frame
		var laju_sesudah := float(kend_uji["laju"])
		if laju_sesudah >= laju_sebelum and laju_sesudah > 0.5:
			push_error("Kendaraan OSM tidak melambat saat kurir di depan: %.2f -> %.2f" % [laju_sebelum, laju_sesudah])
			gagal += 1

	# 7. Uji anti-tabrakan matematis benda_terpasang & zona_larangan di Braga Selatan, Asia Afrika, dan Alun-alun
	for pos_cek in [Vector3(61.0, 0.05, 165.0), Vector3(-12.0, 0.05, 432.0), Vector3(-205.0, 0.05, 472.0)]:
		kurir.global_position = pos_cek
		if cam != null:
			cam.global_position = pos_cek + Vector3(0.0, 1.5, 0.0)
		peta.call("perbarui_streaming", true)
		for _i in 6:
			await process_frame
	var zona_l: Array = peta.get("zona_larangan_global")
	var total_benda := 0
	var bentrok_benda := 0
	var bentrok_zona := 0
	for chunk in (peta.get("chunk_aktif") as Dictionary).values():
		var det := (chunk as Node).get_node_or_null("DetailOSM")
		if det == null:
			continue
		var benda: Array = det.get("benda_terpasang")
		total_benda += benda.size()
		for i in benda.size():
			var a: Vector3 = benda[i]
			var p_a := Vector2(a.x, a.y)
			for j in range(i + 1, benda.size()):
				var b: Vector3 = benda[j]
				if p_a.distance_to(Vector2(b.x, b.y)) < a.z + b.z - 0.05:
					bentrok_benda += 1
			for z_item: Vector3 in zona_l:
				if p_a.distance_to(Vector2(z_item.x, z_item.y)) < a.z + z_item.z - 0.05:
					bentrok_zona += 1
	if bentrok_benda > 0 or bentrok_zona > 0:
		push_error("Bentrok ruang DetailOSM: sesama=%d zona_larangan=%d" % [bentrok_benda, bentrok_zona])
		gagal += 1

	print("UJI_BANDUNG_HIDUP plang=%d warga=%d kend=%d benda=%d bentrok=%d/%d gagal=%d" % [
		jumlah_plang, n_warga, n_kend, total_benda, bentrok_benda, bentrok_zona, gagal])
	quit(gagal)
