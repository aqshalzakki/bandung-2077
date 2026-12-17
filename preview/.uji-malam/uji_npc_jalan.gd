extends SceneTree
## Warga OSM: jalur bersambung di trotoar, tidak melompat, tidak hilang di depan mata, tidak berputar,
## dan bisa ditabrak kendaraan kendarai.

var osm
var hidup
var kamera: Camera3D

func _initialize() -> void:
	call_deferred("uji")

func uji() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	osm = current_scene.get_node("Peta/PetaOSM")
	hidup = get_first_node_in_group("kehidupan_osm")
	current_scene.get_node("MC").set_physics_process(false)
	kamera = Camera3D.new()
	current_scene.add_child(kamera)
	kamera.make_current()
	var gagal := 0
	for k in ["0,0", "1,0", "0,2", "-1,-1", "1,2"]:
		var data: Dictionary = osm.chunks_data[k]
		var titik := Vector3.ZERO
		var terbaik := 0.0
		for seg in data.get("jalan", []):
			var a := Vector3(seg.a[0], 0, seg.a[1])
			var b := Vector3(seg.b[0], 0, seg.b[1])
			if a.distance_to(b) > terbaik and not Rect2(-20, -36, 64, 72).has_point(Vector2(a.x, a.z)):
				terbaik = a.distance_to(b)
				titik = a.lerp(b, 0.5)
		kamera.global_position = titik + Vector3.UP * 2.0
		await osm.muat_chunk(k)
		for st in hidup.slot_warga:
			st["aktif"] = false
			st["pernah"] = false
			st["tunggu"] = 0.0
		for n in 20:
			await process_frame
		var hilang := 0
		var lompat := 0
		var putar := 0
		var aktif_max := 0
		var run_maks := 0
		var prev_pos := []
		var prev_aktif := []
		var prev_yaw := []
		for st in hidup.slot_warga:
			prev_pos.append(Vector3.ZERO)
			prev_aktif.append(false)
			prev_yaw.append(0.0)
		var t0 := Time.get_ticks_msec()
		var fokus := kamera.global_position
		var dihitung := {}
		while Time.get_ticks_msec() - t0 < 25000:
			await process_frame
			var aktif := 0
			for i in hidup.slot_warga.size():
				var st: Dictionary = hidup.slot_warga[i]
				var ada: bool = st["aktif"]
				aktif += int(ada)
				if bool(prev_aktif[i]) and not ada and (prev_pos[i] as Vector3).distance_to(fokus) < 55.0:
					hilang += 1
				if bool(prev_aktif[i]) and ada and not bool(st["tertabrak"]):
					if (st["pos"] as Vector3).distance_to(prev_pos[i]) > 2.5:
						lompat += 1
					if absf(angle_difference(float(prev_yaw[i]), float(st["yaw"]))) > 1.0:
						putar += 1
				if ada and not dihitung.has(st["jalur"]):
					dihitung[st["jalur"]] = true
					run_maks = maxi(run_maks, _run_aspal_maks(st["jalur"]))
				prev_aktif[i] = ada
				prev_pos[i] = st["pos"]
				prev_yaw[i] = st["yaw"]
			aktif_max = maxi(aktif_max, aktif)
		print("JALAN ", k, " aktif_maks=", aktif_max, " hilang_terlihat=", hilang, " lompat=", lompat, " putar=", putar, " run_aspal_maks=", run_maks)
		gagal += int(hilang > 0 or lompat > 0 or putar > 0 or run_maks > 13 or aktif_max < 10)
	# Tabrakan: kendaraan cepat melewati satu warga.
	var skrip := GDScript.new()
	skrip.source_code = "extends RigidBody3D\nvar jenis := 1\nfunc terima_hentakan_ringan(_x): pass\n"
	skrip.reload()
	var korban := -1
	for i in hidup.slot_warga.size():
		if bool(hidup.slot_warga[i]["aktif"]) and not bool(hidup.slot_warga[i]["tertabrak"]):
			korban = i
			break
	var tabrak_ok := false
	var pulih_ok := false
	if korban >= 0:
		var st: Dictionary = hidup.slot_warga[korban]
		var rb := RigidBody3D.new()
		rb.set_script(skrip)
		rb.gravity_scale = 0.0
		rb.add_to_group("kendaraan_kendarai")
		current_scene.add_child(rb)
		for n in 6:
			rb.global_position = st["pos"]
			rb.linear_velocity = Vector3(8.0, 0, 0)
			await physics_frame
			await process_frame
			if bool(st["tertabrak"]):
				tabrak_ok = true
				break
		rb.queue_free()
		var t1 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t1 < 6000 and bool(st["tertabrak"]):
			await process_frame
		pulih_ok = not bool(st["tertabrak"])
	print("TABRAK terjadi=", tabrak_ok, " pulih=", pulih_ok)
	gagal += int(not tabrak_ok or not pulih_ok)
	print("UJI NPC JALAN gagal=", gagal)
	quit(gagal)

# Rentetan titik jalur terpanjang yang berada di aspal jalan kendaraan lain.
func _run_aspal_maks(jalur: PackedVector3Array) -> int:
	var run := 0
	var maks := 0
	for p in jalur:
		if _di_aspal(p):
			run += 1
			maks = maxi(maks, run)
		else:
			run = 0
	return maks

func _di_aspal(p: Vector3) -> bool:
	var p2 := Vector2(p.x, p.z)
	if Rect2(-18, -34, 60, 67).grow(1.5).has_point(p2):
		return true
	for k in osm.chunk_aktif.keys():
		for seg in osm.chunks_data[k].get("jalan", []):
			if str(seg.kelas) in ["footway", "steps", "path", "pedestrian", "cycleway"]:
				continue
			var d: float = p2.distance_to(Geometry2D.get_closest_point_to_segment(p2, Vector2(seg.a[0], seg.a[1]), Vector2(seg.b[0], seg.b[1])))
			if d < float(seg.lebar) * 0.5 - 0.3:
				return true
	return false
