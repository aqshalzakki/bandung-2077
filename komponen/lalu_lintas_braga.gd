@tool
extends Node3D
## Dua kendaraan berbagi putaran tetap di aspal Jalan Braga. Kendaraan berjalan
## di sebelah kiri sesuai arah perjalanan dan mendahulukan kurir.

const DETAIL = preload("res://komponen/DetailGang.tscn")
const KIT = preload("res://bentuk.gd")

const X_TENGAH := 18.0
const Z_UTARA := -11.2
const Z_SELATAN := 24.0
const RADIUS := 1.9
const LURUS := Z_SELATAN - Z_UTARA
const BUSUR := PI * RADIUS
const PANJANG_RUTE := 2.0 * (LURUS + BUSUR)
const LANGKAH_SENSOR := 0.3
const JANGKAUAN_SENSOR := 7.2
const LAJU_MAKS := 4.4
const REM := 5.0
const GAS := 1.65
const RADIUS_KURIR := 0.42
const JARAK_ANTAR_KENDARAAN := 1.3

@export var jalur_kurir := NodePath("../../../Kurir")
@export var warna_angkot := Color("209883")
@export var warna_motor := Color("b44c82")
@export var trayek := "03  BRAGA"

class Kendaraan extends AnimatableBody3D:
	var jarak: float
	var laju := 0.0
	var ukuran: Vector3

var kendaraan: Array[Kendaraan] = []
var kurir: Node3D

func _ready() -> void:
	var angkot := buat_kendaraan("AngkotListrik", 8.0, Vector3(1.72, 1.92, 3.48))
	var motor := buat_kendaraan("MotorLintas", 24.5, Vector3(0.72, 1.65, 1.86))
	var angkot2 := buat_kendaraan("AngkotDago", 41.0, Vector3(1.72, 1.92, 3.48))
	var motor2 := buat_kendaraan("MotorKurir2", 57.5, Vector3(0.72, 1.65, 1.86))
	var angkot3 := buat_kendaraan("AngkotCiroyom", 74.0, Vector3(1.72, 1.92, 3.48))
	bentuk_angkot(angkot, warna_angkot, trayek)
	bentuk_motor(motor, warna_motor, "638570")
	bentuk_angkot(angkot2, Color("327fa8"), "07  DAGO")
	bentuk_motor(motor2, Color("c97e34"), "4c5e8a")
	bentuk_angkot(angkot3, Color("4a8f64"), "05  CIROYOM")
	kurir = get_node_or_null(jalur_kurir) as Node3D
	set_physics_process(not Engine.is_editor_hint())

func buat_kendaraan(nama: String, awal: float, ukuran: Vector3) -> Kendaraan:
	var badan := Kendaraan.new()
	badan.name = nama
	badan.jarak = awal
	badan.ukuran = ukuran
	badan.transform = transformasi_rute(awal)
	badan.collision_mask = 0
	var collider := CollisionShape3D.new()
	var kotak := BoxShape3D.new()
	kotak.size = ukuran
	collider.shape = kotak
	collider.position.y = ukuran.y * 0.5 + 0.02
	badan.add_child(collider)
	add_child(badan)
	badan.add_to_group("kendaraan_braga")
	kendaraan.append(badan)
	return badan

func _physics_process(delta: float) -> void:
	for badan in kendaraan:
		var jarak_aman := jarak_kendaraan_di_depan(badan)
		if is_instance_valid(kurir):
			var pemain := to_local(kurir.global_position)
			jarak_aman = minf(jarak_aman, jarak_sebelum_kurir(badan, pemain))
		var laju_tujuan := minf(LAJU_MAKS, sqrt(2.0 * REM * jarak_aman))
		var percepatan := REM if laju_tujuan < badan.laju else GAS
		badan.laju = move_toward(badan.laju, laju_tujuan, percepatan * delta)
		var langkah := minf(badan.laju * delta, jarak_aman)
		badan.laju = langkah / delta
		badan.jarak = fposmod(badan.jarak + langkah, PANJANG_RUTE)
		badan.transform = transformasi_rute(badan.jarak)

func jarak_kendaraan_di_depan(badan: Kendaraan) -> float:
	var jarak_aman := PANJANG_RUTE
	for lain in kendaraan:
		if lain != badan:
			var jarak_pusat := fposmod(lain.jarak - badan.jarak, PANJANG_RUTE)
			var batas := (badan.ukuran.z + lain.ukuran.z) * 0.5 + JARAK_ANTAR_KENDARAAN
			jarak_aman = minf(jarak_aman, maxf(0.0, jarak_pusat - batas))
	return jarak_aman

func jarak_sebelum_kurir(badan: Kendaraan, pemain: Vector3) -> float:
	var di_luar_tinggi := pemain.y > badan.ukuran.y + 0.10 or pemain.y < -1.7
	if di_luar_tinggi or badan.position.distance_squared_to(pemain) > 100.0:
		return JANGKAUAN_SENSOR
	var batas_x := badan.ukuran.x * 0.5 + RADIUS_KURIR + 0.20
	var batas_z := badan.ukuran.z * 0.5 + RADIUS_KURIR + 0.28
	for i in range(roundi(JANGKAUAN_SENSOR / LANGKAH_SENSOR) + 1):
		var jarak := i * LANGKAH_SENSOR
		var lokal := transformasi_rute(badan.jarak + jarak).affine_inverse() * pemain
		if absf(lokal.x) < batas_x and absf(lokal.z) < batas_z:
			return maxf(0.0, jarak - LANGKAH_SENSOR)
	return JANGKAUAN_SENSOR

func posisi_rute(jarak: float) -> Vector3:
	return transformasi_rute(jarak).origin

func arah_rute(jarak: float) -> Vector3:
	return transformasi_rute(jarak).basis.z

func transformasi_rute(jarak: float) -> Transform3D:
	var s := fposmod(jarak, PANJANG_RUTE)
	if s < LURUS:
		return Transform3D(Basis.IDENTITY, Vector3(X_TENGAH + RADIUS, 0.0, Z_UTARA + s))
	s -= LURUS
	if s < BUSUR:
		return putaran(Z_SELATAN, s / RADIUS)
	s -= BUSUR
	if s < LURUS:
		return Transform3D(Basis(Vector3.UP, PI), Vector3(X_TENGAH - RADIUS, 0.0, Z_SELATAN - s))
	return putaran(Z_UTARA, PI + (s - LURUS) / RADIUS)

func putaran(z: float, sudut: float) -> Transform3D:
	var titik := Vector3(X_TENGAH + RADIUS * cos(sudut), 0.0, z + RADIUS * sin(sudut))
	return Transform3D(Basis(Vector3.UP, -sudut), titik)

func bentuk_angkot(angkot: Kendaraan, warna: Color = warna_angkot, label_trayek: String = trayek) -> void:
	var d = DETAIL.instantiate()
	angkot.add_child(d)
	var f := Transform3D.IDENTITY
	var karet := "171924"
	var kaca := "233749"
	var krem := "d4d3be"
	d.piece(f, "dinding", Vector3(0, 0.58, 0.0), Vector3(1.57, 0.67, 3.28), warna)
	d.piece(f, "dinding", Vector3(0, 1.24, -0.06), Vector3(1.53, 0.82, 3.11), kaca)
	d.piece(f, "dinding", Vector3(0, 1.74, -0.16), Vector3(1.55, 0.24, 2.93), krem)
	d.piece(f, "dinding", Vector3(0, 1.55, 1.24), Vector3(1.54, 0.21, 0.31), krem, Vector3(0.27, 0, 0))
	d.piece(f, "dinding", Vector3(0, 0.91, 1.40), Vector3(1.56, 0.25, 0.53), warna)
	d.piece(f, "dinding", Vector3(0, 1.25, 1.54), Vector3(1.45, 0.50, 0.06), kaca, Vector3(-0.34, 0, 0))
	d.piece(f, "dinding", Vector3(0, 1.27, -1.63), Vector3(1.42, 0.53, 0.07), kaca)
	for sisi in [-1, 1]:
		for z in [-1.07, 1.02]:
			d.piece(f, "tabung", Vector3(sisi * 0.727, 0.28, z), Vector3(0.56, 0.21, 0.56), karet, Vector3(0, 0, PI * 0.5))
			d.piece(f, "tabung", Vector3(sisi * 0.836, 0.28, z), Vector3(0.29, 0.022, 0.29), "68798c", Vector3(0, 0, PI * 0.5))
		for z in [-1.53, -0.76, 0.14, 0.99, 1.4]:
			d.piece(f, "dinding", Vector3(sisi * 0.77, 1.26, z), Vector3(0.026, 0.63, 0.085), krem)
		d.piece(f, "dinding", Vector3(sisi * 0.793, 0.84, 0), Vector3(0.02, 0.085, 3.20), krem)
		d.piece(f, "led", Vector3(sisi * 0.785, 0.92, -0.75), Vector3(0.022, 0.026, 1.2), "71edca")
		d.piece(f, "led", Vector3(sisi * 0.53, 0.70, 1.665), Vector3(0.33, 0.115, 0.018), "e3f4fd")
		d.piece(f, "led", Vector3(sisi * 0.59, 0.68, -1.657), Vector3(0.23, 0.095, 0.026), "ff4d5f")
		d.piece(f, "dinding", Vector3(0, 0.37, sisi * 1.63), Vector3(1.61, 0.13, 0.16), karet)
	d.piece(f, "dinding", Vector3(0, 1.56, 1.49), Vector3(0.72, 0.19, 0.055), "1f3037")
	d.piece(f, "dinding", Vector3(0.42, 1.36, -1.03), Vector3(0.57, 0.42, 0.06), "426d79")
	d.piece(f, "dinding", Vector3(0, 0.55, -1.66), Vector3(0.62, 0.14, 0.05), "d2b34f")
	var papan := KIT.new()
	angkot.add_child(papan)
	papan.words(0, 1.55, 1.521, label_trayek, 0.11, "aeffdb", papan.FONT_MONO)
	for sisi in [-1, 1]:
		papan.words(sisi * 0.812, 0.71, -0.51, "ANGKOT  LISTRIK", 0.104, "e5efdd").rotation.y = sisi * PI / 2
	d.build()
	for mesh: MultiMeshInstance3D in d.get_children():
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func bentuk_motor(motor: Kendaraan, warna: Color = warna_motor, jaket: String = "638570") -> void:
	var d = DETAIL.instantiate()
	motor.add_child(d)
	var f := Transform3D.IDENTITY
	var gelap := "252034"
	for z in [-0.62, 0.63]:
		d.piece(f, "tabung", Vector3(0, 0.25, z), Vector3(0.50, 0.16, 0.50), gelap, Vector3(0, 0, PI * 0.5))
		d.piece(f, "tabung", Vector3(0, 0.25, z), Vector3(0.25, 0.18, 0.25), "66768a", Vector3(0, 0, PI * 0.5))
	d.piece(f, "dinding", Vector3(0, 0.43, -0.18), Vector3(0.37, 0.23, 1.02), warna)
	d.piece(f, "dinding", Vector3(0, 0.65, 0.39), Vector3(0.33, 0.53, 0.22), warna, Vector3(-0.20, 0, 0))
	d.piece(f, "dinding", Vector3(0, 0.63, -0.23), Vector3(0.33, 0.12, 0.64), gelap)
	d.piece(f, "dinding", Vector3(0, 0.92, 0.40), Vector3(0.61, 0.043, 0.048), gelap)
	d.piece(f, "led", Vector3(0, 0.73, 0.585), Vector3(0.19, 0.08, 0.022), "f2dfa7")
	d.piece(f, "led", Vector3(0, 0.53, -0.71), Vector3(0.17, 0.048, 0.02), "fa4c7c")
	d.piece(f, "bola", Vector3(0, 1.45, 0.17), Vector3(0.31, 0.32, 0.31), "bcd6ce")
	d.piece(f, "bola", Vector3(0, 1.45, 0.29), Vector3(0.27, 0.17, 0.15), "24384b")
	d.piece(f, "bola", Vector3(0, 1.11, -0.055), Vector3(0.46, 0.64, 0.31), jaket, Vector3(0.40, 0, 0))
	d.piece(f, "bola", Vector3(0, 0.755, -0.22), Vector3(0.33, 0.27, 0.28), gelap)
	for sisi in [-1, 1]:
		var x: float = sisi * 0.22
		d.link(f, "tabung", Vector3(x, 1.21, 0.06), Vector3(x * 1.25, 0.925, 0.40), 0.11, jaket)
		d.link(f, "tabung", Vector3(x * 0.72, 0.76, -0.22), Vector3(x, 0.65, 0.16), 0.13, gelap)
		d.link(f, "tabung", Vector3(x, 0.65, 0.16), Vector3(x, 0.41, 0.085), 0.105, gelap)
	d.build()
	for mesh: MultiMeshInstance3D in d.get_children():
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
