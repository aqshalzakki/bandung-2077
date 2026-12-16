extends SceneTree
const KURIR_UJI := preload("res://preview/.uji-malam/kurir_senyap_uji.gd")
const FOLDER := "res://preview/data-neon-tahap-2/"
var gagal := 0
var k: CharacterBody3D
var sg: Node3D
var hud: CanvasLayer
var alarm_rute := false

func _initialize() -> void:
	node_added.connect(func(n: Node):
		if n.name == "DataRPG":
			n.set("jalur_save", "user://uji_senyap_tanpa_save.json")
			n.set("auto_save", false)
		if n.name == "Kurir":
			var model_lama: Node = n.get("model")
			if is_instance_valid(model_lama) and not model_lama.is_inside_tree():
				model_lama.free()
			n.set_script(KURIR_UJI))
	uji.call_deferred()

func cek(ok: bool, pesan: String) -> void:
	print(("OK " if ok else "GAGAL ") + pesan)
	gagal += int(not ok)

func foto(nama: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(FOLDER + nama + ".png")

func fps(nama: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await create_timer(1.5).timeout
	var sampel: Array[float] = []
	var awal := Time.get_ticks_usec()
	var lalu := awal
	while Time.get_ticks_usec() - awal < 3000000:
		await process_frame
		var kini := Time.get_ticks_usec()
		sampel.append(float(kini - lalu) / 1000.0)
		lalu = kini
	var ms := float(lalu - awal) / 1000.0 / sampel.size()
	sampel.sort()
	print("FPS %s %.1f / %.2f ms p95=%.2f maks=%.2f" % [nama, 1000.0 / ms, ms, sampel[int(sampel.size() * 0.95)], sampel[-1]])
	cek(1000.0 / ms >= 60.0, "Rerata FPS >=60 " + nama)

func bekukan_penjaga(aktif: bool) -> void:
	for m in sg.musuh_gig:
		m.set_physics_process(not aktif)

func kotak(pos: Vector3, ukuran: Vector3) -> StaticBody3D:
	var badan := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = ukuran
	col.shape = box
	badan.add_child(col)
	current_scene.add_child(badan)
	badan.global_position = pos
	return badan

func langkah_manual(m: Node, durasi: float) -> void:
	for _i in roundi(durasi * 60.0):
		m.call("_physics_process", 1.0 / 60.0)

func jalan(tujuan: Vector3, jongkok: bool, batas := 45.0) -> bool:
	k.set("jongkok_uji", jongkok)
	var waktu := 0.0
	var terakhir := k.global_position
	var macet := 0.0
	while waktu < batas:
		var beda := (tujuan - k.global_position).slide(Vector3.UP)
		if beda.length() < 0.13:
			k.set("arah_uji", Vector3.ZERO)
			return true
		k.set("arah_uji", beda.normalized())
		await physics_frame
		for penjaga in sg.musuh_gig:
			alarm_rute = alarm_rute or bool(penjaga.get("pernah_terdeteksi"))
		var dt := 1.0 / Engine.physics_ticks_per_second
		waktu += dt
		if k.global_position.distance_to(terakhir) < 0.0002:
			macet += dt
		else:
			macet = 0.0
		terakhir = k.global_position
		if macet > 2.0 or k.global_position.y < -0.2:
			break
	print("RUTE_MACET ", k.global_position, " tujuan=", tujuan)
	k.set("arah_uji", Vector3.ZERO)
	return false

func rute_trotoar() -> PackedVector3Array:
	# Cari koridor kapsul di sela tiang/props lama, lalu jalankan controller asli.
	var astar := AStar3D.new()
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = k.kapsul_kurir.shape
	q.collision_mask = 1
	q.exclude = [k.get_rid()]
	for iz in 76:
		for ix in 8:
			var p := Vector3(22.5 + ix * 0.10, 0.08, -15.0 + iz * 0.25)
			q.transform.origin = p + Vector3.UP * (k.TINGGI_JONGKOK * 0.5 + 0.012)
			if k.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				astar.add_point(iz * 8 + ix, p)
	for id in astar.get_point_ids():
		for ke in [id + 1, id + 8]:
			if astar.has_point(ke) and (ke == id + 8 or id / 8 == ke / 8):
				astar.connect_points(id, ke)
	var awal := astar.get_closest_point(Vector3(22.85, 0.08, -15.0))
	var akhir := astar.get_closest_point(Vector3(22.85, 0.08, 3.5))
	return astar.get_point_path(awal, akhir)

func uji() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	await create_timer(1.0).timeout
	current_scene.get_node("MenuCyber").visible = false
	hud = current_scene.get_node("HudCyber")
	hud.visible = true
	hud.call("tutup_dialog")
	hud.set("sisa_petunjuk", 0.0)
	k = current_scene.get_node("Kurir")
	sg = current_scene.get_node("SistemGig")
	k.set_physics_process(false)
	await fps("awal_sebelum_kontrak")
	cek(sg.mulai_gig("gig_data_neon"), "Mulai kontrak penjaga")
	bekukan_penjaga(true)
	var m: CharacterBody3D = sg.musuh_gig[0]
	cek(k.atur_jongkok(true), "Crouch aktif")
	cek(is_equal_approx(k.kapsul_kurir.shape.height, 1.10), "Kapsul crouch 1.10m")
	cek(not k.sistem_tembak.minta_dash(Vector3.FORWARD), "Dash ditolak saat crouch")
	var atap := kotak(k.global_position + Vector3(0, 1.35, 0), Vector3(2, 0.15, 2))
	await physics_frame
	cek(not k.atur_jongkok(false) and k.mengendap, "Tidak bisa berdiri menembus atap")
	atap.queue_free()
	await physics_frame
	cek(k.atur_jongkok(false), "Bisa berdiri setelah ruang bebas")
	m.global_position = Vector3(18.5, 0.05, 3.5)
	m.visual.rotation.y = -PI * 0.5
	k.global_position = Vector3(22.85, 0.08, 3.5)
	await physics_frame
	cek(m.melihat_pemain(), "Kepala berdiri terlihat di atas cover")
	cek(m.titik_bidik_kurir().y > k.global_position.y + 1.4, "Penjaga membidik kepala yang terekspos di atas cover")
	cek(sg.interaksi_misi_tersedia(), "Interaksi terminal diprioritaskan atas kendaraan")
	var sasaran := Node3D.new()
	current_scene.add_child(sasaran)
	sasaran.global_position = Vector3(20.5, 0.05, 3.5)
	cek(not load("res://komponen/kendaraan_kendarai.gd").bisa_dijangkau(k, sasaran), "Tidak bisa membajak kendaraan melalui cover")
	sasaran.queue_free()
	k.atur_jongkok(true)
	cek(not m.melihat_pemain(), "Cover menyembunyikan pemain crouch")
	k.set("bobot_jongkok", 1.0)
	k.rig.rotation.y = -PI * 0.5
	k.model.rotation.y = -PI * 0.5
	k.rig.position.y = 1.04
	await foto("crouch_cover")
	# Sudut pandang dan ambang deteksi di ruang terbuka.
	k.atur_jongkok(false)
	m.global_position = Vector3(18, 0.05, -8)
	m.visual.rotation.y = 0.0
	k.global_position = Vector3(18, 0.05, -4)
	cek(not m.melihat_pemain(), "Pemain di belakang penjaga tidak terlihat")
	k.global_position = Vector3(18, 0.05, -12)
	cek(m.melihat_pemain(), "Pemain di depan penjaga terlihat")
	langkah_manual(m, 0.25)
	cek(int(m.keadaan) == 1 and m.kecurigaan < 1.0, "Curiga bertahap sebelum tempur")
	await foto("curiga")
	var berdiri_level: float = m.kecurigaan
	m.kecurigaan = 0.0
	k.atur_jongkok(true)
	langkah_manual(m, 0.25)
	cek(m.kecurigaan < berdiri_level, "Crouch memperlambat akumulasi deteksi di ruang terbuka")
	k.atur_jongkok(false)
	langkah_manual(m, 0.6)
	cek(int(m.keadaan) == 2 and m.pernah_terdeteksi, "Paparan berlanjut memicu deteksi")
	await foto("terdeteksi")
	var ingatan: Vector3 = m.posisi_terakhir
	k.global_position = Vector3(0, 0.05, 11)
	langkah_manual(m, 0.25)
	cek(int(m.keadaan) == 3 and m.posisi_terakhir == ingatan, "Kehilangan LOS: cari posisi terakhir, tidak melacak posisi baru")
	await foto("mencari")
	langkah_manual(m, 6.5)
	cek(int(m.keadaan) == 0 and not m.aggro, "Pencarian habis: kembali patroli")
	var semula := m.global_position
	langkah_manual(m, 5.0)
	cek(m.global_position.distance_to(semula) > 1.0, "Patroli benar-benar bergerak")
	m.dengar_tembakan(Vector3(18, 0.05, -6))
	cek(int(m.keadaan) == 3, "Suara tembakan memicu pencarian")
	# Nav mengitari ujung cover, tidak mengambil garis lurus menembusnya.
	m.global_position = Vector3(20.1, 0.05, 3.5)
	var nav: PackedVector3Array = m.NAV.rute(m, Vector3(22.85, 0.10, 3.5))
	cek(nav.size() > 2, "Graf penjaga menyediakan jalan mengitari cover")
	print("NAV_PENJAGA ", nav)
	if DisplayServer.get_name() == "headless":
		var tujuan := Vector3(22.85, 0.10, 3.5)
		for _i in 2700:
			m.call("_bergerak_ke", tujuan, 1.0 / 60.0, 1.6)
			await physics_frame
			if m.global_position.distance_to(tujuan) < 0.35:
				break
		cek(m.global_position.distance_to(tujuan) < 0.35, "Penjaga benar-benar berjalan mengitari cover hingga titik pencarian")
	# Mulai ulang checkpoint untuk uji misi tanpa membunuh/terdeteksi.
	k.reset_posisi()
	sg.ulang_checkpoint_neon()
	await physics_frame
	await process_frame
	hud.call("tutup_dialog")
	k.set("jongkok_uji", true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	k.set_physics_process(true)
	if "--audit-senyap" in OS.get_cmdline_user_args():
		# Kamera tetap dan input OS tidak mengubah state sampel. AI tetap aktif.
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		k.set_physics_process(false)
		k.atur_jongkok(false)
		k.bobot_jongkok = 0.0
		k.rig.position.y = 1.48
		hud.set("debug_aktif", true)
		hud.get("panel_debug").visible = true
		await fps("awal_sesudah_kontrak")
		k.global_position = Vector3(22.85, 0.08, 3.5)
		k.rig.rotation.y = -PI * 0.5
		k.atur_jongkok(true)
		k.bobot_jongkok = 1.0
		k.rig.position.y = 1.04
		await fps("crouch_penjaga_aktif")
		cek(not k.sedang_mengemudi and int(sg.fase) == 3 and k.global_position.distance_to(Vector3(22.85, 0.08, 3.5)) < 0.1, "Sampel crouch tetap pada posisi dan objektif yang sama")
		await foto("crouch_final")
		cek(k.atur_jongkok(false), "Berdiri pada sampel tempur")
		k.bobot_jongkok = 0.0
		k.rig.position.y = 1.48
		k.kebal_sisa = 999.0 # Kamera benchmark tetap, tidak respawn saat sampel tempur.
		k.global_position = Vector3(18.0, 0.05, -8.0)
		k.rig.rotation.y = 0.0
		var penjaga_tempur: Node3D = sg.musuh_gig[0]
		penjaga_tempur.global_position = Vector3(18.5, 0.05, -4.0)
		penjaga_tempur.get("visual").rotation.y = 0.12
		penjaga_tempur.set("keadaan", 1) # Penjaga baru melihat pemain, lalu meter naik alami.
		penjaga_tempur.set("kecurigaan", 0.25)
		penjaga_tempur.set("jeda_indra", 0.0)
		await fps("deteksi_tempur_aktif")
		cek(bool(penjaga_tempur.get("pernah_terdeteksi")), "Sampel tempur benar-benar memicu deteksi")
		cek(not k.sedang_mengemudi and int(sg.fase) == 3, "Sampel deteksi tidak memicu interaksi atau kendaraan")
		await foto("tempur_final")
	else:
		var aman := true
		for tujuan in [Vector3(0, 0, -19.5), Vector3(22.85, 0, -19.5), Vector3(22.85, 0.08, -15.0)]:
			aman = await jalan(tujuan, true, 70.0) and aman
		cek(aman, "Controller menempuh gang → simpang → trotoar timur tanpa teleport")
		var jalur := rute_trotoar()
		cek(jalur.size() > 50, "Koridor crouch tersambung melewati props dan tiang lama")
		for titik in jalur:
			if not await jalan(titik, true, 4.0):
				aman = false
				break
		cek(aman and sg.ambil_data(), "Tiba dan salin data dengan controller asli")
		jalur.reverse()
		for titik in jalur:
			if not await jalan(titik, true, 4.0):
				aman = false
				break
		for tujuan in [Vector3(22.85, 0, -19.5), Vector3(0, 0, -19.5), Vector3(0, 0.01, 11.5)]:
			aman = await jalan(tujuan, true, 70.0) and aman
		cek(not alarm_rute and sg.jumlah_musuh_gig() == 2, "Seluruh rute pulang-pergi tanpa terdeteksi atau membunuh")
		cek(is_equal_approx(k.hp, k.hp_maks), "Pemain tidak kehilangan HP pada rute senyap")
		cek(aman and sg.laporkan_data(), "Pulang dan lapor dengan controller asli tanpa teleport")
		cek(int((k.get("data_rpg") as Node).get("kredit")) == 550, "Misi senyap membayar 400 kredit")
	k.set("arah_uji", Vector3.ZERO)
	print("UJI_SENYAP_NEON gagal=", gagal)
	var peta := current_scene.get_node_or_null("Peta/PetaOSM")
	if peta != null:
		peta.set_process(false)
		peta.muatan.clear()
		for _i in 600:
			if peta.chunk_sedang_muat == "":
				break
			await process_frame
	for jenis in ["AudioStreamPlayer", "AudioStreamPlayer2D", "AudioStreamPlayer3D"]:
		for pemutar in current_scene.find_children("*", jenis, true, false):
			pemutar.call("stop")
			pemutar.set("stream", null)
	await process_frame
	current_scene.queue_free()
	current_scene = null
	await create_timer(0.2).timeout
	# Headless fixed-fps menuntaskan simulasi sebelum pekerja decoding OGG selesai.
	OS.delay_msec(150)
	quit(mini(gagal, 1))
