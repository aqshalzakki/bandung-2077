extends SceneTree
## Lalu lintas OSM menerus: tanpa putaran di tempat, tanpa hilang di depan mata, melewati koridor Jalan Braga
## (ujung utara buntu: putar balik; ujung selatan menyambung ke jalan OSM).

var osm
var hidup
var kamera: Camera3D
var kurir
var gagal := 0

func cek(nama: String, ok: bool, info := "") -> void:
	print(("OK    " if ok else "GAGAL ") + nama + " " + info)
	if not ok:
		gagal += 1

func _initialize() -> void:
	call_deferred("uji")

func uji() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	osm = current_scene.get_node("Peta/PetaOSM")
	hidup = get_first_node_in_group("kehidupan_osm")
	kurir = current_scene.get_node("MC")
	kurir.set_physics_process(false)
	kamera = Camera3D.new()
	current_scene.add_child(kamera)
	kamera.make_current()
	kurir.global_position = Vector3(13.2, 0.18, 12.0)  # di trotoar barat, tidak menghalangi lajur
	kamera.global_position = Vector3(18.0, 2.0, 12.0)
	await osm.muat_chunk("0,0")
	for n in 30:
		await process_frame

	# A. Koridor Jalan Braga ada di jaringan dan ujung selatannya menyambung.
	var ada_koridor := false
	for seg in hidup.seg_kendaraan:
		if (seg["a"] as Vector3).is_equal_approx(hidup.BRAGA_UTARA):
			ada_koridor = true
	cek("koridor Jalan Braga masuk jaringan lalu lintas", ada_koridor)
	var lanjut: Dictionary = hidup.cari_lanjutan(hidup.BRAGA_UTARA, hidup.BRAGA_SELATAN)
	cek("ujung selatan Jalan Braga menyambung ke jalan OSM", not lanjut.is_empty())
	cek("ujung utara Jalan Braga buntu (putar balik)", hidup.cari_lanjutan(hidup.BRAGA_SELATAN, hidup.BRAGA_UTARA).is_empty())

	# B. Putar balik mulus di ujung utara: tidak melompat, tidak hilang, lalu melaju ke selatan.
	var k: Dictionary = hidup.kendaraan_osm[0]
	hidup.pulihkan_visual(k)
	k["aktif"] = true
	k["pernah"] = true
	k["jeda_respawn"] = 0.0
	k["lat"] = 1.92
	hidup.tetapkan_segmen(k, hidup.BRAGA_SELATAN, hidup.BRAGA_UTARA, hidup.BRAGA_SELATAN.distance_to(hidup.BRAGA_UTARA), 8.0, 36.0)
	k["laju"] = 5.0
	k["pos"] = hidup.BRAGA_SELATAN + (hidup.BRAGA_UTARA - hidup.BRAGA_SELATAN).normalized() * 36.0 + Vector3(-1.92, 0, 0)
	var lompat := 0
	var hilang := 0
	var pernah_uturn := false
	var prev: Vector3 = k["pos"]
	var t0 := Time.get_ticks_msec()
	var selatan_lagi := false
	while Time.get_ticks_msec() - t0 < 25000:
		await _frame()
		if not bool(k["aktif"]):
			hilang += 1
			break
		var p: Vector3 = k["pos"]
		if p.distance_to(prev) > 13.0 * _dt() + 0.6:
			lompat += 1
		prev = p
		if float(k.get("uturn", -1.0)) >= 0.0:
			pernah_uturn = true
		if pernah_uturn and p.z > 12.0 and float((k["b"] as Vector3).z) > float((k["a"] as Vector3).z):
			selatan_lagi = true
			break
	cek("kendaraan memutar balik di ujung buntu", pernah_uturn)
	cek("putar balik tanpa melompat", lompat == 0, "lompat=%d" % lompat)
	cek("tidak menghilang saat putar balik", hilang == 0)
	cek("kembali melaju ke selatan", selatan_lagi)

	# C. Jalan terus melewati ujung selatan koridor tanpa lompat sampai keluar jauh dari pemain.
	hidup.pulihkan_visual(k)
	k["aktif"] = true
	k["jeda_respawn"] = 0.0
	hidup.tetapkan_segmen(k, hidup.BRAGA_UTARA, hidup.BRAGA_SELATAN, hidup.BRAGA_UTARA.distance_to(hidup.BRAGA_SELATAN), 8.0, 25.0)
	k["laju"] = 6.0
	k["pos"] = hidup.BRAGA_UTARA + Vector3(1.92, 0, 25.0)
	lompat = 0
	hilang = 0
	var jarak_tempuh := 0.0
	prev = k["pos"]
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 25000 and jarak_tempuh < 90.0:
		await _frame()
		if not bool(k["aktif"]):
			hilang += 1
			break
		var p2: Vector3 = k["pos"]
		var langkah := p2.distance_to(prev)
		if langkah > 13.0 * _dt() + 0.6:
			lompat += 1
		jarak_tempuh += langkah
		prev = p2
	cek("melewati ujung selatan menuju jalan OSM tanpa lompat", lompat == 0 and hilang == 0, "tempuh=%.0f lompat=%d hilang=%d" % [jarak_tempuh, lompat, hilang])
	cek("menempuh > 60 m menerus", jarak_tempuh > 60.0)

	# D. Acak: tidak ada kendaraan yang hilang di depan mata selama 40 detik.
	for i in hidup.kendaraan_osm.size():
		var kk: Dictionary = hidup.kendaraan_osm[i]
		hidup.pulihkan_visual(kk)
		kk["aktif"] = false
		kk["pernah"] = false
		kk["jeda_respawn"] = 0.0
	for n in 20:
		await process_frame
	var aktif_awal := 0
	for kk in hidup.kendaraan_osm:
		aktif_awal += int(bool(kk["aktif"]))
	cek("kendaraan terisi di sekitar pemain", aktif_awal >= 5, "aktif=%d" % aktif_awal)
	var hilang_terlihat := 0
	var lompat_total := 0
	var prev_aktif := []
	var prev_pos := []
	for kk in hidup.kendaraan_osm:
		prev_aktif.append(bool(kk["aktif"]))
		prev_pos.append(kk["pos"])
	var fokus := kamera.global_position
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 40000:
		await _frame()
		for i in hidup.kendaraan_osm.size():
			var kk: Dictionary = hidup.kendaraan_osm[i]
			var ada: bool = kk["aktif"] and not bool(kk.get("tertabrak", false))
			if bool(prev_aktif[i]) and not ada and (prev_pos[i] as Vector3).distance_to(fokus) < 80.0:
				hilang_terlihat += 1
			if bool(prev_aktif[i]) and ada and (kk["pos"] as Vector3).distance_to(prev_pos[i]) > 13.0 * _dt() + 0.6:
				lompat_total += 1
			prev_aktif[i] = ada
			prev_pos[i] = kk["pos"]
	cek("tidak ada kendaraan hilang di dalam jarak pandang", hilang_terlihat == 0, "hilang=%d" % hilang_terlihat)
	cek("tidak ada lompatan posisi", lompat_total == 0, "lompat=%d" % lompat_total)
	print("UJI LALU LINTAS MENERUS gagal=", gagal)
	quit(gagal)

var _t_lalu := 0
var _dt_terakhir := 0.016
func _frame() -> void:
	await process_frame
	var t := Time.get_ticks_usec()
	_dt_terakhir = (t - _t_lalu) / 1000000.0 if _t_lalu > 0 else 0.016
	_t_lalu = t

func _dt() -> float:
	return clampf(_dt_terakhir, 0.004, 0.25)
