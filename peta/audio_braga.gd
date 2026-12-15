extends Node3D
## Audio gang, Jalan Braga, dan kota. Jarak dengar, laju kendaraan, hujan, dan obrolan
## dibaca dari scene yang sudah berjalan.

const SENYAP := -60.0
const MESIN := preload("res://komponen/suara_mesin.gd")

@export var suara_hujan: AudioStream
@export var suara_obrolan: AudioStream
@export var suara_radio: AudioStream
@export var suara_masak: AudioStream
@export var suara_kota: AudioStream
@export var suara_langkah: Array[AudioStream] = []

var kurir: CharacterBody3D
var hujan: GPUParticles3D
var pejalan: Node
var kehidupan_osm: Node
var pemutar_hujan: AudioStreamPlayer
var pemutar_kota: AudioStreamPlayer
var radio: AudioStreamPlayer3D
var obrolan: AudioStreamPlayer3D
var langkah: AudioStreamPlayer3D
var masak_gerobak: AudioStreamPlayer3D
var ramai_gerobak: AudioStreamPlayer3D
var ramai_gang: AudioStreamPlayer3D
var radio_gang: AudioStreamPlayer3D
var mesin_osm: MESIN
var mesin: Array[MESIN] = []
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
	kehidupan_osm = get_tree().get_first_node_in_group("kehidupan_osm")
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

	pemutar_kota = AudioStreamPlayer.new()
	pemutar_kota.name = "KotaMalam"
	pemutar_kota.stream = sebagai_loop(suara_kota)
	pemutar_kota.volume_db = SENYAP
	add_child(pemutar_kota)

	radio = buat_pemutar("RadioKopi", suara_radio, 9.0, self)
	radio.position = Vector3(12.28, 1.30, 4.90)
	obrolan = buat_pemutar("ObrolanTrotoar", suara_obrolan, 7.5, self)
	langkah = buat_pemutar("LangkahKurir", null, 9.0, self)
	langkah.volume_db = -28.0

	# Suasana ramai Gang Pertama: goreng batagor, pelanggan gerobak, obrolan gang, radio toko.
	masak_gerobak = buat_pemutar("MasakBatagor", suara_masak, 12.0, self)
	masak_gerobak.position = Vector3(1.15, 1.35, 8.85)
	ramai_gerobak = buat_pemutar("RamaiGerobak", suara_obrolan, 11.0, self)
	ramai_gerobak.position = Vector3(0.30, 1.45, 7.60)
	ramai_gang = buat_pemutar("RamaiGang", suara_obrolan, 11.0, self)
	ramai_gang.position = Vector3(-0.40, 1.45, -1.80)
	ramai_gang.pitch_scale = 0.94
	radio_gang = buat_pemutar("RadioGang", suara_radio, 9.5, self)
	radio_gang.position = Vector3(-1.80, 1.50, 1.50)
	radio_gang.pitch_scale = 1.0

	for kendaraan in get_tree().get_nodes_in_group("kendaraan_braga"):
		var audio := buat_mesin("BunyiMesin", 18.0, kendaraan, 1 if bool(kendaraan.get("adalah_motor")) else 2)
		audio.position.y = 0.62
		mesin.append(audio)
	mesin_osm = buat_mesin("MesinOSM", 22.0, self, 2)

func buat_mesin(label: String, jarak: float, induk: Node, jenis: int) -> MESIN:
	var audio := MESIN.new()
	audio.name = label
	audio.unit_size = 2.6
	audio.max_distance = jarak
	induk.add_child(audio)
	audio.atur_jenis(jenis)
	return audio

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
	var kamera := get_viewport().get_camera_3d()
	var posisi := kamera.global_position if kamera != null else kurir.global_position
	var di_gang := absf(posisi.x) < 3.4 and posisi.z >= -16.0 and posisi.z <= 16.5
	var di_braga := posisi.x >= 11.2 and posisi.z >= -16.5 and posisi.z <= 31.0

	# Hujan & dengung kota malam terdengar di seluruh peta.
	var hujan_nyala := hujan != null and hujan.emitting
	redam(pemutar_hujan, hujan_nyala, -25.5 if di_gang else -23.0, dt)
	redam(pemutar_kota, true, -26.0 if di_gang else -22.0, dt)

	# Radio Kopi Djawa & suasana ramai Gang Pertama.
	redam(radio, radio.global_position.distance_squared_to(posisi) < 81.0, -20.0, dt)
	redam(masak_gerobak, masak_gerobak.global_position.distance_squared_to(posisi) < 144.0, -13.5, dt)
	redam(ramai_gerobak, ramai_gerobak.global_position.distance_squared_to(posisi) < 121.0, -21.0, dt)
	redam(ramai_gang, ramai_gang.global_position.distance_squared_to(posisi) < 121.0, -22.5, dt)
	redam(radio_gang, radio_gang.global_position.distance_squared_to(posisi) < 90.0, -20.0, dt)

	for audio in mesin:
		var kendaraan := audio.get_parent()
		var laju := float(kendaraan.get("laju"))
		var dekat := audio.global_position.distance_squared_to(posisi) < 324.0
		dekat = dekat and not bool(kendaraan.get("dibajak"))
		audio.perbarui_lalu(laju, dekat, dt, -21.0 + minf(laju * 1.3, 11.0))

	if kehidupan_osm == null:
		kehidupan_osm = get_tree().get_first_node_in_group("kehidupan_osm")
	var info_osm := {"aktif": false}
	if kehidupan_osm != null:
		info_osm = kehidupan_osm.info_mesin_terdekat(posisi)
	if bool(info_osm.get("aktif", false)):
		var laju_osm := float(info_osm.get("laju", 0.0))
		var motor_osm := bool(info_osm.get("motor", false))
		mesin_osm.global_position = info_osm.get("pos", posisi)
		mesin_osm.atur_jenis(1 if motor_osm else 2)
		mesin_osm.perbarui_lalu(laju_osm, true, dt, -22.0 + minf(laju_osm, 8.5) * 0.9)
	else:
		mesin_osm.perbarui_lalu(0.0, false, dt, SENYAP)

	var titik_obrolan := Vector3.ZERO
	if di_braga and pejalan != null:
		var jarak_terbaik := 56.25
		for titik: Vector3 in pejalan.call("posisi_obrolan"):
			var jarak := titik.distance_squared_to(posisi)
			if jarak < jarak_terbaik:
				jarak_terbaik = jarak
				titik_obrolan = titik
	elif not di_braga and kehidupan_osm != null:
		titik_obrolan = kehidupan_osm.posisi_obrolan_terdekat(posisi)
	var ngobrol := titik_obrolan != Vector3.ZERO
	if ngobrol:
		obrolan.global_position = titik_obrolan
	redam(obrolan, ngobrol, -24.5, dt)
	var mengemudi := bool(kurir.get("sedang_mengemudi"))
	perbarui_langkah(not mengemudi, dt)

func redam(audio: Node, aktif: bool, tingkat: float, dt: float) -> void:
	if audio.stream == null:
		return
	if aktif and not audio.playing:
		# Hindari salinan gumaman/mesin mulai serempak dan berfase sama.
		var awal := randf_range(0.0, audio.stream.get_length()) if audio.stream is AudioStreamOggVorbis and audio.stream.loop else 0.0
		audio.play(awal)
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
	var variasi := (sisi + 2 * (hitung_langkah / 2 % 2)) % suara_langkah.size()
	langkah.stream = suara_langkah[variasi]
	langkah.volume_db = lerpf(-20.0, -15.0, t_lari) + randf_range(-1.0, 1.0)
	langkah.pitch_scale = lerpf(0.95, 1.06, t_lari) + randf_range(-0.035, 0.035)
	langkah.play()
	hitung_langkah += 1
	jeda_langkah = 0.22
