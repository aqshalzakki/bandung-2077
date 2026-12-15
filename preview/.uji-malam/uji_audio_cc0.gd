extends SceneTree

var gagal := 0

func _initialize() -> void:
	uji.call_deferred()

func cek(kondisi: bool, pesan: String) -> void:
	if not kondisi:
		gagal += 1
		push_error(pesan)

func uji() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	var audio := current_scene.get_node("Peta/ChunkJalanBraga/AudioBraga")
	var cuaca := current_scene.get_node("Cuaca")
	var kurir := current_scene.get_node("Kurir")
	var sumber: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/audio/SUMBER.json"))
	var pemutar := AudioStreamPlayer.new()
	current_scene.add_child(pemutar)
	# Dekoder Godot harus bisa memainkan seluruh hasil impor, bukan hanya preload.
	for item: Dictionary in sumber:
		var stream := load("res://" + str(item.file)) as AudioStreamOggVorbis
		cek(stream != null, "Audio tidak termuat: " + str(item.file))
		if stream == null:
			continue
		cek(absf(stream.get_length() - float(item.duration)) < 0.06, "Durasi impor berubah: " + str(item.file))
		cek(not stream.loop, "Sumber sekali putar tidak boleh loop secara global.")
		pemutar.stream = stream
		pemutar.volume_db = -60.0
		pemutar.play()
		await create_timer(0.04).timeout
		cek(pemutar.playing, "Dekoder tidak memutar: " + str(item.file))
		pemutar.stop()
	cek(sumber.size() == 25, "Jumlah aset pengganti tidak lengkap.")
	cek(audio.suara_langkah.size() == 4, "Empat variasi langkah belum terpasang.")
	cuaca.atur_hujan(true)
	await create_timer(1.1).timeout
	cek(audio.pemutar_hujan.playing, "Hujan aktif tidak bersuara.")
	cek(audio.pemutar_hujan.stream.loop, "Hujan harus berulang.")
	cuaca.atur_hujan(false)
	await create_timer(1.1).timeout
	cek(not audio.pemutar_hujan.playing, "Hujan masih bersuara setelah dimatikan.")
	cek(audio.pemutar_kota.playing, "Suasana kota ikut mati bersama hujan.")
	cuaca.atur_hujan(true)
	for i in 8:
		audio.bunyikan_langkah(i % 2, 4.2)
		cek(not audio.langkah.stream.loop, "Langkah berulang terus.")
		await create_timer(0.2).timeout
	cek(not audio.langkah.playing, "Langkah belum selesai setelah kontak kaki.")
	kurir.set("sedang_mengemudi", true)
	var hitung: int = audio.hitung_langkah
	await create_timer(0.3).timeout
	cek(audio.hitung_langkah == hitung, "Langkah berbunyi saat berkendara.")
	kurir.set("sedang_mengemudi", false)
	print("UJI_AUDIO_CC0 aset=", sumber.size(), " gagal=", gagal)
	# Biarkan coroutine pembangunan chunk selesai sebelum scene uji dibebaskan.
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
