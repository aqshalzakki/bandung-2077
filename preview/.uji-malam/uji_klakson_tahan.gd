extends SceneTree

var gagal := 0

func _initialize() -> void:
	uji.call_deferred()

func cek(benar: bool, pesan: String) -> void:
	if not benar:
		gagal += 1
		push_error(pesan)

func tombol(ditekan: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_F
	e.pressed = ditekan
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func uji() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	var kurir := current_scene.get_node("Kurir")
	kurir.set_physics_process(false)
	kurir.joy_id = -1
	for nama in ["MobilBraga", "MotorBraga"]:
		var kendaraan := current_scene.find_child(nama, true, false)
		kendaraan.set_physics_process(false)
		kendaraan.freeze = true
		kendaraan.dikendarai = true
		kendaraan.transisi = 0
		cek(not kendaraan.audio_klakson.playing, "Klakson berbunyi tanpa ditekan.")
		tombol(true)
		for _i in 30:
			kendaraan.proses_mengemudi(0.05)
			await create_timer(0.05).timeout
			cek(kendaraan.audio_klakson.playing, "Klakson putus saat ditahan: " + nama)
			cek(kendaraan.audio_klakson.volume_db == -16.5, "Volume klakson belum stabil.")
		kendaraan.bunyikan_sfx(kendaraan.SUARA_TABRAK, -60.0)
		cek(kendaraan.audio_klakson.playing, "Benturan memotong klakson.")
		tombol(false)
		for _i in 8:
			kendaraan.proses_mengemudi(0.02)
			await create_timer(0.02).timeout
		cek(not kendaraan.audio_klakson.playing, "Klakson tidak berhenti saat dilepas.")
		tombol(true)
		kendaraan.proses_mengemudi(0.05)
		cek(kendaraan.audio_klakson.playing, "Tekanan kedua tidak membunyikan klakson.")
		tombol(false)
		kendaraan.dikendarai = false
		kendaraan._physics_process(0.1)
		cek(not kendaraan.audio_klakson.playing, "Klakson tersangkut setelah turun.")
		print("KLAKSON_TAHAN ", nama, " tahan=1.5s lepas=0.16s diuji")
	print("UJI_KLAKSON_TAHAN gagal=", gagal)
	var peta := current_scene.get_node("Peta/PetaOSM")
	peta.set_process(false)
	peta.muatan.clear()
	for _i in 600:
		if peta.chunk_sedang_muat == "":
			break
		await process_frame
	current_scene.queue_free()
	current_scene = null
	for _i in 4:
		await process_frame
	await create_timer(0.2).timeout
	quit(gagal)
