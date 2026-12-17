@tool
extends Node3D
## Dua kendaraan berbagi putaran tetap di aspal Jalan Braga. Kendaraan berjalan
## di sebelah kiri sesuai arah perjalanan dan mendahulukan kurir.

const MODEL_KENDARAAN = preload("res://assets/vehicles/kendaraan_cyber.glb")
const MODEL_NPC = preload("res://assets/characters/npc_warga.glb")
const KIT = preload("res://bentuk.gd")
const EFEK_GORE = preload("res://komponen/efek_gore.gd")
const KENDARAAN_SCENE = preload("res://komponen/KendaraanKendarai.tscn")
const KENDARAAN_SCRIPT = preload("res://komponen/kendaraan_kendarai.gd")
const BANGKAI = preload("res://komponen/bangkai_kendaraan.gd")
const SHADER_BODI = preload("res://material/bodi_kendaraan.gdshader")
const NOISE_DETAIL = preload("res://material/GenanganNoise.tres")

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

## Lalu lintas Jalan Braga kini dilayani `peta/kehidupan_osm.gd` (jaringan menerus tanpa putaran); sirkuit lama dimatikan.
@export var aktif := false
@export var jalur_kurir := NodePath("../../../MC")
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
	var collider: CollisionShape3D
	var adalah_motor := false
	var warna_utama := Color.WHITE
	var warna_aksen_v := Color("42fff0")
	var trayek_v := "03  BRAGA"
	var stang: Node3D
	var bodi_motor: Node3D
	var pengendara: Node3D
	var sopir_bajak: Node3D
	var dibajak := false
	var waktu_dibajak := 0.0
	var tertabrak := false
	var waktu_tertabrak := 0.0
	var vel_lempar := Vector3.ZERO
	var vel_putar := Vector3.ZERO
	var rot_jatuh := Vector3.ZERO
	var jeda_kebal := 0.0
	var sisi_jatuh := 1.0
	var pengendara_terlempar := false
	var pengendara_parah := false
	var durasi_pengendara := 2.4
	var waktu_pengendara := 0.0
	var pengendara_bangkit := 0.0
	var vel_pengendara := Vector3.ZERO
	var vrot_pengendara := Vector3.ZERO
	var rot_pengendara := Vector3.ZERO
	var sudah_darah_jatuh := false
	var bangkai: RigidBody3D  # proksi fisika saat terpental

var kendaraan: Array[Kendaraan] = []
var kurir: Node3D
var bagian_mesh: Dictionary = {}
var bagian_npc: Dictionary = {}
var jeda_bajak := 0.0

func _ready() -> void:
	if not aktif:
		set_physics_process(false)
		return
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
	if not Engine.is_editor_hint():
		call_deferred("daftarkan_pengecualian")

func daftarkan_pengecualian() -> void:
	if get_tree() == null:
		return
	for veh in get_tree().get_nodes_in_group("kendaraan_kendarai"):
		if veh is PhysicsBody3D:
			for badan in kendaraan:
				veh.add_collision_exception_with(badan)
				badan.add_collision_exception_with(veh)

func ekstrak_aset() -> void:
	var src := MODEL_KENDARAAN.instantiate()
	for nama in ["AngkotBodi", "MotorBodi", "MotorStang", "RodaMobil", "RodaMotor"]:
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
	badan.collider = collider
	add_child(badan)
	badan.add_to_group("kendaraan_braga")
	kendaraan.append(badan)
	return badan

func _physics_process(delta: float) -> void:
	jeda_bajak = maxf(0.0, jeda_bajak - delta)
	var daftar_kendarai := get_tree().get_nodes_in_group("kendaraan_kendarai")
	var sedang_nyetir := is_instance_valid(kurir) and bool(kurir.get("sedang_mengemudi"))

	for badan in kendaraan:
		if badan.dibajak:
			badan.waktu_dibajak += delta
			var orang_bajak := badan.pengendara if badan.adalah_motor else badan.sopir_bajak
			if badan.pengendara_terlempar and orang_bajak != null:
				simulasikan_orang_jatuh(badan, orang_bajak, delta)
			var jauh := not is_instance_valid(kurir) or to_global(transformasi_rute(badan.jarak).origin).distance_to(kurir.global_position) > 12.0
			if (badan.waktu_dibajak > 16.0 and jauh) or badan.waktu_dibajak > 24.0:
				pulihkan_kendaraan(badan)
			continue
		badan.jeda_kebal = maxf(0.0, badan.jeda_kebal - delta)
		if badan.jeda_kebal <= 0.0:
			cek_tabrak_pemain(badan, daftar_kendarai)
		if badan.tertabrak:
			dorong_bila_berimpitan(badan, daftar_kendarai)
			proses_tertabrak(badan, delta)
			continue

		var jarak_aman := jarak_kendaraan_di_depan(badan)
		if is_instance_valid(kurir) and not sedang_nyetir:
			var pemain := to_local(kurir.global_position)
			jarak_aman = minf(jarak_aman, jarak_sebelum_kurir(badan, pemain))
			if badan.global_position.distance_to(kurir.global_position) < 3.4:
				jarak_aman = minf(jarak_aman, 0.25)
		var laju_tujuan := minf(LAJU_MAKS, sqrt(2.0 * REM * jarak_aman))
		var percepatan := REM if laju_tujuan < badan.laju else GAS
		var mengerem := laju_tujuan < badan.laju - 0.15 or badan.laju < 0.25
		badan.laju = move_toward(badan.laju, laju_tujuan, percepatan * delta)
		var langkah := minf(badan.laju * delta, jarak_aman)
		badan.laju = langkah / delta
		badan.jarak = fposmod(badan.jarak + langkah, PANJANG_RUTE)
		badan.transform = transformasi_rute(badan.jarak)
		if badan.adalah_motor:
			var s_rute := fposmod(badan.jarak, PANJANG_RUTE)
			var di_tikungan := (s_rute >= LURUS and s_rute < LURUS + BUSUR) or (s_rute >= 2.0 * LURUS + BUSUR)
			var target_stang := -0.34 if di_tikungan else 0.0
			var target_miring := (0.16 if di_tikungan else 0.0) * clampf(badan.laju / LAJU_MAKS, 0.0, 1.0)
			if badan.stang != null:
				badan.stang.rotation.y = lerpf(badan.stang.rotation.y, target_stang, minf(delta * 6.0, 1.0))
			if badan.bodi_motor != null:
				badan.bodi_motor.rotation.z = lerpf(badan.bodi_motor.rotation.z, target_miring, minf(delta * 5.0, 1.0))
		if badan.laju > 0.02:
			var d_rot := badan.laju * delta / badan.radius_roda
			for r in badan.roda:
				r.rotation.x += d_rot
		if badan.mat_rem != null:
			badan.mat_rem.emission_energy_multiplier = 3.8 if mengerem else 1.2

	perbarui_bajak_kendaraan(sedang_nyetir, daftar_kendarai)

func perbarui_bajak_kendaraan(sedang_nyetir: bool, daftar_kendarai: Array) -> void:
	if not is_instance_valid(kurir) or sedang_nyetir:
		KENDARAAN_SCRIPT.atur_prompt(self, "", false)
		return
	if KENDARAAN_SCRIPT.interaksi_misi_aktif(kurir):
		KENDARAAN_SCRIPT.atur_prompt(self, "", false)
		return
	var terdekat: Kendaraan = null
	var jarak_min := 3.6
	for badan in kendaraan:
		if badan.dibajak or badan.tertabrak:
			continue
		var d := badan.global_position.distance_to(kurir.global_position)
		if d < jarak_min and KENDARAAN_SCRIPT.bisa_dijangkau(kurir, badan):
			jarak_min = d
			terdekat = badan
	for v_item in daftar_kendarai:
		var veh := v_item as Node3D
		if veh != null and is_instance_valid(veh) and veh.global_position.distance_to(kurir.global_position) < minf(3.4, jarak_min):
			KENDARAAN_SCRIPT.atur_prompt(self, "", false)
			return
	if terdekat == null:
		KENDARAAN_SCRIPT.atur_prompt(self, "", false)
		return
	var nama_k := "Motor Listrik" if terdekat.adalah_motor else "Angkot Listrik"
	var pakai_gp := bool(kurir.get("pakai_gamepad"))
	KENDARAAN_SCRIPT.atur_prompt(self, ("Tekan Y/△ untuk bajak " if pakai_gp else "Tekan E untuk bajak ") + nama_k, true)
	if jeda_bajak <= 0.0 and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var tekan := Input.is_physical_key_pressed(KEY_E)
		var joy_id: int = int(kurir.get("joy_id"))
		if joy_id >= 0 and Input.is_joy_button_pressed(joy_id, JOY_BUTTON_Y):
			tekan = true
		if tekan:
			bajak_kendaraan(terdekat)

func bajak_kendaraan(badan: Kendaraan) -> Node:
	jeda_bajak = 0.7
	KENDARAAN_SCRIPT.atur_prompt(self, "", false)
	var tf_asal := badan.global_transform
	tf_asal.origin.y = maxf(tf_asal.origin.y, 0.08)

	# Pengemudi / pengendara terdorong keluar ke jalan tanpa darah lalu bangun lagi
	if badan.adalah_motor and badan.pengendara != null:
		var tf_p := badan.pengendara.global_transform
		badan.pengendara.reparent(self, true)
		badan.pengendara.top_level = false
		badan.pengendara.global_transform = tf_p
		badan.pengendara_terlempar = true
		badan.pengendara_parah = false
		badan.durasi_pengendara = 2.0
		badan.waktu_pengendara = 0.0
		badan.pengendara_bangkit = 0.0
		badan.sudah_darah_jatuh = false
		badan.vel_pengendara = -tf_asal.basis.x * 2.8 + Vector3.UP * 1.5
		badan.vrot_pengendara = Vector3(3.2, 2.5, 3.0)
		badan.rot_pengendara = badan.pengendara.global_rotation
		var gore := EFEK_GORE.dapatkan(self)
		if gore != null:
			gore.picu_tabrak_npc(tf_p.origin, -tf_asal.basis.x * 2.8, 0.25, false)
	else:
		if badan.sopir_bajak != null and is_instance_valid(badan.sopir_bajak):
			badan.sopir_bajak.queue_free()
		var sopir := Node3D.new()
		sopir.name = "SopirBajak"
		var mat_sopir := StandardMaterial3D.new()
		mat_sopir.albedo_color = Color("3a5874")
		mat_sopir.roughness = 0.78
		var mat_kep := StandardMaterial3D.new()
		mat_kep.albedo_color = Color("cfa082")
		mat_kep.roughness = 0.72
		for pair in [["Badan", mat_sopir], ["Kepala", mat_kep]]:
			var m: Mesh = bagian_npc.get(pair[0])
			if m != null:
				var mi := MeshInstance3D.new()
				mi.mesh = m
				mi.material_override = pair[1]
				mi.position = Vector3(0, -0.90, 0)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				sopir.add_child(mi)
		add_child(sopir)
		sopir.global_position = tf_asal.origin - tf_asal.basis.x * 1.15 + Vector3.UP * 0.90
		sopir.global_rotation = Vector3(0.0, badan.rotation.y - PI * 0.5, 0.0)
		badan.sopir_bajak = sopir
		badan.pengendara_terlempar = true
		badan.pengendara_parah = false
		badan.durasi_pengendara = 2.0
		badan.waktu_pengendara = 0.0
		badan.pengendara_bangkit = 0.0
		badan.sudah_darah_jatuh = false
		badan.vel_pengendara = -tf_asal.basis.x * 2.8 + Vector3.UP * 1.5
		badan.vrot_pengendara = Vector3(3.2, 2.5, 3.0)
		badan.rot_pengendara = sopir.global_rotation
		var gore := EFEK_GORE.dapatkan(self)
		if gore != null:
			gore.picu_tabrak_npc(sopir.global_position, -tf_asal.basis.x * 2.8, 0.25, false)

	badan.dibajak = true
	badan.waktu_dibajak = 0.0
	badan.visible = false
	badan.sync_to_physics = false
	if badan.collider != null:
		badan.collider.disabled = true

	var baru := KENDARAAN_SCENE.instantiate() as RigidBody3D
	baru.name = badan.name + "_Bajak"
	baru.set("jenis", 1 if badan.adalah_motor else 2)
	baru.set("warna_bodi", badan.warna_utama.to_html(false))
	baru.set("warna_aksen", badan.warna_aksen_v.to_html(false))
	baru.set("label_trayek", badan.trayek_v)
	baru.set("adalah_bajak", true)
	var induk := get_parent() if get_parent() != null else self
	induk.add_child(baru)
	baru.global_transform = tf_asal
	for k in kendaraan:
		baru.add_collision_exception_with(k)
		k.add_collision_exception_with(baru)
	KENDARAAN_SCRIPT.daftarkan_bajak(baru)
	baru.naik()
	return baru

func obb_tumpang_tindih(badan: Kendaraan, veh: RigidBody3D) -> Vector2:
	var jenis_v := int(veh.get("jenis"))
	var vhx := 0.80 if jenis_v == 0 else 0.34
	var vhz := 1.64 if jenis_v == 0 else 0.88
	var bhx := badan.ukuran.x * 0.5
	var bhz := badan.ukuran.z * 0.5

	var loc := badan.global_transform.affine_inverse() * veh.global_position
	if absf(loc.y) > 1.8:
		return Vector2.ZERO
	var b_rel := badan.global_transform.basis.inverse() * veh.global_transform.basis
	var lim_bx := bhx + absf(b_rel.x.x) * vhx + absf(b_rel.z.x) * vhz
	var lim_bz := bhz + absf(b_rel.x.z) * vhx + absf(b_rel.z.z) * vhz
	var ox := lim_bx - absf(loc.x)
	var oz := lim_bz - absf(loc.z)
	if ox <= 0.0 or oz <= 0.0:
		return Vector2.ZERO

	var loc_v := veh.global_transform.affine_inverse() * badan.global_position
	var b_inv := b_rel.inverse()
	var lim_vx := vhx + absf(b_inv.x.x) * bhx + absf(b_inv.z.x) * bhz
	var lim_vz := vhz + absf(b_inv.x.z) * bhx + absf(b_inv.z.z) * bhz
	var ovx := lim_vx - absf(loc_v.x)
	var ovz := lim_vz - absf(loc_v.z)
	if ovx <= 0.0 or ovz <= 0.0:
		return Vector2.ZERO

	# Kembalikan (penetrasi_min, loc.x) untuk pemisahan yang akurat
	return Vector2(minf(minf(ox, oz), minf(ovx, ovz)), loc.x)

func cek_tabrak_pemain(badan: Kendaraan, daftar_kendarai: Array) -> void:
	for v_item in daftar_kendarai:
		var veh := v_item as RigidBody3D
		if veh == null:
			continue
		var v_pemain: Vector3 = veh.linear_velocity
		if v_pemain.length_squared() < 1.0:
			continue
		var info := obb_tumpang_tindih(badan, veh)
		if info.x <= 0.0:
			continue
		var v_lalu := badan.vel_lempar if badan.tertabrak else (badan.global_transform.basis.z * badan.laju)
		var laju_rel := (v_pemain - v_lalu).length()
		if laju_rel <= 1.35 and v_pemain.length() <= 1.4:
			continue
		lontarkan_kendaraan(badan, veh, info.y, info.x, v_pemain, laju_rel, int(veh.get("jenis")))
		return

func dorong_bila_berimpitan(badan: Kendaraan, daftar_kendarai: Array) -> void:
	if badan.bangkai != null:
		return  # fisika proksi sudah menangani tumbukan
	for v_item in daftar_kendarai:
		var veh := v_item as RigidBody3D
		if veh == null:
			continue
		var info := obb_tumpang_tindih(badan, veh)
		if info.x <= 0.0:
			continue
		var pisah := badan.global_position - veh.global_position
		pisah.y = 0.0
		var arah_pisah := pisah.normalized() if pisah.length_squared() > 0.001 else Vector3.FORWARD
		badan.position += arah_pisah * (info.x + 0.06)
		var v_pemain := veh.linear_velocity
		var v_lalu := Vector3(badan.vel_lempar.x, 0.0, badan.vel_lempar.z)
		if v_pemain.length_squared() > v_lalu.length_squared():
			badan.vel_lempar.x = v_pemain.x * 1.15 + arah_pisah.x * 1.6
			badan.vel_lempar.z = v_pemain.z * 1.15 + arah_pisah.z * 1.6
			veh.linear_velocity = v_pemain * 0.85

func lontarkan_kendaraan(badan: Kendaraan, veh: RigidBody3D, loc_x: float, penetrasi: float, v_pemain: Vector3, laju_rel: float, jenis_v: int) -> void:
	var pisah := badan.global_position - veh.global_position
	pisah.y = 0.0
	var arah_pisah := pisah.normalized() if pisah.length_squared() > 0.001 else Vector3(v_pemain.x, 0.0, v_pemain.z).normalized()
	var maju_v := Vector3(v_pemain.x, 0.0, v_pemain.z)
	var arah_dorong := (maju_v.normalized() * 0.72 + arah_pisah * 0.28).normalized() if maju_v.length_squared() > 0.01 else arah_pisah
	var arah_samping := Vector3(-arah_dorong.z, 0.0, arah_dorong.x) * (1.0 if loc_x < 0.0 else -1.0)

	if badan.adalah_motor:
		badan.vel_lempar = arah_dorong * maxf(maju_v.length() * 1.25 + 2.5, clampf(laju_rel * 1.2, 5.5, 15.0)) + Vector3.UP * clampf(1.4 + laju_rel * 0.16, 1.5, 3.2)
		badan.sisi_jatuh = 1.0 if loc_x >= 0.0 else -1.0
		badan.vel_putar = Vector3(randf_range(-2.2, 2.2), randf_range(-6.0, 6.0), badan.sisi_jatuh * randf_range(4.8, 7.2))
		if badan.pengendara != null and not badan.pengendara_terlempar:
			var tf_peng := badan.pengendara.global_transform
			badan.pengendara.top_level = true
			badan.pengendara.global_transform = tf_peng
			badan.pengendara_terlempar = true
			var berdarah := laju_rel > 5.5
			badan.pengendara_parah = laju_rel > 9.5
			badan.durasi_pengendara = 10.5 if badan.pengendara_parah else (3.8 if berdarah else 2.4)
			badan.waktu_pengendara = 0.0
			badan.pengendara_bangkit = 0.0
			badan.sudah_darah_jatuh = false
			if not berdarah:
				badan.vel_pengendara = v_pemain * 0.90 + arah_samping * randf_range(0.8, 1.8) + Vector3.UP * clampf(1.2 + laju_rel * 0.14, 1.3, 2.2)
				badan.vrot_pengendara = Vector3(randf_range(3.0, 5.5), randf_range(-3.0, 3.0), randf_range(-4.0, 4.0))
			else:
				badan.vel_pengendara = v_pemain * 1.12 + arah_samping * randf_range(1.4, 2.8) + Vector3.UP * clampf(2.2 + laju_rel * 0.24, 2.4, 4.8)
				badan.vrot_pengendara = Vector3(randf_range(5.5, 9.5), randf_range(-5.0, 5.0), randf_range(-6.5, 6.5))
			badan.rot_pengendara = badan.pengendara.global_rotation
			var gore := EFEK_GORE.dapatkan(self)
			if gore != null:
				gore.picu_tabrak_npc(tf_peng.origin, v_pemain, clampf((laju_rel - 4.5) / 8.0, 0.25, 0.95), berdarah)
	else:
		var faktor := 1.08 if jenis_v == 0 else 0.65
		var dorong_min := maju_v.length() * (0.95 if jenis_v == 0 else 0.65) + (2.6 if jenis_v == 0 else 1.2)
		badan.vel_lempar = arah_dorong * maxf(dorong_min, clampf(laju_rel * faktor, 4.5, 13.5)) + Vector3.UP * clampf(0.45 + laju_rel * 0.06, 0.5, 1.3)
		badan.vel_putar = Vector3(randf_range(-0.8, 0.8), (1.0 if loc_x >= 0.0 else -1.0) * clampf(laju_rel * 0.35, 1.4, 4.2), randf_range(-1.1, 1.1))
		badan.position += arah_pisah * (penetrasi + 0.08)

	var v_lalu_sebelum := badan.global_transform.basis.z * badan.laju
	badan.tertabrak = true
	badan.waktu_tertabrak = 0.0
	badan.jeda_kebal = 0.16
	badan.laju = 0.0
	badan.rot_jatuh = badan.rotation
	badan.sync_to_physics = false
	if badan.collider != null:
		badan.collider.disabled = true

	# Proksi fisika sungguhan: momentum dipertukarkan menurut massa dan titik tumbuk, lalu terpental dan berguling.
	var tf_b := badan.global_transform
	tf_b.origin.y = maxf(tf_b.origin.y, 0.02)
	var ukuran_b := Vector3(badan.ukuran.x, 1.1 if badan.adalah_motor else 1.9, badan.ukuran.z)
	var rb := BANGKAI.buat(self, tf_b, ukuran_b, 210.0 if badan.adalah_motor else 920.0, v_lalu_sebelum)
	var titik := (veh.global_position + badan.global_position) * 0.5 + Vector3.UP * 0.45
	rb.add_collision_exception_with(veh)
	var lepas := func() -> void:
		if is_instance_valid(rb) and is_instance_valid(veh):
			rb.remove_collision_exception_with(veh)
	get_tree().create_timer(0.3).timeout.connect(lepas)
	BANGKAI.tumbukan(rb, veh, titik)
	if badan.adalah_motor:
		rb.apply_torque_impulse(Vector3(0.0, 0.0, badan.sisi_jatuh * rb.mass * clampf(laju_rel * 0.12, 0.6, 1.6)))
	badan.bangkai = rb
	if veh.has_method("picu_tabrakan"):
		veh.picu_tabrakan(maxf(laju_rel, 3.6), rb.mass)

func simulasikan_orang_jatuh(badan: Kendaraan, orang: Node3D, delta: float) -> void:
	badan.waktu_pengendara += delta
	var p_pos := orang.global_position
	var y_trotoar := 0.08 if (p_pos.x <= 14.0 or p_pos.x >= 22.0) else 0.0
	var y_dasar := y_trotoar + 0.22
	if not badan.pengendara_parah and badan.waktu_pengendara >= badan.durasi_pengendara:
		if badan.pengendara_bangkit < 1.0:
			badan.pengendara_bangkit = minf(1.0, badan.pengendara_bangkit + delta / 0.85)
			var t_b := smoothstep(0.0, 1.0, badan.pengendara_bangkit)
			p_pos.y = lerpf(y_dasar, y_trotoar + 0.90, t_b)
			badan.rot_pengendara.x = lerpf(badan.rot_pengendara.x, 0.0, minf(delta * 8.0, 1.0))
			badan.rot_pengendara.z = lerpf(badan.rot_pengendara.z, 0.0, minf(delta * 8.0, 1.0))
			orang.global_position = p_pos
			orang.global_rotation = badan.rot_pengendara
		return
	badan.vel_pengendara.y -= 15.0 * delta
	p_pos += badan.vel_pengendara * delta
	if p_pos.x < 12.4:
		p_pos.x = 12.4
		badan.vel_pengendara.x = absf(badan.vel_pengendara.x) * 0.35
	elif p_pos.x > 23.6:
		p_pos.x = 23.6
		badan.vel_pengendara.x = -absf(badan.vel_pengendara.x) * 0.35
	if p_pos.z < -23.0:
		p_pos.z = -23.0
		badan.vel_pengendara.z = absf(badan.vel_pengendara.z) * 0.35
	elif p_pos.z > 29.0:
		p_pos.z = 29.0
		badan.vel_pengendara.z = -absf(badan.vel_pengendara.z) * 0.35

	y_dasar = (0.08 if (p_pos.x <= 14.0 or p_pos.x >= 22.0) else 0.0) + 0.22
	if p_pos.y <= y_dasar:
		p_pos.y = y_dasar
		if badan.pengendara_parah and not badan.sudah_darah_jatuh:
			badan.sudah_darah_jatuh = true
			var gore := EFEK_GORE.dapatkan(self)
			if gore != null:
				gore.tambah_genangan(p_pos, 0.65)
		if badan.vel_pengendara.y < -2.0:
			badan.vel_pengendara.y = -badan.vel_pengendara.y * 0.22
		else:
			badan.vel_pengendara.y = 0.0
		badan.vel_pengendara.x = move_toward(badan.vel_pengendara.x, 0.0, 7.5 * delta)
		badan.vel_pengendara.z = move_toward(badan.vel_pengendara.z, 0.0, 7.5 * delta)
		badan.rot_pengendara.x = lerpf(badan.rot_pengendara.x, PI * 0.5, minf(delta * 10.0, 1.0))
		badan.rot_pengendara.z = lerpf(badan.rot_pengendara.z, 0.0, minf(delta * 10.0, 1.0))
		badan.vrot_pengendara *= maxf(0.0, 1.0 - 8.0 * delta)
	else:
		badan.rot_pengendara += badan.vrot_pengendara * delta
	orang.global_position = p_pos
	orang.global_rotation = badan.rot_pengendara

func proses_tertabrak(badan: Kendaraan, delta: float) -> void:
	badan.waktu_tertabrak += delta
	if badan.bangkai != null and is_instance_valid(badan.bangkai):
		badan.global_transform = badan.bangkai.global_transform
		if badan.mat_rem != null:
			badan.mat_rem.emission_energy_multiplier = 4.2 if fmod(badan.waktu_tertabrak, 0.4) < 0.2 else 0.8
		if badan.pengendara_terlempar and badan.pengendara != null:
			simulasikan_orang_jatuh(badan, badan.pengendara, delta)
		var jauh := not is_instance_valid(kurir) or badan.global_position.distance_to(kurir.global_position) > 10.0
		if (badan.waktu_tertabrak > 8.0 and jauh) or badan.waktu_tertabrak > 12.0:
			pulihkan_kendaraan(badan)
		return
	badan.vel_lempar.y -= 15.0 * delta
	badan.position += badan.vel_lempar * delta

	if badan.position.x < 12.9:
		badan.position.x = 12.9
		badan.vel_lempar.x = absf(badan.vel_lempar.x) * 0.45
	elif badan.position.x > 23.1:
		badan.position.x = 23.1
		badan.vel_lempar.x = -absf(badan.vel_lempar.x) * 0.45
	if badan.position.z < -22.0:
		badan.position.z = -22.0
		badan.vel_lempar.z = absf(badan.vel_lempar.z) * 0.45
	elif badan.position.z > 28.5:
		badan.position.z = 28.5
		badan.vel_lempar.z = -absf(badan.vel_lempar.z) * 0.45

	if badan.position.y <= 0.0:
		badan.position.y = 0.0
		if badan.vel_lempar.y < -1.2:
			badan.vel_lempar.y = -badan.vel_lempar.y * 0.25
		else:
			badan.vel_lempar.y = 0.0
		var gesek := 5.2 if badan.adalah_motor else 6.5
		badan.vel_lempar.x = move_toward(badan.vel_lempar.x, 0.0, gesek * delta)
		badan.vel_lempar.z = move_toward(badan.vel_lempar.z, 0.0, gesek * delta)

	badan.rot_jatuh.y += badan.vel_putar.y * delta
	badan.vel_putar.y = move_toward(badan.vel_putar.y, 0.0, 3.2 * delta)
	if badan.adalah_motor:
		var target_z := badan.sisi_jatuh * 1.38
		badan.rot_jatuh.z = lerpf(badan.rot_jatuh.z, target_z, minf(delta * 6.5, 1.0))
		badan.rot_jatuh.x = lerpf(badan.rot_jatuh.x, 0.0, minf(delta * 4.0, 1.0))
	else:
		badan.rot_jatuh.x = lerpf(badan.rot_jatuh.x, 0.0, minf(delta * 5.0, 1.0))
		badan.rot_jatuh.z = lerpf(badan.rot_jatuh.z, 0.0, minf(delta * 5.0, 1.0))
	badan.rotation = badan.rot_jatuh

	if badan.mat_rem != null:
		badan.mat_rem.emission_energy_multiplier = 4.2 if fmod(badan.waktu_tertabrak, 0.4) < 0.2 else 0.8

	if badan.pengendara_terlempar and badan.pengendara != null:
		simulasikan_orang_jatuh(badan, badan.pengendara, delta)

	var jauh_dari_kurir := not is_instance_valid(kurir) or badan.global_position.distance_to(kurir.global_position) > 10.0
	if (badan.waktu_tertabrak > 8.0 and jauh_dari_kurir) or badan.waktu_tertabrak > 12.0:
		pulihkan_kendaraan(badan)

func pulihkan_kendaraan(badan: Kendaraan) -> void:
	if badan.bangkai != null and is_instance_valid(badan.bangkai):
		badan.bangkai.queue_free()
	badan.bangkai = null
	badan.tertabrak = false
	badan.dibajak = false
	badan.waktu_tertabrak = 0.0
	badan.waktu_dibajak = 0.0
	badan.visible = true
	badan.laju = 0.0
	badan.vel_lempar = Vector3.ZERO
	badan.vel_putar = Vector3.ZERO
	badan.jarak = fposmod(badan.jarak + PANJANG_RUTE * 0.5, PANJANG_RUTE)
	badan.transform = transformasi_rute(badan.jarak)
	if badan.collider != null:
		badan.collider.disabled = false
	badan.sync_to_physics = true
	if badan.bodi_motor != null:
		badan.bodi_motor.rotation = Vector3.ZERO
	if badan.stang != null:
		badan.stang.rotation = Vector3.ZERO
	if badan.sopir_bajak != null and is_instance_valid(badan.sopir_bajak):
		badan.sopir_bajak.queue_free()
		badan.sopir_bajak = null
	if badan.pengendara != null:
		badan.pengendara_terlempar = false
		if badan.pengendara.get_parent() != badan:
			badan.pengendara.reparent(badan, false)
		badan.pengendara.top_level = false
		badan.pengendara.position = Vector3(0, 0.90, -0.15)
		badan.pengendara.rotation = Vector3.ZERO

func jarak_kendaraan_di_depan(badan: Kendaraan) -> float:
	var jarak_aman := PANJANG_RUTE
	for lain in kendaraan:
		if lain != badan and not lain.tertabrak and not lain.dibajak:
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

func pasang_bodi(induk: Node3D, mesh: Mesh, warna: Color, aksen: Color, k_rem: Kendaraan = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pemilik := k_rem if k_rem != null else (induk as Kendaraan)
	if mesh != null:
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i)
			if m == null:
				continue
			var dup := m.duplicate() as StandardMaterial3D
			if dup == null:
				continue
			if m.resource_name == "Bodi":
				var sb := ShaderMaterial.new()
				sb.shader = SHADER_BODI
				sb.set_shader_parameter("peta_detail", NOISE_DETAIL)
				sb.set_shader_parameter("warna_bodi", warna)
				sb.set_shader_parameter("logam", 0.50)
				sb.set_shader_parameter("kasar", 0.20)
				sb.set_shader_parameter("livery_angkot", 1.0 if (pemilik != null and not pemilik.adalah_motor) else 0.0)
				mi.set_surface_override_material(i, sb)
				continue
			elif m.resource_name == "Kaca":
				dup.roughness = 0.10
				dup.metallic_specular = 0.90
				dup.clearcoat_enabled = true
				dup.clearcoat = 0.85
				dup.clearcoat_roughness = 0.06
			elif m.resource_name == "Aksen":
				dup.albedo_color = aksen
				dup.emission_enabled = true
				dup.emission = aksen
				dup.emission_energy_multiplier = 2.0
			elif m.resource_name == "Rem" and pemilik != null:
				if pemilik.mat_rem == null:
					pemilik.mat_rem = dup
				dup = pemilik.mat_rem
			mi.set_surface_override_material(i, dup)
	induk.add_child(mi)
	return mi

func bentuk_angkot(angkot: Kendaraan, warna: Color = warna_angkot, label_trayek: String = trayek) -> void:
	angkot.warna_utama = warna
	angkot.warna_aksen_v = Color("42fff0")
	angkot.trayek_v = label_trayek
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
	motor.adalah_motor = true
	motor.warna_utama = warna
	motor.warna_aksen_v = Color("ff9636")
	motor.radius_roda = 0.27
	var bodi_vis := Node3D.new()
	bodi_vis.name = "BodiMotorVisual"
	motor.add_child(bodi_vis)
	motor.bodi_motor = bodi_vis
	pasang_bodi(bodi_vis, bagian_mesh.get("MotorBodi"), warna, Color("ff9636"), motor)
	var stang_poros := Node3D.new()
	stang_poros.name = "PorosStang"
	stang_poros.position = Vector3(0.0, 0.94, 0.46)
	stang_poros.rotation.x = -0.18
	bodi_vis.add_child(stang_poros)
	var stang_node := Node3D.new()
	stang_node.name = "StangMotor"
	stang_poros.add_child(stang_node)
	motor.stang = stang_node
	pasang_bodi(stang_node, bagian_mesh.get("MotorStang"), warna, Color("ff9636"), motor)
	var rm: Mesh = bagian_mesh.get("RodaMotor")
	for sz in [-0.58, 0.62]:
		var r := pasang_bodi(motor, rm, warna, Color("ff9636"), motor)
		r.position = Vector3(0, 0.27, sz)
		motor.roda.append(r)
	var kit := KIT.new()
	motor.add_child(kit)
	kit.shadow(0.95, 2.05)
	var peng := Node3D.new()
	peng.name = "Pengendara"
	peng.position = Vector3(0, 0.90, -0.15)
	motor.add_child(peng)
	motor.pengendara = peng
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
			mi.position = Vector3(0, -0.95, 0)
			mi.rotation.x = 0.20
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			peng.add_child(mi)
