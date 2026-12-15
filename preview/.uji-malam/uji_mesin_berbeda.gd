extends SceneTree

const MESIN := preload("res://komponen/suara_mesin.gd")
var gagal := 0

func _initialize() -> void:
	uji.call_deferred()

func cek(ok: bool, pesan: String) -> void:
	if not ok:
		gagal += 1
		push_error(pesan)

func uji() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	var audio := current_scene.get_node("Peta/ChunkJalanBraga/AudioBraga")
	var sumber := {}
	for jenis in 3:
		var mesin := MESIN.new()
		current_scene.add_child(mesin)
		mesin.atur_jenis(jenis)
		sumber[mesin.stream.packet_sequence.get_instance_id()] = true
		cek(mesin.stream.loop and mesin.lapis_beban.stream.loop, "Kedua lapis harus loop.")
		for _i in 100:
			mesin.perbarui(0.0, 0.0, true, 0.016, -12.0)
		cek(mesin.playing and mesin.lapis_beban.playing, "Dua lapis tidak berjalan.")
		cek(mesin.campuran == 0.0, "Idle belum kembali ke lapisan diam.")
		cek(is_equal_approx(mesin.volume_db, -12.0), "Level idle berubah dari mix yang disetujui.")
		var pitch_diam := mesin.pitch_scale
		mesin.perbarui(8.0, 1.0, true, 0.016, -6.0)
		cek(absf(mesin.pitch_scale - pitch_diam) <= 0.02, "Pitch melompat saat gas ditekan.")
		for _i in 100:
			mesin.perbarui(8.0, 1.0, true, 0.016, -6.0)
		var beban_gas := mesin.campuran
		var pitch_gas := mesin.pitch_scale
		cek(beban_gas > 0.8 and pitch_gas > pitch_diam, "Gas tidak menambah beban/nada.")
		var gabungan := db_to_linear(mesin.volume_db) + db_to_linear(mesin.lapis_beban.volume_db)
		cek(gabungan < db_to_linear(-6.0) + 0.002, "Dua lapis menggandakan volume.")
		for _i in 100:
			mesin.perbarui(8.0, 0.0, true, 0.016, -6.0)
		cek(mesin.campuran < beban_gas * 0.25, "Lepas gas belum meredam beban.")
		cek(mesin.pitch_scale > pitch_diam, "Meluncur langsung jatuh ke nada idle.")
		for _i in 100:
			mesin.perbarui(0.0, 0.0, false, 0.016, -60.0)
		cek(not mesin.playing and not mesin.lapis_beban.playing, "Pemutar tetap aktif di luar jangkauan.")
		print("MESIN jenis=", jenis, " pitch_idle=", pitch_diam, " pitch_gas=", pitch_gas, " beban=", beban_gas)
		mesin.queue_free()
	cek(sumber.size() == 3, "Ketiga kendaraan masih memakai sumber yang sama.")
	for nama in ["MobilBraga", "MotorBraga"]:
		var kendaraan := current_scene.find_child(nama, true, false)
		cek(kendaraan.audio_mesin.jenis_mesin == kendaraan.jenis, "Profil kendaraan pemain salah: " + nama)
	for mesin: MESIN in audio.mesin:
		var badan := mesin.get_parent()
		cek(mesin.jenis_mesin == (1 if badan.adalah_motor else 2), "Profil lalu lintas salah.")
	audio.mesin_osm.atur_jenis(1)
	cek(audio.mesin_osm.jenis_mesin == 1, "OSM tidak dapat berganti ke motor.")
	audio.mesin_osm.atur_jenis(2)
	cek(audio.mesin_osm.jenis_mesin == 2, "OSM tidak dapat berganti ke angkot.")
	print("UJI_MESIN_BERBEDA gagal=", gagal)
	var peta := current_scene.get_node("Peta/PetaOSM")
	peta.set_process(false)
	peta.muatan.clear()
	for _i in 600:
		if peta.chunk_sedang_muat == "" and peta.muatan.is_empty():
			break
		await process_frame
	current_scene.queue_free()
	current_scene = null
	for _i in 4:
		await process_frame
	await create_timer(0.2).timeout
	quit(gagal)
