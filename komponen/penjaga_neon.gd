extends "res://komponen/musuh_cyber.gd"
## AI penjaga misi: persepsi bersudut, akumulasi deteksi, patroli dan pencarian
## posisi terakhir. Damage/proyektil/kematian tetap dari MusuhCyber.
const NAV := preload("res://komponen/navigasi_penjaga.gd")
enum Waspada { PATROLI, CURIGA, TEMPUR, CARI }
@export var rute_patroli := PackedVector3Array()
@export var sudut_pandang := 100.0
var keadaan: Waspada = Waspada.PATROLI
var kecurigaan := 0.0
var posisi_terakhir := Vector3.ZERO
var pernah_terdeteksi := false
var indeks_patroli := 0
var jeda_patroli := 0.0
var sisa_cari := 0.0
var jeda_indra := 0.0
var jeda_suara := 0.0
var terlihat := false
var indikator: Label3D
var jalur := PackedVector3Array()
var indeks_jalur := 1
var jeda_jalur := 0.0
var target_jalur := Vector3.INF

func _ready() -> void:
	super._ready()
	add_to_group("penjaga_neon")
	indikator = Label3D.new()
	indikator.position.y = 2.05
	indikator.pixel_size = 0.003
	indikator.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	indikator.no_depth_test = false
	add_child(indikator)

func melihat_pemain() -> bool:
	if kurir == null:
		return false
	var delta := kurir.global_position - global_position
	var jarak := Vector2(delta.x, delta.z).length()
	var jongkok := bool(kurir.get("mengendap"))
	if jarak > (10.5 if jongkok else 14.0):
		return false
	var depan := -visual.global_basis.z
	if jarak > 1.5 and depan.dot(delta.normalized()) < cos(deg_to_rad(sudut_pandang * 0.5)):
		return false
	var mata := global_position + Vector3.UP * 1.40
	for tinggi in ([0.98, 0.68] if jongkok else [1.45, 1.05]):
		if _garis_pandang_terbuka(mata, kurir.global_position + Vector3.UP * tinggi):
			return true
	return false

func titik_bidik_kurir() -> Vector3:
	var dada := super.titik_bidik_kurir()
	var mata := global_position + Vector3.UP * 1.4
	var kepala := kurir.global_position + Vector3.UP * (0.98 if bool(kurir.get("mengendap")) else 1.45)
	if not _garis_pandang_terbuka(mata, dada) and _garis_pandang_terbuka(mata, kepala):
		return kepala
	return dada

func _mulai_cari(pos: Vector3, durasi := 6.0) -> void:
	keadaan = Waspada.CARI
	aggro = false
	posisi_terakhir = pos
	sisa_cari = durasi
	waktu_telegraph = 0.0
	jeda_jalur = 0.0

func dengar_tembakan(pos: Vector3) -> void:
	if hidup and global_position.distance_to(pos) < 22.0 and keadaan != Waspada.TEMPUR:
		kecurigaan = maxf(kecurigaan, 0.65)
		_mulai_cari(pos)

func mati(arah: Vector3) -> void:
	if indikator != null:
		indikator.visible = false
	super.mati(arah)

func terima_tembakan(damage: float, titik: Vector3, normal: Vector3, arah: Vector3, elemen := "", bonus_crit := 0.0) -> void:
	super.terima_tembakan(damage, titik, normal, arah, elemen, bonus_crit)
	if hidup:
		keadaan = Waspada.TEMPUR
		kecurigaan = 1.0
		pernah_terdeteksi = true
		posisi_terakhir = kurir.global_position
		jeda_indra = 0.0

func _arah_ke(tujuan: Vector3, dt: float) -> Vector3:
	jeda_jalur -= dt
	var delta := (tujuan - global_position).slide(Vector3.UP)
	if delta.length() < 0.25:
		return Vector3.ZERO
	if not test_move(global_transform.translated(Vector3.UP * 0.02), delta):
		return delta.normalized()
	if jeda_jalur <= 0.0 or tujuan.distance_to(target_jalur) > 1.0:
		jalur = NAV.rute(self, tujuan)
		indeks_jalur = 1
		target_jalur = tujuan
		jeda_jalur = 0.9
	while indeks_jalur < jalur.size() and global_position.distance_to(jalur[indeks_jalur]) < 0.4:
		indeks_jalur += 1
	if indeks_jalur < jalur.size():
		return (jalur[indeks_jalur] - global_position).slide(Vector3.UP).normalized()
	# Jalur tertutup kendaraan dinamis: tunggu lalu hitung lagi, jangan dorong dinding.
	return Vector3.ZERO

func arah_gerak_tempur(gerak: Vector3, dt: float) -> Vector3:
	if test_move(global_transform.translated(Vector3.UP * 0.02), gerak.normalized() * 0.8):
		return _arah_ke(posisi_terakhir, dt) * laju_gerak
	return gerak

func _bergerak_ke(tujuan: Vector3, dt: float, laju := 1.25) -> void:
	var arah := _arah_ke(tujuan, dt)
	if sisa_stagger > 0.0:
		sisa_stagger -= dt
		arah = Vector3.ZERO
	velocity.x = move_toward(velocity.x, arah.x * laju, dt * 8.0)
	velocity.z = move_toward(velocity.z, arah.z * laju, dt * 8.0)
	velocity.y -= 12.0 * dt
	move_and_slide()
	if arah.length_squared() > 0.01:
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-arah.x, -arah.z), minf(dt * 6.0, 1.0))
	_animasi_gerak(dt, velocity.slide(Vector3.UP).length())

func perbarui_kewaspadaan(dt: float, _mata: Vector3, _dada: Vector3, jarak: float) -> bool:
	jeda_indra -= dt
	jeda_suara -= dt
	if jeda_indra <= 0.0:
		jeda_indra = 0.10
		terlihat = melihat_pemain()
		if terlihat:
			posisi_terakhir = kurir.global_position
		if not terlihat and keadaan != Waspada.TEMPUR and jeda_suara <= 0.0 and jarak < 5.5 and kurir.velocity.slide(Vector3.UP).length() > 3.0:
			jeda_suara = 2.0
			kecurigaan = maxf(kecurigaan, 0.35)
			_mulai_cari(kurir.global_position, 4.0)
	if terlihat:
		kecurigaan = minf(1.0, kecurigaan + dt * (0.65 if bool(kurir.get("mengendap")) else 1.65))
		if jarak < 1.5:
			kecurigaan = 1.0
		if kecurigaan >= 1.0:
			keadaan = Waspada.TEMPUR
			pernah_terdeteksi = true
			aggro = true
		else:
			keadaan = Waspada.CURIGA
	elif keadaan in [Waspada.TEMPUR, Waspada.CURIGA]:
		_mulai_cari(posisi_terakhir)
	if indikator != null:
		indikator.visible = jarak < 25.0
		indikator.text = ["PATROLI", "? CURIGA %d%%" % roundi(kecurigaan * 100), "! TERDETEKSI", "? MENCARI"][keadaan]
		indikator.modulate = [Color("8cb8bd"), Color("FFD166"), Color("FF3B8D"), Color("FFD166")][keadaan]
	if keadaan == Waspada.TEMPUR:
		return false # Gunakan combat, telegraph dan peluru milik kelas dasar.
	aggro = false
	if keadaan == Waspada.CURIGA:
		_bergerak_ke(global_position, dt, 0.0)
		var arah := posisi_terakhir - global_position
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-arah.x, -arah.z), minf(dt * 3.0, 1.0))
	elif keadaan == Waspada.CARI:
		sisa_cari -= dt
		kecurigaan = maxf(0.0, kecurigaan - dt * 0.10)
		_bergerak_ke(posisi_terakhir, dt, 1.6)
		if global_position.distance_to(posisi_terakhir) < 0.7:
			visual.rotation.y += dt * 1.1
		if sisa_cari <= 0.0:
			keadaan = Waspada.PATROLI
			kecurigaan = 0.0
	elif not rute_patroli.is_empty():
		jeda_patroli -= dt
		var tujuan := rute_patroli[indeks_patroli]
		if global_position.distance_to(tujuan) < 0.35:
			indeks_patroli = (indeks_patroli + 1) % rute_patroli.size()
			jeda_patroli = 1.5
		_bergerak_ke(global_position if jeda_patroli > 0.0 else rute_patroli[indeks_patroli], dt)
	return true
