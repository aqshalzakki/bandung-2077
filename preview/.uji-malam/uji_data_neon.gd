extends SceneTree

const FOLDER := "res://preview/data-neon-tahap-1/"
const SAVE_UJI := "user://uji_data_neon.json"
var gagal := 0

func _initialize() -> void:
	# node_added terjadi sebelum _ready; save pemain tidak dibaca/ditulis.
	node_added.connect(func(n: Node):
		if n.name == "DataRPG":
			n.set("jalur_save", SAVE_UJI)
			n.set("auto_save", false))
	uji.call_deferred()

func cek(ok: bool, pesan: String) -> void:
	print(("OK " if ok else "GAGAL ") + pesan)
	gagal += int(not ok)

func foto(nama: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(FOLDER + nama + ".png")

func fps(nama: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await create_timer(1.0).timeout
	var awal := Time.get_ticks_usec()
	var n := 0
	while Time.get_ticks_usec() - awal < 3000000:
		await process_frame
		n += 1
	var ms := float(Time.get_ticks_usec() - awal) / 1000.0 / n
	print("FPS %s %.1f / %.2f ms" % [nama, 1000.0 / ms, ms])

func uji() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	if FileAccess.file_exists(SAVE_UJI):
		DirAccess.remove_absolute(SAVE_UJI)
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	await create_timer(1.0).timeout
	current_scene.get_node("MenuCyber").visible = false
	current_scene.get_node("HudCyber").visible = true
	var k: CharacterBody3D = current_scene.get_node("Kurir")
	var sg: Node3D = current_scene.get_node("SistemGig")
	var rpg: Node = k.get("data_rpg")
	var st: Node = k.get("sistem_tembak")
	cek(not bool(rpg.get("auto_save")) and str(rpg.get("jalur_save")) == SAVE_UJI, "Save pengujian terisolasi")
	k.set_physics_process(false)
	await fps("awal_sebelum_kontrak")
	var fx: CanvasLayer = current_scene.get_node("HudCyber").get("fixer_ui")
	fx.call("buka")
	await process_frame
	await foto("kontrak_fixer")
	fx.call("tutup")
	cek(not sg.ambil_data() and not sg.laporkan_data(), "Tidak bisa mengambil/melaporkan sebelum kontrak")
	cek(sg.mulai_gig("gig_data_neon"), "Kontrak Data di Balik Neon diterima")
	cek(rpg.simpan_progres(SAVE_UJI), "Checkpoint penerimaan tersimpan")
	rpg.set("checkpoint_neon", {})
	cek(rpg.muat_progres(SAVE_UJI) and str((rpg.get("checkpoint_neon") as Dictionary).get("status", "")) == "aktif", "Status kontrak aktif bertahan dalam save")
	cek(not sg.mulai_gig("gig_braga_utara"), "Kontrak aktif tidak bisa ditimpa")
	cek(not sg.ambil_data(), "Pengambilan jarak jauh ditolak")
	await fps("awal_sesudah_kontrak")
	k.global_position = Vector3(22.0, 0.08, 3.5)
	k.rig.rotation.y = -PI * 0.5
	k.model.rotation.y = -PI * 0.5
	await physics_frame
	for m in sg.musuh_gig:
		m.set_physics_process(false)
	await fps("terminal_data")
	await foto("terminal_data")
	var mata := k.global_position + Vector3.UP
	var cek_lantai := PhysicsRayQueryParameters3D.create(mata, mata - Vector3.UP * 2, 1)
	cek(not sg.get_world_3d().direct_space_state.intersect_ray(cek_lantai).is_empty(), "Terminal punya lantai berpijak")
	cek(not sg.laporkan_data(), "Tidak bisa melapor sebelum menyalin data")
	var penghalang := StaticBody3D.new()
	var bentuk := CollisionShape3D.new()
	var kotak := BoxShape3D.new()
	kotak.size = Vector3(0.1, 2.0, 1.0)
	bentuk.shape = kotak
	penghalang.add_child(bentuk)
	current_scene.add_child(penghalang)
	penghalang.global_position = Vector3(22.3, 1.0, 3.5)
	await physics_frame
	cek(not sg.ambil_data(), "Interaksi menembus penghalang ditolak")
	penghalang.queue_free()
	await physics_frame
	cek(sg.ambil_data(), "Data bisa diambil dengan dua penjaga masih hidup")
	cek(sg.jumlah_musuh_gig() == 2 and int(sg.fase) == 4, "Penjaga tidak wajib dibunuh")
	cek(not sg.ambil_data(), "Pengambilan data tidak bisa diulang")
	var kredit_awal: int = rpg.get("kredit")
	cek(not sg.laporkan_data(), "Laporan jarak jauh ditolak")
	k.global_position = Vector3(0, 0.05, 10.5)
	await process_frame
	cek(int(sg.fase) == 4 and int(rpg.get("kredit")) == kredit_awal, "Masuk pos aman tidak otomatis membayar data")
	(st.get("senjata_aktif") as Dictionary)["peluru"] = 0
	k.pulih_di_gang()
	cek(int(sg.fase) == 3 and sg.jumlah_musuh_gig() == 2, "Respawn mengulang pengambilan dan memulihkan penjaga")
	cek(int((st.get("senjata_aktif") as Dictionary)["peluru"]) == 12, "Ammo checkpoint pulih")
	cek(not sg.laporkan_data(), "Data sebelum mati tidak bisa dilaporkan")
	for m in sg.musuh_gig:
		m.set_physics_process(false)
	k.global_position = Vector3(22.0, 0.08, 3.5)
	await physics_frame
	cek(sg.ambil_data(), "Data dapat diambil ulang setelah respawn")
	k.global_position = Vector3(0, 0.05, 11.5)
	await physics_frame
	cek(sg.laporkan_data(), "Data diserahkan ke Kang Raka")
	cek(int(rpg.get("kredit")) == kredit_awal + 400, "Hadiah tepat 400 kredit")
	cek(not sg.laporkan_data() and not sg.mulai_gig("gig_data_neon"), "Hadiah dan kontrak selesai tidak bisa diulang")
	cek(rpg.simpan_progres(SAVE_UJI), "Checkpoint selesai tersimpan")
	rpg.set("checkpoint_neon", {})
	cek(rpg.muat_progres(SAVE_UJI), "Checkpoint dapat dimuat")
	sg.gig_selesai.clear()
	sg._pulihkan_checkpoint_neon()
	cek(not sg.mulai_gig("gig_data_neon"), "Setelah muat save, kontrak selesai tetap terkunci")
	await foto("laporan_selesai")
	# Cabang kegagalan: aktif dimuat ulang kembali ke objektif pengambilan.
	sg.gig_selesai.clear()
	rpg.set("checkpoint_neon", {"status": "aktif"})
	sg._pulihkan_checkpoint_neon()
	cek(int(sg.fase) == 3, "Checkpoint aktif dimuat pada awal pengambilan data")
	print("UJI_DATA_NEON gagal=", gagal)
	DirAccess.remove_absolute(SAVE_UJI)
	var peta := current_scene.get_node_or_null("Peta/PetaOSM")
	if peta != null:
		peta.set_process(false)
		peta.muatan.clear()
		for _i in 600:
			if peta.chunk_sedang_muat == "":
				break
			await process_frame
	current_scene.queue_free()
	current_scene = null
	await create_timer(0.2).timeout
	quit(mini(gagal, 1))
