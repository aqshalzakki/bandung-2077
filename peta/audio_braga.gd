extends Node3D
## Audio lokal Jalan Braga. Jarak dengar, laju kendaraan, hujan, dan obrolan
## dibaca dari scene yang sudah berjalan.

const SENYAP := -60.0

@export var suara_hujan: AudioStream
@export var suara_kendaraan: AudioStream
@export var suara_obrolan: AudioStream
@export var suara_radio: AudioStream
@export var suara_langkah: Array[AudioStream] = []

var kurir: CharacterBody3D
var hujan: GPUParticles3D
var pejalan: Node
var pemutar_hujan: AudioStreamPlayer
var radio: AudioStreamPlayer3D
var obrolan: AudioStreamPlayer3D
var langkah: AudioStreamPlayer3D
var mesin: Array[AudioStreamPlayer3D] = []
var hitung_langkah := 0
var jarak_langkah := 0.0

func _ready() -> void:
	kurir = get_node_or_null("../../../Kurir") as CharacterBody3D
	hujan = get_node_or_null("../../../Cuaca/Hujan") as GPUParticles3D
	pejalan = get_tree().get_first_node_in_group("pejalan_braga")

	pemutar_hujan = AudioStreamPlayer.new()
	pemutar_hujan.name = "HujanBraga"
	pemutar_hujan.stream = sebagai_loop(suara_hujan)
	pemutar_hujan.volume_db = SENYAP
	add_child(pemutar_hujan)

	radio = buat_pemutar("RadioKopi", suara_radio, 9.0, self)
	radio.position = Vector3(12.61, 1.44, 6.3)
	obrolan = buat_pemutar("ObrolanTrotoar", suara_obrolan, 7.0, self)
	langkah = buat_pemutar("LangkahKurir", null, 9.0, self)
	langkah.volume_db = -13.0
	for kendaraan in get_tree().get_nodes_in_group("kendaraan_braga"):
		var audio := buat_pemutar("BunyiMesin", suara_kendaraan, 15.0, kendaraan)
		audio.position.y = 0.62
		mesin.append(audio)

func sebagai_loop(sumber: AudioStream) -> AudioStream:
	if sumber is AudioStreamOggVorbis:
		var loop := sumber.duplicate() as AudioStreamOggVorbis
		loop.loop = true
		return loop
	return sumber

func buat_pemutar(label: String, sumber: AudioStream, jarak: float, induk: Node) -> AudioStreamPlayer3D:
	var audio := AudioStreamPlayer3D.new()
	audio.name = label
	audio.stream = sebagai_loop(sumber)
	audio.volume_db = SENYAP
	audio.unit_size = 2.6
	audio.max_distance = jarak
	induk.add_child(audio)
	return audio

func _physics_process(dt: float) -> void:
	if kurir == null:
		return
	var posisi := kurir.global_position
	var di_braga := posisi.x >= 11.8 and posisi.z >= -15.1 and posisi.z <= 30.5
	redam(pemutar_hujan, di_braga and hujan != null and hujan.emitting, -26.0, dt)
	redam(radio, di_braga and radio.global_position.distance_squared_to(posisi) < 81.0, -14.0, dt)
	for audio in mesin:
		var kendaraan := audio.get_parent()
		var laju := float(kendaraan.get("laju"))
		var motor := kendaraan.name == &"MotorLintas"
		audio.pitch_scale = (1.30 if motor else 0.88) + laju * 0.075
		var dekat := audio.global_position.distance_squared_to(posisi) < 225.0
		redam(audio, di_braga and dekat, -26.0 + laju * 1.3, dt)

	var titik_obrolan := Vector3.ZERO
	if di_braga and pejalan != null:
		var jarak_terbaik := 49.0
		for titik: Vector3 in pejalan.call("posisi_obrolan"):
			var jarak := titik.distance_squared_to(posisi)
			if jarak < jarak_terbaik:
				jarak_terbaik = jarak
				titik_obrolan = titik
	var ngobrol := titik_obrolan != Vector3.ZERO
	if ngobrol:
		obrolan.global_position = titik_obrolan
	redam(obrolan, ngobrol, -25.0, dt)
	perbarui_langkah(di_braga, dt)

func redam(audio: Node, aktif: bool, tingkat: float, dt: float) -> void:
	if audio.stream == null:
		return
	if aktif and not audio.playing:
		audio.play()
	audio.volume_db = move_toward(audio.volume_db, tingkat if aktif else SENYAP, dt * 70.0)
	if not aktif and audio.playing and audio.volume_db <= SENYAP:
		audio.stop()

func perbarui_langkah(di_braga: bool, dt: float) -> void:
	var laju := kurir.get_real_velocity().slide(Vector3.UP).length()
	if not di_braga or not kurir.is_on_floor() or laju < 0.15 or suara_langkah.is_empty():
		jarak_langkah = 0.0
		return
	var panjang_langkah := 0.88 if laju >= 2.6 else 0.52
	jarak_langkah += laju * dt
	if jarak_langkah < panjang_langkah:
		return
	jarak_langkah -= panjang_langkah
	langkah.global_position = kurir.global_position + Vector3.UP * 0.12
	langkah.stream = suara_langkah[hitung_langkah % suara_langkah.size()]
	langkah.pitch_scale = 0.96 if hitung_langkah % 2 == 0 else 1.04
	langkah.play()
	hitung_langkah += 1
