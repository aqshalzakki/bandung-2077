@tool
extends Node3D
## Dua kendaraan berbagi putaran tetap di aspal Jalan Braga. Kendaraan berjalan
## di sebelah kiri sesuai arah perjalanan dan mendahulukan kurir.

const MODEL_KENDARAAN = preload("res://assets/vehicles/kendaraan_cyber.glb")
const MODEL_NPC = preload("res://assets/characters/npc_warga.glb")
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
	var roda: Array[Node3D] = []
	var radius_roda := 0.32
	var mat_rem: StandardMaterial3D

var kendaraan: Array[Kendaraan] = []
var kurir: Node3D
var bagian_mesh: Dictionary = {}
var bagian_npc: Dictionary = {}

func _ready() -> void:
	ekstrak_aset()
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

func ekstrak_aset() -> void:
	var src := MODEL_KENDARAAN.instantiate()
	for nama in ["AngkotBodi", "MotorBodi", "RodaMobil", "RodaMotor"]:
		var n := src.find_child(nama, true, false) as MeshInstance3D
		if n != null and n.mesh != null:
			bagian_mesh[nama] = n.mesh
	src.free()
	var nsrc := MODEL_NPC.instantiate()
	for nama in ["Badan", "Kepala"]:
		var n := nsrc.find_child(nama, true, false) as MeshInstance3D
		if n != null and n.mesh != null:
			bagian_npc[nama] = n.mesh
	nsrc.free()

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
		var mengerem := laju_tujuan < badan.laju - 0.15 or badan.laju < 0.25
		badan.laju = move_toward(badan.laju, laju_tujuan, percepatan * delta)
		var langkah := minf(badan.laju * delta, jarak_aman)
		badan.laju = langkah / delta
		badan.jarak = fposmod(badan.jarak + langkah, PANJANG_RUTE)
		badan.transform = transformasi_rute(badan.jarak)
		if badan.laju > 0.02:
			var d_rot := badan.laju * delta / badan.radius_roda
			for r in badan.roda:
				r.rotation.x += d_rot
		if badan.mat_rem != null:
			badan.mat_rem.emission_energy_multiplier = 3.8 if mengerem else 1.2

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

func pasang_bodi(induk: Kendaraan, mesh: Mesh, warna: Color, aksen: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if mesh != null:
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i)
			if m == null:
				continue
			var dup := m.duplicate() as StandardMaterial3D
			if dup == null:
				continue
			if m.resource_name == "Bodi":
				dup.albedo_color = warna
				dup.roughness = 0.24
				dup.metallic = 0.45
			elif m.resource_name == "Aksen":
				dup.albedo_color = aksen
				dup.emission_enabled = true
				dup.emission = aksen
				dup.emission_energy_multiplier = 2.0
			elif m.resource_name == "Rem":
				if induk.mat_rem == null:
					induk.mat_rem = dup
				dup = induk.mat_rem
			mi.set_surface_override_material(i, dup)
	induk.add_child(mi)
	return mi

func bentuk_angkot(angkot: Kendaraan, warna: Color = warna_angkot, label_trayek: String = trayek) -> void:
	angkot.radius_roda = 0.32
	pasang_bodi(angkot, bagian_mesh.get("AngkotBodi"), warna, Color("42fff0"))
	var rm: Mesh = bagian_mesh.get("RodaMobil")
	for sx in [-0.76, 0.76]:
		for sz in [-1.06, 1.06]:
			var r := pasang_bodi(angkot, rm, warna, Color("42fff0"))
			r.position = Vector3(sx, 0.32, sz)
			angkot.roda.append(r)
	var papan := KIT.new()
	angkot.add_child(papan)
	papan.shadow(2.2, 4.1)
	papan.words(0, 1.62, 1.62, label_trayek, 0.11, "aeffdb", papan.FONT_MONO)
	for sisi in [-1, 1]:
		papan.words(sisi * 0.84, 0.74, -0.45, "ANGKOT  LISTRIK", 0.104, "e5efdd").rotation.y = sisi * PI / 2

func bentuk_motor(motor: Kendaraan, warna: Color = warna_motor, jaket: String = "638570") -> void:
	motor.radius_roda = 0.27
	pasang_bodi(motor, bagian_mesh.get("MotorBodi"), warna, Color("ff9636"))
	var rm: Mesh = bagian_mesh.get("RodaMotor")
	for sz in [-0.58, 0.62]:
		var r := pasang_bodi(motor, rm, warna, Color("ff9636"))
		r.position = Vector3(0, 0.27, sz)
		motor.roda.append(r)
	var kit := KIT.new()
	motor.add_child(kit)
	kit.shadow(0.95, 2.05)
	var mat_org := StandardMaterial3D.new()
	mat_org.albedo_color = Color(jaket)
	mat_org.roughness = 0.78
	var mat_helm := StandardMaterial3D.new()
	mat_helm.albedo_color = Color("cfd8dc")
	mat_helm.roughness = 0.25
	mat_helm.metallic = 0.35
	for pair in [["Badan", mat_org], ["Kepala", mat_helm]]:
		var m: Mesh = bagian_npc.get(pair[0])
		if m != null:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			mi.material_override = pair[1]
			mi.position = Vector3(0, -0.05, -0.15)
			mi.rotation.x = 0.20
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			motor.add_child(mi)
