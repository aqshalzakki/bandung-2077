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
var rangka: Skeleton3D
var tulang_kaki := [-1, -1]
var tulang_ujung := [-1, -1]
var kaki_terangkat := [false, false]
var jeda_langkah := 0.0

func _ready() -> void:
	kurir = get_node_or_null("../../../Kurir") as CharacterBody3D
	hujan = get_node_or_null("../../../Cuaca/Hujan") as GPUParticles3D
	pejalan = get_tree().get_first_node_in_group("pejalan_braga")
	if kurir != null:
		var semua_rangka := kurir.find_children("*", "Skeleton3D", true, false)
		if not semua_rangka.is_empty():
			rangka = semua_rangka[0] as Skeleton3D
			tulang_kaki = [rangka.find_bone("mixamorig_LeftFoot"), rangka.find_bone("mixamorig_RightFoot")]
			tulang_ujung = [rangka.find_bone("mixamorig_LeftToeBase"), rangka.find_bone("mixamorig_RightToeBase")]

	pemutar_hujan = AudioStreamPlayer.new()
	pemutar_hujan.name = "HujanBraga"
	pemutar_hujan.stream = sebagai_loop(suara_hujan)
	pemutar_hujan.volume_db = SENYAP
	add_child(pemutar_hujan)

	radio = buat_pemutar("RadioKopi", suara_radio, 9.0, self)
	radio.position = Vector3(12.61, 1.44, 6.3)
	obrolan = buat_pemutar("ObrolanTrotoar", suara_obrolan, 7.0, self)
	langkah = buat_pemutar("LangkahKurir", null, 9.0, self)
	langkah.volume_db = -28.0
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
	jeda_langkah = maxf(0.0, jeda_langkah - dt)
	var laju := kurir.get_real_velocity().slide(Vector3.UP).length()
	if not di_braga or not kurir.is_on_floor() or laju < 0.15 or suara_langkah.is_empty():
		jarak_langkah = 0.0
		kaki_terangkat[0] = false
		kaki_terangkat[1] = false
		return

	var anim_aktif := false
	var pohon: AnimationTree = kurir.get("tree")
	if pohon != null:
		anim_aktif = float(pohon.get("parameters/gerak/blend_position")) > 0.15

	if anim_aktif and rangka != null and tulang_kaki[0] >= 0 and tulang_ujung[0] >= 0:
		var dasar_y := kurir.global_position.y
		for sisi in 2:
			var y_kaki := (rangka.global_transform * rangka.get_bone_global_pose(tulang_kaki[sisi])).origin.y - dasar_y
			var y_ujung := (rangka.global_transform * rangka.get_bone_global_pose(tulang_ujung[sisi])).origin.y - dasar_y
			if y_ujung > 0.045:
				kaki_terangkat[sisi] = true
			elif kaki_terangkat[sisi] and y_kaki <= 0.080 and y_ujung <= 0.018:
				kaki_terangkat[sisi] = false
				if jeda_langkah <= 0.0:
					bunyikan_langkah(sisi, laju)
		return

	# Cadangan bila animasi kurir dimatikan (mis. uji otomatis tanpa _physics_process kurir).
	var t_lari := clampf((laju - 1.3) / 2.9, 0.0, 1.0)
	var panjang_langkah := lerpf(0.644, 1.567, t_lari)
	jarak_langkah += laju * dt
	if jarak_langkah < panjang_langkah:
		return
	jarak_langkah -= panjang_langkah
	bunyikan_langkah(hitung_langkah % 2, laju)

func bunyikan_langkah(sisi: int, laju: float) -> void:
	var t_lari := clampf((laju - 1.3) / 2.9, 0.0, 1.0)
	langkah.global_position = kurir.global_position + Vector3.UP * 0.12
	langkah.stream = suara_langkah[sisi % suara_langkah.size()]
	langkah.volume_db = lerpf(-28.0, -22.5, t_lari)
	langkah.pitch_scale = lerpf(0.95, 1.06, t_lari) + (-0.025 if sisi == 0 else 0.025)
	langkah.play()
	hitung_langkah += 1
	jeda_langkah = 0.22
