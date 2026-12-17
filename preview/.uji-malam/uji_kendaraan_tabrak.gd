extends SceneTree
## Zebra cross, tabrakan dan pembajakan kendaraan lalu lintas OSM, tabrakan kendaraan kendarai (dua sisi,
## motor melempar pengendara), dan tabrakan terhadap lalu lintas Jalan Braga berbasis fisika.

const SCENE := preload("res://komponen/KendaraanKendarai.tscn")
var osm
var hidup
var kurir
var kamera: Camera3D
var gagal := 0

func cek(nama: String, ok: bool, info := "") -> void:
	print(("OK    " if ok else "GAGAL ") + nama + " " + info)
	if not ok:
		gagal += 1

func _initialize() -> void:
	call_deferred("uji")

func uji() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	osm = current_scene.get_node("Peta/PetaOSM")
	hidup = get_first_node_in_group("kehidupan_osm")
	kurir = current_scene.get_node("MC")
	kurir.set_physics_process(false)
	kamera = Camera3D.new()
	current_scene.add_child(kamera)
	kamera.make_current()

	# 1. Zebra cross
	await osm.muat_chunk("0,2")
	var zebra := 0
	var marka := osm.chunk_aktif["0,2"].get_node_or_null("MarkaOSM") as MeshInstance3D
	if marka != null:
		var arr := marka.mesh.surface_get_arrays(0)
		for c in arr[Mesh.ARRAY_COLOR]:
			if c.is_equal_approx(Color("e9edf0")) or c.is_equal_approx(Color("e9edf0").srgb_to_linear()):
				zebra += 1
	cek("zebra cross digambar", zebra >= 24, "titik=%d" % zebra)

	# 2. Lalu lintas OSM: tabrak lalu bajak
	await _siapkan_lalu_lintas()
	var idx_motor := _cari_aktif(true)
	var idx_angkot := _cari_aktif(false)
	cek("ada motor dan angkot OSM aktif", idx_motor >= 0 and idx_angkot >= 0, "motor=%d angkot=%d" % [idx_motor, idx_angkot])
	if idx_motor >= 0:
		await _uji_tabrak_osm(idx_motor)
	if idx_angkot >= 0:
		await _uji_tabrak_osm(idx_angkot)
	idx_angkot = _cari_aktif(false)
	if idx_angkot >= 0:
		await _uji_bajak(idx_angkot)

	# 3. Kendaraan kendarai saling bertabrakan
	await _uji_tabrak_kendarai()

	await _uji_lalu_lintas_braga()
	print("UJI KENDARAAN TABRAK gagal=", gagal)
	quit(gagal)

func _siapkan_lalu_lintas() -> void:
	var titik := Vector3.ZERO
	var terbaik := 0.0
	for seg in osm.chunks_data["1,0"].get("jalan", []):
		if str(seg.kelas) in ["footway", "steps", "path", "pedestrian", "cycleway"] or float(seg.lebar) < 6.0:
			continue
		var a := Vector3(seg.a[0], 0, seg.a[1])
		var b := Vector3(seg.b[0], 0, seg.b[1])
		var dalam := Rect2(135, 15, 90, 90)  # jauh dari tepi chunk 1,0 supaya proksi selalu di atas lantai
		if a.distance_to(b) > terbaik and dalam.has_point(Vector2(a.x, a.z)) and dalam.has_point(Vector2(b.x, b.z)):
			terbaik = a.distance_to(b)
			titik = a.lerp(b, 0.5)
	kamera.global_position = titik + Vector3.UP * 2.0
	kurir.global_position = titik + Vector3(0, 0.1, 6)
	await osm.muat_chunk("1,0")
	await osm.muat_chunk("2,0")
	await osm.muat_chunk("1,1")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 9000:
		await process_frame
		if _cari_aktif(true) >= 0 and _cari_aktif(false) >= 0:
			break

func _cari_aktif(motor: bool) -> int:
	for i in hidup.kendaraan_osm.size():
		var k: Dictionary = hidup.kendaraan_osm[i]
		if bool(k["aktif"]) and bool(k["motor"]) == motor and not bool(k.get("tertabrak", false)) and (k["node"] as Node3D).visible:
			return i
	return -1

func _stub_kendaraan(jenis: int, massa: float) -> RigidBody3D:
	var skrip := GDScript.new()
	skrip.source_code = "extends RigidBody3D\nvar jenis := %d\nvar dipanggil := 0\nvar laju_terakhir := 0.0\nfunc picu_tabrakan(l, _m := 0.0, _t := Vector3.INF):\n\tdipanggil += 1\n\tlaju_terakhir = l\n" % jenis
	skrip.reload()
	var rb := RigidBody3D.new()
	rb.set_script(skrip)
	rb.mass = massa
	rb.gravity_scale = 0.0
	rb.add_to_group("kendaraan_kendarai")
	current_scene.add_child(rb)
	return rb

func _uji_tabrak_osm(idx: int) -> void:
	var k: Dictionary = hidup.kendaraan_osm[idx]
	var motor: bool = k["motor"]
	var node: Node3D = k["node"]
	var veh := _stub_kendaraan(0, 680.0)
	var arah := -node.global_basis.z
	for n in 8:
		# Mobil pemain menabrak dari belakang dengan laju tinggi.
		veh.global_position = node.global_position - node.global_basis.z * 0.0 + Vector3.UP * 0.6
		veh.linear_velocity = node.global_basis.z * 11.0
		await physics_frame
		await process_frame
		if bool(k.get("tertabrak", false)):
			break
	var nama := "motor" if motor else "angkot"
	cek("%s OSM tertabrak" % nama, bool(k.get("tertabrak", false)))
	cek("%s OSM punya proksi fisika" % nama, k.get("bangkai") != null and is_instance_valid(k.get("bangkai")))
	cek("%s OSM memicu kerusakan pada penabrak" % nama, int(veh.get("dipanggil")) > 0)
	if motor:
		cek("pengendara motor terlempar" , bool(k.get("peng_lepas", false)))
	var rb: RigidBody3D = k["bangkai"]
	var puncak := 0.0
	var t_p := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_p < 600:
		await physics_frame
		if rb != null and is_instance_valid(rb):
			puncak = maxf(puncak, rb.linear_velocity.length())
	cek("proksi mendapat momentum dari penabrak", puncak > 2.0, "v_maks=%.1f" % puncak)
	await process_frame
	cek("visual mengikuti proksi", rb != null and is_instance_valid(rb) and node.global_position.distance_to(rb.global_position) < 0.2)
	veh.queue_free()
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 20000 and bool(k.get("tertabrak", false)):
		await process_frame
	cek("%s OSM pulih lalu dipakai ulang" % nama, not bool(k.get("tertabrak", false)))
	cek("pengendara kembali di jok", not bool(k.get("peng_lepas", false)) or not motor)

func _uji_bajak(idx: int) -> void:
	var k: Dictionary = hidup.kendaraan_osm[idx]
	var jumlah_sebelum := get_nodes_in_group("kendaraan_kendarai").size()
	var baru: Node = hidup.bajak_osm(idx)
	await process_frame
	cek("bajak membuat kendaraan kendarai", baru != null and get_nodes_in_group("kendaraan_kendarai").size() == jumlah_sebelum + 1)
	cek("kurir naik kendaraan bajakan", bool(kurir.get("sedang_mengemudi")))
	cek("kendaraan lalu lintas ditarik dari jalan", not bool(k["aktif"]))
	cek("pengemudi terlempar keluar", bool(k.get("peng_lepas", false)))
	if baru != null:
		baru.queue_free()
	kurir.set("sedang_mengemudi", false)

func _uji_tabrak_kendarai() -> void:
	var dasar := Vector3(18.0, 0.0, 5.0)
	kurir.global_position = dasar + Vector3(0, 0.1, 8)
	for sisa in get_nodes_in_group("kendaraan_kendarai"):
		sisa.queue_free()
	await process_frame
	var mobil := SCENE.instantiate() as RigidBody3D
	mobil.set("jenis", 0)
	current_scene.add_child(mobil)
	mobil.global_position = dasar + Vector3(0, 0.6, 0)
	var motor := SCENE.instantiate() as RigidBody3D
	motor.set("jenis", 1)
	current_scene.add_child(motor)
	motor.global_position = dasar + Vector3(0, 0.6, 9)
	for n in 40:
		await physics_frame
	mobil.linear_velocity = Vector3.ZERO
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 3500:
		motor.linear_velocity = Vector3(0, motor.linear_velocity.y, -13.0)
		await physics_frame
		if _hp(motor) < 100.0 and _hp(mobil) < 100.0:
			break
	var hp_mobil := _hp(mobil)
	var hp_motor := _hp(motor)
	cek("mobil yang diam ikut rusak saat ditabrak", hp_mobil < 100.0, "hp=%.0f" % hp_mobil)
	cek("motor rusak", hp_motor < 100.0, "hp=%.0f" % hp_motor)
	cek("motor lebih rusak dari mobil (massa lebih kecil)", hp_motor <= hp_mobil, "motor=%.0f mobil=%.0f" % [hp_motor, hp_mobil])
	# Motor yang dikendarai: tabrakan keras melempar pengendara.
	motor.global_position = dasar + Vector3(0, 0.6, 9)
	motor.linear_velocity = Vector3.ZERO
	motor.global_rotation = Vector3.ZERO
	mobil.global_position = dasar + Vector3(0, 0.6, 0)
	mobil.global_rotation = Vector3.ZERO
	kurir.global_position = motor.global_position + Vector3(1.0, 0.1, 0)
	kurir.set("hp", 100.0)
	motor.naik()
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 4000 and not bool(motor.get("dikendarai")):
		await physics_frame
	cek("pemain berhasil naik motor uji", bool(motor.get("dikendarai")))
	var t2 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t2 < 4000 and bool(motor.get("dikendarai")):
		motor.linear_velocity = Vector3(0, motor.linear_velocity.y, -13.0)
		await physics_frame
	cek("tabrakan keras melempar pengendara motor", not bool(motor.get("dikendarai")) and not bool(kurir.get("sedang_mengemudi")))
	cek("pengendara terluka", float(kurir.get("hp")) < 100.0, "hp=%.0f" % float(kurir.get("hp")))

func _hp(veh: Node) -> float:
	var kr = veh.get("kerusakan")
	return float(kr.hp) if kr != null else 100.0

func _uji_lalu_lintas_braga() -> void:
	var lalu = load("res://komponen/LaluLintasBraga.tscn").instantiate()
	lalu.set("aktif", true)
	current_scene.add_child(lalu)
	await process_frame
	cek("LaluLintasBraga ditemukan", lalu != null)
	if lalu == null:
		return
	for sisa in get_nodes_in_group("kendaraan_kendarai"):
		sisa.queue_free()
	await process_frame
	var badan = lalu.kendaraan[0]
	for b in lalu.kendaraan:
		if not b.adalah_motor:
			badan = b
			break
	var veh := _stub_kendaraan(0, 680.0)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 4000 and not badan.tertabrak:
		veh.global_position = badan.global_position + Vector3.UP * 0.6
		veh.linear_velocity = Vector3(0, 0, -9.0)
		await physics_frame
	cek("lalu lintas Braga tertabrak", badan.tertabrak)
	cek("lalu lintas Braga memakai proksi fisika", badan.bangkai != null and is_instance_valid(badan.bangkai))
	var puncak := 0.0
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 800:
		await physics_frame
		if badan.bangkai != null and is_instance_valid(badan.bangkai):
			puncak = maxf(puncak, badan.bangkai.linear_velocity.length())
	cek("angkot Braga terpental menurut momentum", puncak > 2.0, "v_maks=%.1f" % puncak)
	cek("visual angkot mengikuti proksi", badan.bangkai != null and is_instance_valid(badan.bangkai) and badan.global_position.distance_to(badan.bangkai.global_position) < 0.2)
	veh.queue_free()
	var t2 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t2 < 20000 and badan.tertabrak:
		await process_frame
	cek("lalu lintas Braga pulih", not badan.tertabrak and badan.bangkai == null)
