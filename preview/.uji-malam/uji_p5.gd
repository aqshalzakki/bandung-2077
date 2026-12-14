extends SceneTree
var kurir: CharacterBody3D
var audio: Node
var cuaca: Node
var gagal := 0
var jalan := false
var rekam: Dictionary = {}
var rms: Dictionary = {}
var jumlah_pcm: Dictionary = {}

func _initialize() -> void:
	scene_changed.connect(uji)
	change_scene_to_file.call_deferred("res://Braga.tscn")

func uji() -> void:
	audio = current_scene.find_child("AudioBraga", true, false)
	kurir = current_scene.get_node_or_null("Kurir")
	cuaca = current_scene.get_node_or_null("Cuaca")
	if audio == null or kurir == null or cuaca == null:
		push_error("Node audio/kurir/cuaca tidak terhubung.")
		quit(1)
		return
	kurir.set_physics_process(false)
	var hujan: AudioStreamPlayer = audio.pemutar_hujan
	var radio: AudioStreamPlayer3D = audio.radio
	var obrolan: AudioStreamPlayer3D = audio.obrolan
	var langkah: AudioStreamPlayer3D = audio.langkah
	var mesin: Array = audio.mesin
	cek(mesin.size() == 2, "dua mesin terhubung")
	cek(audio.suara_langkah.size() == 2, "dua sampel langkah")
	cek(hujan.stream != null and radio.stream != null and obrolan.stream != null, "stream hujan, radio, dan obrolan dipasang")
	if gagal != 0:
		quit(gagal)
		return
	capture(hujan, "hujan")
	capture(radio, "radio")
	capture(obrolan, "obrolan")
	capture(langkah, "langkah")
	for i in mesin.size():
		capture(mesin[i], "mesin%d" % i)
	cek(not hujan.playing and not radio.playing, "gang pertama bebas audio baru")
	pindah(Vector3(17.7, 0.01, 5.5))
	await create_timer(1.9).timeout
	cek(hujan.playing and hujan.volume_db >= -27.0, "hujan bermain di Braga setelah fade")
	cek(radio.playing and radio.volume_db >= -15.0, "radio terdengar di sekitar Kopi")
	cek(obrolan.playing and obrolan.global_position.x >= 12.0 and obrolan.global_position.x <= 24.0, "obrolan mengikuti pasangan")
	for mesin_kendaraan in mesin:
		cek(mesin_kendaraan.playing and mesin_kendaraan.pitch_scale > 0.88, "mesin lokal " + str(mesin_kendaraan.get_parent().name))

	tekan_h()
	await create_timer(0.9).timeout
	cek(not hujan.playing and radio.playing, "H meredam hujan dan radio tetap hidup")
	tekan_h()
	await create_timer(0.7).timeout
	cek(hujan.playing, "H menyalakan lagi audio hujan")

	pindah(Vector3(18.0, 0.01, 8.0))
	jalan = true
	await create_timer(2.5).timeout
	jalan = false
	cek(audio.hitung_langkah >= 4 and langkah.stream != null, "kurir berpijak memicu %d langkah" % audio.hitung_langkah)

	pindah(Vector3(18.0, 0.01, 26.0))
	await create_timer(1.0).timeout
	cek(not radio.playing and hujan.playing, "radio lepas jangkauan, hujan masih lokal di Braga")
	pindah(Vector3(-0.32, 0.01, 11.2))
	await create_timer(1.0).timeout
	cek(not hujan.playing and not radio.playing and not obrolan.playing, "kembali gang, pemutar lokal berhenti")
	for mesin_kendaraan in mesin:
		cek(not mesin_kendaraan.playing, "mesin berhenti di luar Braga")
	for nama: String in rms:
		print("P5 PCM %s max RMS %.5f, %d frame stereo" % [nama, rms[nama], jumlah_pcm[nama]])
		cek(float(rms[nama]) > 0.0001, "sampel audio non-senyap " + nama)
	quit(gagal)

func capture(pemutar: Node, identitas: String) -> void:
	AudioServer.add_bus()
	var indeks := AudioServer.bus_count - 1
	var nama := "uji_" + identitas
	AudioServer.set_bus_name(indeks, nama)
	var efek := AudioEffectCapture.new()
	efek.buffer_length = 0.15
	AudioServer.add_bus_effect(indeks, efek)
	pemutar.bus = nama
	rekam[identitas] = efek
	rms[identitas] = 0.0
	jumlah_pcm[identitas] = 0

func _process(_delta: float) -> bool:
	for nama: String in rekam:
		var efek: AudioEffectCapture = rekam[nama]
		var ukuran := efek.get_frames_available()
		if ukuran == 0:
			continue
		var data := efek.get_buffer(ukuran)
		if data.is_empty():
			continue
		var kuadrat := 0.0
		for p: Vector2 in data:
			kuadrat += p.length_squared()
		var nilai := sqrt(kuadrat / (2.0 * data.size()))
		rms[nama] = maxf(rms[nama], nilai)
		jumlah_pcm[nama] += data.size()
	return false

func _physics_process(delta: float) -> bool:
	if jalan:
		kurir.velocity = Vector3(0.0, kurir.velocity.y - delta * 12.0, 1.35)
		kurir.move_and_slide()
	return false

func pindah(p: Vector3) -> void:
	kurir.global_position = p
	kurir.velocity = Vector3.ZERO

func tekan_h() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_H
	key.pressed = true
	cuaca._unhandled_key_input(key)

func cek(ok: bool, pesan: String) -> void:
	print("P5 %s %s" % ["OK" if ok else "GAGAL", pesan])
	gagal += int(not ok)
