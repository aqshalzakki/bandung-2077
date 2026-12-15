extends Node3D
## Pejalan kaki dan lalu lintas ringan (MultiMesh + visual tanpa fisika)
## untuk seluruh koridor jalan OpenStreetMap di luar area inti Braga.

const MODEL_NPC := preload("res://assets/characters/npc_warga.glb")
const MODEL_KENDARAAN := preload("res://assets/vehicles/kendaraan_cyber.glb")
const DETAIL := preload("res://peta/detail_osm.gd")
const KIT := preload("res://bentuk.gd")

const JUMLAH_WARGA := 18
const JUMLAH_PAYUNG := 10
const JUMLAH_ANGKOT := 3
const JUMLAH_MOTOR := 3

const WARNA_JAKET := ["a85258", "417e91", "c58a49", "516660", "687db6",
	"9b5566", "648e66", "a68e72", "745f91", "8f5540", "487d5a", "b86b4b"]
const WARNA_KULIT := ["d6a98b", "b6866a", "e0b89c", "c6967a", "a8795f"]
const WARNA_PAYUNG := ["d7924c", "953d5a", "407e82", "65518a", "547ea1"]
const TINGGI_WARGA := [1.69, 1.81, 1.56, 1.75, 1.63, 1.79, 1.68, 1.55, 1.77, 1.61]
const TRAYEK_ANGKOT := [
	["01  CICAHEUM", "209883"],
	["02  DAGO", "327fa8"],
	["05  CIROYOM", "4a8f64"],
]
const WARNA_MOTOR := ["b44c82", "c97e34", "4a78a8"]
const JAKET_PENGENDARA := ["638570", "4c5e8a", "8f5540"]

var peta_osm: Node
var kurir: CharacterBody3D
var cuaca: Node
var wadah_warga: Node3D
var wadah_lalu: Node3D

var mm_jaket: MultiMesh
var mm_kepala: MultiMesh
var mm_lengan: MultiMesh
var mm_kaki: MultiMesh
var mm_payung: MultiMesh

var seg_jalan_kaki: Array[Dictionary] = []
var seg_kendaraan: Array[Dictionary] = []
var tanda_chunk_terakhir := ""
var jam := 0.0

var slot_warga: Array[Dictionary] = []
var kendaraan_osm: Array[Dictionary] = []
var info_mesin_cache := {"aktif": false, "pos": Vector3.ZERO, "laju": 0.0, "motor": false}

func _ready() -> void:
	add_to_group("kehidupan_osm")
	peta_osm = get_parent()
	kurir = get_node_or_null("../../../Kurir") as CharacterBody3D
	cuaca = get_node_or_null("../../../Cuaca")

	wadah_warga = Node3D.new()
	wadah_warga.name = "WargaOSM"
	add_child(wadah_warga)

	wadah_lalu = Node3D.new()
	wadah_lalu.name = "LaluLintasOSM"
	add_child(wadah_lalu)

	siapkan_warga()
	siapkan_kendaraan()
	visible = false

func siapkan_warga() -> void:
	var bagian := {}
	var src := MODEL_NPC.instantiate()
	for nama in ["Badan", "Kepala", "Lengan", "Kaki", "Payung"]:
		var n := src.find_child(nama, true, false) as MeshInstance3D
		if n != null and n.mesh != null:
			bagian[nama] = n.mesh
	src.free()

	var cat := StandardMaterial3D.new()
	cat.vertex_color_use_as_albedo = true
	cat.vertex_color_is_srgb = true
	cat.roughness = 0.78

	mm_jaket = buat_multimesh(wadah_warga, "Jaket", bagian.get("Badan"), cat, JUMLAH_WARGA)
	mm_kepala = buat_multimesh(wadah_warga, "Kepala", bagian.get("Kepala"), cat, JUMLAH_WARGA)
	mm_lengan = buat_multimesh(wadah_warga, "Lengan", bagian.get("Lengan"), cat, JUMLAH_WARGA * 2)
	mm_kaki = buat_multimesh(wadah_warga, "Kaki", bagian.get("Kaki"), cat, JUMLAH_WARGA * 2)
	mm_payung = buat_multimesh(wadah_warga, "Payung", bagian.get("Payung"), cat, JUMLAH_PAYUNG)

	for i in JUMLAH_WARGA:
		var warna := Color(WARNA_JAKET[i % WARNA_JAKET.size()])
		mm_jaket.set_instance_color(i, warna)
		mm_kepala.set_instance_color(i, Color(WARNA_KULIT[i % WARNA_KULIT.size()]))
		for sisi in 2:
			mm_lengan.set_instance_color(i * 2 + sisi, warna.darkened(0.08))
			mm_kaki.set_instance_color(i * 2 + sisi, Color("313b47").lerp(warna, 0.18))
		slot_warga.append({
			"aktif": false,
			"a": Vector3.ZERO,
			"b": Vector3.ZERO,
			"panjang": 10.0,
			"t": 0.5,
			"arah": 1.0 if i % 2 == 0 else -1.0,
			"laju": 0.98 + 0.04 * (i % 7),
			"jeda": 0.0,
			"durasi_obrol": 0.0,
			"pos": Vector3.ZERO,
			"yaw": 0.0,
			"kaget": 0.0,
			"tinggi": TINGGI_WARGA[i % TINGGI_WARGA.size()],
			"seg_id": -1,
		})
		sembunyikan_warga(i)
	for i in JUMLAH_PAYUNG:
		mm_payung.set_instance_color(i, Color(WARNA_PAYUNG[i % WARNA_PAYUNG.size()]))
		mm_payung.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -50.0, 0.0)))

func buat_multimesh(induk: Node3D, label: String, mesh: Mesh, cat: Material, jumlah: int) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.mesh = mesh
	m.instance_count = jumlah
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = m
	node.material_override = cat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers = 2
	node.visibility_range_end = 52.0
	node.visibility_range_end_margin = 5.0
	induk.add_child(node)
	return m

func siapkan_kendaraan() -> void:
	var mesh_v := {}
	var src := MODEL_KENDARAAN.instantiate()
	for nama in ["AngkotBodi", "MotorBodi", "MotorStang", "RodaMobil", "RodaMotor"]:
		var n := src.find_child(nama, true, false) as MeshInstance3D
		if n != null and n.mesh != null:
			mesh_v[nama] = n.mesh
	src.free()

	var mesh_npc := {}
	var nsrc := MODEL_NPC.instantiate()
	for nama in ["Badan", "Kepala"]:
		var n := nsrc.find_child(nama, true, false) as MeshInstance3D
		if n != null and n.mesh != null:
			mesh_npc[nama] = n.mesh
	nsrc.free()

	var mat_lampu_depan := StandardMaterial3D.new()
	mat_lampu_depan.albedo_color = Color("fff0cc")
	mat_lampu_depan.emission_enabled = true
	mat_lampu_depan.emission = Color("fff0cc")
	mat_lampu_depan.emission_energy_multiplier = 2.4

	for i in JUMLAH_ANGKOT:
		var data := buat_angkot_visual(i, mesh_v, mat_lampu_depan)
		kendaraan_osm.append(data)
	for i in JUMLAH_MOTOR:
		var data := buat_motor_visual(i, mesh_v, mesh_npc, mat_lampu_depan)
		kendaraan_osm.append(data)

func pasang_bodi(induk: Node3D, mesh: Mesh, warna: Color, aksen: Color, k_info: Dictionary) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 78.0
	mi.visibility_range_end_margin = 6.0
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
				if k_info["mat_rem"] == null:
					k_info["mat_rem"] = dup
				dup = k_info["mat_rem"]
			mi.set_surface_override_material(i, dup)
	induk.add_child(mi)
	return mi

func tambah_lampu_depan(induk: Node3D, pos: Vector3, ukuran: Vector3, mat: Material) -> void:
	var bm := BoxMesh.new()
	bm.size = ukuran
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 78.0
	mi.visibility_range_end_margin = 6.0
	induk.add_child(mi)

func buat_angkot_visual(idx: int, mesh_v: Dictionary, mat_depan: Material) -> Dictionary:
	var info: Array = TRAYEK_ANGKOT[idx % TRAYEK_ANGKOT.size()]
	var warna := Color(info[1])
	var aksen := Color("42fff0")
	var node := Node3D.new()
	node.name = "AngkotOSM_%d" % idx
	node.visible = false
	wadah_lalu.add_child(node)

	var k := {
		"node": node,
		"motor": false,
		"roda": [] as Array[Node3D],
		"radius_roda": 0.32,
		"mat_rem": null,
		"aktif": false,
		"seg_idx": -1,
		"a": Vector3.ZERO,
		"b": Vector3.ZERO,
		"panjang": 20.0,
		"lebar": 8.0,
		"jarak": 0.0,
		"laju_target": 6.2 + 0.55 * idx,
		"laju": 0.0,
		"mengerem": false,
		"pos": Vector3.ZERO,
		"yaw": 0.0,
		"setengah_panjang": 1.75,
		"setengah_lebar": 0.86,
	}
	pasang_bodi(node, mesh_v.get("AngkotBodi"), warna, aksen, k)
	var rm: Mesh = mesh_v.get("RodaMobil")
	for sx in [-0.76, 0.76]:
		for sz in [-1.06, 1.06]:
			var r := pasang_bodi(node, rm, warna, aksen, k)
			r.position = Vector3(sx, 0.32, sz)
			(k["roda"] as Array[Node3D]).append(r)
	for sx in [-0.56, 0.56]:
		tambah_lampu_depan(node, Vector3(sx, 0.62, 1.73), Vector3(0.20, 0.09, 0.04), mat_depan)

	var lbl := Label3D.new()
	lbl.font = KIT.FONT_MONO
	lbl.font_size = 96
	lbl.pixel_size = 0.11 / 96.0
	lbl.outline_size = 0
	lbl.text = info[0]
	lbl.modulate = Color("aeffdb")
	lbl.double_sided = false
	lbl.position = Vector3(0.0, 1.62, 1.62)
	lbl.visibility_range_end = 56.0
	node.add_child(lbl)
	return k

func buat_motor_visual(idx: int, mesh_v: Dictionary, mesh_npc: Dictionary, mat_depan: Material) -> Dictionary:
	var warna := Color(WARNA_MOTOR[idx % WARNA_MOTOR.size()])
	var aksen := Color("ff9636")
	var node := Node3D.new()
	node.name = "MotorOSM_%d" % idx
	node.visible = false
	wadah_lalu.add_child(node)

	var k := {
		"node": node,
		"motor": true,
		"roda": [] as Array[Node3D],
		"radius_roda": 0.27,
		"mat_rem": null,
		"aktif": false,
		"seg_idx": -1,
		"a": Vector3.ZERO,
		"b": Vector3.ZERO,
		"panjang": 20.0,
		"lebar": 8.0,
		"jarak": 0.0,
		"laju_target": 7.4 + 0.5 * idx,
		"laju": 0.0,
		"mengerem": false,
		"pos": Vector3.ZERO,
		"yaw": 0.0,
		"setengah_panjang": 0.95,
		"setengah_lebar": 0.36,
	}
	pasang_bodi(node, mesh_v.get("MotorBodi"), warna, aksen, k)
	var stang := Node3D.new()
	stang.position = Vector3(0.0, 0.94, 0.46)
	stang.rotation.x = -0.18
	node.add_child(stang)
	pasang_bodi(stang, mesh_v.get("MotorStang"), warna, aksen, k)
	var rm: Mesh = mesh_v.get("RodaMotor")
	for sz in [-0.58, 0.62]:
		var r := pasang_bodi(node, rm, warna, aksen, k)
		r.position = Vector3(0.0, 0.27, sz)
		(k["roda"] as Array[Node3D]).append(r)
	tambah_lampu_depan(node, Vector3(0.0, 0.86, 0.62), Vector3(0.14, 0.09, 0.04), mat_depan)

	var peng := Node3D.new()
	peng.position = Vector3(0.0, 0.90, -0.15)
	node.add_child(peng)
	var mat_org := StandardMaterial3D.new()
	mat_org.albedo_color = Color(JAKET_PENGENDARA[idx % JAKET_PENGENDARA.size()])
	mat_org.roughness = 0.78
	var mat_helm := StandardMaterial3D.new()
	mat_helm.albedo_color = Color("cfd8dc")
	mat_helm.roughness = 0.25
	mat_helm.metallic = 0.35
	for pair in [["Badan", mat_org], ["Kepala", mat_helm]]:
		var m: Mesh = mesh_npc.get(pair[0])
		if m != null:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			mi.material_override = pair[1]
			mi.position = Vector3(0.0, -0.95, 0.0)
			mi.rotation.x = 0.20
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 78.0
			mi.visibility_range_end_margin = 6.0
			peng.add_child(mi)
	return k

func _process(dt: float) -> void:
	if peta_osm == null:
		return
	var fokus := peta_osm.posisi_fokus() as Vector3
	if DETAIL.INTI.has_point(Vector2(fokus.x, fokus.z)):
		if visible:
			visible = false
		info_mesin_cache["aktif"] = false
		return
	if not visible:
		visible = true
	jam += dt
	segarkan_daftar_segmen()
	perbarui_warga(fokus, dt)
	perbarui_lalu_lintas(fokus, dt)

func segarkan_daftar_segmen() -> void:
	var keys: Array = peta_osm.chunk_aktif.keys()
	keys.sort()
	var tanda := ",".join(keys)
	if tanda == tanda_chunk_terakhir:
		return
	tanda_chunk_terakhir = tanda
	seg_jalan_kaki.clear()
	seg_kendaraan.clear()
	var zona_inti_warga := DETAIL.INTI.grow(4.0)
	var zona_inti_kend := DETAIL.INTI.grow(15.0)
	for k_raw in keys:
		var raw: Dictionary = peta_osm.chunks_data.get(k_raw, {})
		for seg in raw.get("jalan", []):
			var a := Vector3(float(seg.a[0]), 0.0, float(seg.a[1]))
			var b := Vector3(float(seg.b[0]), 0.0, float(seg.b[1]))
			var panjang := a.distance_to(b)
			if panjang < 9.0:
				continue
			var a2 := Vector2(a.x, a.z)
			var b2 := Vector2(b.x, b.z)
			var mid2 := (a2 + b2) * 0.5
			var lebar := float(seg.get("lebar", 6.0))
			var kelas := str(seg.get("kelas", ""))
			var jalan_kend := kelas not in ["footway", "steps", "path", "pedestrian", "cycleway"]
			if (bool(seg.get("trotoar", false)) or not jalan_kend) and not zona_inti_warga.has_point(a2) and not zona_inti_warga.has_point(b2) and not zona_inti_warga.has_point(mid2):
				seg_jalan_kaki.append({"a": a, "b": b, "mid": (a + b) * 0.5, "panjang": panjang, "lebar": lebar})
			if jalan_kend and lebar >= 6.0 and panjang >= 18.0 and not zona_inti_kend.has_point(a2) and not zona_inti_kend.has_point(b2) and not zona_inti_kend.has_point(mid2):
				seg_kendaraan.append({"a": a, "b": b, "mid": (a + b) * 0.5, "panjang": panjang, "lebar": lebar})

func perbarui_warga(fokus: Vector3, dt: float) -> void:
	var hujan_nyala := cuaca == null or bool(cuaca.get("aktif_hujan"))
	var daftar_kendarai := get_tree().get_nodes_in_group("kendaraan_kendarai")

	for i in JUMLAH_WARGA:
		var st := slot_warga[i]
		st["kaget"] = maxf(0.0, float(st["kaget"]) - dt)
		var perlu_cari := not bool(st["aktif"])
		if not perlu_cari:
			var pos_lama: Vector3 = st["pos"]
			if pos_lama.distance_squared_to(fokus) > 68.0 * 68.0:
				perlu_cari = true
		if perlu_cari:
			if not tempatkan_warga(i, fokus):
				st["aktif"] = false
				sembunyikan_warga(i)
				continue

		var panjang := maxf(1.0, float(st["panjang"]))
		var jeda := float(st["jeda"])
		var ayun := 0.0
		var dur_obrol := -1.0
		if jeda > 0.0:
			jeda -= dt
			st["jeda"] = maxf(0.0, jeda)
			st["durasi_obrol"] = float(st["durasi_obrol"]) + dt
			dur_obrol = float(st["durasi_obrol"])
		else:
			var t := float(st["t"]) + float(st["arah"]) * (float(st["laju"]) / panjang) * dt
			if t <= 0.04:
				t = 0.04
				st["arah"] = 1.0
				st["jeda"] = 1.2 + fmod(i * 0.67 + jam, 1.8)
				st["durasi_obrol"] = 0.0
			elif t >= 0.96:
				t = 0.96
				st["arah"] = -1.0
				st["jeda"] = 1.2 + fmod(i * 0.53 + jam, 1.8)
				st["durasi_obrol"] = 0.0
			else:
				ayun = sin(jam * TAU * 1.8 + i * 0.7)
			st["t"] = t

		var a: Vector3 = st["a"]
		var b: Vector3 = st["b"]
		var p := a.lerp(b, float(st["t"]))
		st["pos"] = p
		var dir := (b - a) * float(st["arah"])
		var target_yaw := atan2(dir.x, dir.z)
		st["yaw"] = lerp_angle(float(st["yaw"]), target_yaw, minf(dt * 8.0, 1.0))

		if is_instance_valid(kurir) and not bool(kurir.get("sedang_mengemudi")):
			if kurir.velocity.length() > 3.0 and kurir.global_position.distance_squared_to(p) < 4.84:
				st["kaget"] = 1.6
		for v_item in daftar_kendarai:
			var v_node := v_item as Node3D
			if v_node != null and v_node.global_position.distance_squared_to(p) < 5.76:
				st["kaget"] = 1.6
				break

		pose_warga_osm(i, p, float(st["yaw"]), ayun, dur_obrol, float(st["kaget"]), float(st["tinggi"]), hujan_nyala)

func tempatkan_warga(idx: int, fokus: Vector3) -> bool:
	if seg_jalan_kaki.is_empty():
		return false
	var dipakai := {}
	for j in JUMLAH_WARGA:
		if j != idx and bool(slot_warga[j]["aktif"]):
			var sid := int(slot_warga[j]["seg_id"])
			dipakai[sid] = int(dipakai.get(sid, 0)) + 1

	var kandidat: Array[int] = []
	for s_idx in seg_jalan_kaki.size():
		var seg := seg_jalan_kaki[s_idx]
		var d2 := (seg["mid"] as Vector3).distance_squared_to(fokus)
		if d2 >= 144.0 and d2 <= 3364.0:
			kandidat.append(s_idx)
	if kandidat.is_empty():
		for s_idx in seg_jalan_kaki.size():
			var d2 := (seg_jalan_kaki[s_idx]["mid"] as Vector3).distance_squared_to(fokus)
			if d2 <= 4225.0:
				kandidat.append(s_idx)
	if kandidat.is_empty():
		return false

	var terbaik := kandidat[(idx * 7 + floori(jam)) % kandidat.size()]
	var skor_min := 999
	for offset in mini(kandidat.size(), 12):
		var cid := kandidat[(idx * 5 + offset) % kandidat.size()]
		var c := int(dipakai.get(cid, 0))
		if c < skor_min:
			skor_min = c
			terbaik = cid
			if c == 0:
				break

	var seg := seg_jalan_kaki[terbaik]
	var a0: Vector3 = seg["a"]
	var b0: Vector3 = seg["b"]
	var u := a0.direction_to(b0)
	var kanan := Vector3(-u.z, 0.0, u.x)
	var sisi := 1.0 if idx % 2 == 0 else -1.0
	var geser := kanan * sisi * (float(seg["lebar"]) * 0.5 + 0.65)
	var st := slot_warga[idx]
	st["aktif"] = true
	st["seg_id"] = terbaik
	st["a"] = a0 + geser
	st["b"] = b0 + geser
	st["panjang"] = float(seg["panjang"])
	var t_awal := clampf(0.18 + 0.13 * float(idx % 5), 0.15, 0.85)
	st["t"] = t_awal
	st["pos"] = (st["a"] as Vector3).lerp(st["b"] as Vector3, t_awal)
	var dir := ((st["b"] as Vector3) - (st["a"] as Vector3)) * float(st["arah"])
	st["yaw"] = atan2(dir.x, dir.z)
	st["jeda"] = 0.0
	return true

func sembunyikan_warga(i: int) -> void:
	var nol := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -50.0, 0.0))
	mm_jaket.set_instance_transform(i, nol)
	mm_kepala.set_instance_transform(i, nol)
	mm_lengan.set_instance_transform(i * 2, nol)
	mm_lengan.set_instance_transform(i * 2 + 1, nol)
	mm_kaki.set_instance_transform(i * 2, nol)
	mm_kaki.set_instance_transform(i * 2 + 1, nol)
	if i < JUMLAH_PAYUNG:
		mm_payung.set_instance_transform(i, nol)

func pose_warga_osm(i: int, p: Vector3, yaw: float, ayun: float, dur_obrol: float, kaget: float, tinggi: float, hujan: bool) -> void:
	var basis := Basis(Vector3.UP, yaw)
	var skala := tinggi / 1.69
	var lebar := 0.94 + 0.04 * (i % 4)
	var f := Transform3D(basis.scaled_local(Vector3(lebar, skala, lebar)), p)
	var bob := absf(ayun) * 0.032
	mm_jaket.set_instance_transform(i, f.translated_local(Vector3(0.0, bob, 0.0)))
	var angguk := 0.010 * sin(jam * 2.2 + i)
	mm_kepala.set_instance_transform(i, f.translated_local(Vector3(0.0, bob + angguk, 0.0)))
	var punya_payung := i < JUMLAH_PAYUNG and hujan
	for j in 2:
		var sisi := -1.0 if j == 0 else 1.0
		var langkah := ayun * sisi
		var bahu := Vector3(sisi * 0.215, 1.36 + bob, 0.0)
		var gestur := langkah * -0.40
		if kaget > 0.0:
			gestur = -2.2 + sin(jam * 14.0 + j) * 0.25
		elif dur_obrol >= 0.0 and j == 1:
			gestur = -0.50 - 0.22 * sin(dur_obrol * 5.6 + i)
		if punya_payung and j == 1:
			gestur = -0.78
			var tangan := f * (bahu + Basis(Vector3.RIGHT, gestur) * Vector3(0.0, -0.39, 0.0))
			mm_payung.set_instance_transform(i, Transform3D(basis.scaled_local(Vector3(1.0, skala, 1.0)), tangan))
		mm_lengan.set_instance_transform(i * 2 + j, f * Transform3D(Basis(Vector3.RIGHT, gestur), bahu))
		var pinggul := Vector3(sisi * 0.095, 0.86 + bob, 0.0)
		mm_kaki.set_instance_transform(i * 2 + j, f * Transform3D(Basis(Vector3.RIGHT, langkah * 0.35), pinggul))
	if i < JUMLAH_PAYUNG and not punya_payung:
		mm_payung.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -50.0, 0.0)))

func perbarui_lalu_lintas(fokus: Vector3, dt: float) -> void:
	var daftar_kendarai := get_tree().get_nodes_in_group("kendaraan_kendarai")
	var mesin_terbaik_d2 := 22.0 * 22.0
	var mesin_terbaik: Dictionary = {"aktif": false, "pos": Vector3.ZERO, "laju": 0.0, "motor": false}

	for idx in kendaraan_osm.size():
		var k := kendaraan_osm[idx]
		var node: Node3D = k["node"]
		var perlu_spawn := not bool(k["aktif"])
		if not perlu_spawn:
			var pos_k: Vector3 = k["pos"]
			if pos_k.distance_squared_to(fokus) > 95.0 * 95.0:
				perlu_spawn = true
		if perlu_spawn:
			if not tempatkan_kendaraan(idx, fokus):
				k["aktif"] = false
				node.visible = false
				continue

		var panjang := maxf(1.0, float(k["panjang"]))
		var jarak := float(k["jarak"])
		if jarak >= panjang - 0.5:
			if not lanjutkan_segmen_kendaraan(idx, fokus):
				if not tempatkan_kendaraan(idx, fokus):
					k["aktif"] = false
					node.visible = false
					continue

		var a: Vector3 = k["a"]
		var b: Vector3 = k["b"]
		var u := a.direction_to(b)
		var kanan := Vector3(-u.z, 0.0, u.x)
		# Lajur kiri sesuai aturan lalu lintas Indonesia.
		var offset_lajur := kanan * -(float(k["lebar"]) * 0.24)
		var pos_sekarang := a + u * float(k["jarak"]) + offset_lajur

		var halangan := cek_halangan_depan(k, pos_sekarang, u, daftar_kendarai, idx)
		var target_laju := 0.0 if halangan else float(k["laju_target"])
		var aksel := 8.5 if halangan else 3.2
		var laju := move_toward(float(k["laju"]), target_laju, aksel * dt)
		k["laju"] = laju
		k["mengerem"] = halangan and laju < float(k["laju_target"]) * 0.85

		var mat_rem := k["mat_rem"] as StandardMaterial3D
		if mat_rem != null:
			mat_rem.emission_energy_multiplier = 3.2 if bool(k["mengerem"]) else 0.9

		jarak = float(k["jarak"]) + laju * dt
		k["jarak"] = jarak
		var pos := a + u * minf(jarak, float(k["panjang"])) + offset_lajur
		k["pos"] = pos
		var yaw := atan2(u.x, u.z)
		k["yaw"] = lerp_angle(float(k["yaw"]), yaw, minf(dt * 6.5, 1.0))

		node.visible = true
		node.global_position = pos
		node.rotation = Vector3(0.0, float(k["yaw"]), 0.0)
		var putar_roda := laju * dt / float(k["radius_roda"])
		for r: Node3D in k["roda"]:
			r.rotate_x(putar_roda)

		var d2 := pos.distance_squared_to(fokus)
		if d2 < mesin_terbaik_d2:
			mesin_terbaik_d2 = d2
			mesin_terbaik = {"aktif": true, "pos": pos + Vector3.UP * 0.65, "laju": laju, "motor": bool(k["motor"])}

	info_mesin_cache = mesin_terbaik

func tempatkan_kendaraan(idx: int, fokus: Vector3) -> bool:
	if seg_kendaraan.is_empty():
		return false
	var kandidat: Array[int] = []
	for s_idx in seg_kendaraan.size():
		var d2 := (seg_kendaraan[s_idx]["mid"] as Vector3).distance_squared_to(fokus)
		if d2 >= 625.0 and d2 <= 7225.0:
			kandidat.append(s_idx)
	if kandidat.is_empty():
		for s_idx in seg_kendaraan.size():
			var d2 := (seg_kendaraan[s_idx]["mid"] as Vector3).distance_squared_to(fokus)
			if d2 <= 8100.0:
				kandidat.append(s_idx)
	if kandidat.is_empty():
		return false

	var pilih := kandidat[(idx * 11 + floori(jam * 0.5)) % kandidat.size()]
	var seg := seg_kendaraan[pilih]
	var balik := (idx + floori(jam)) % 2 == 1
	var a: Vector3 = seg["b"] if balik else seg["a"]
	var b: Vector3 = seg["a"] if balik else seg["b"]
	var k := kendaraan_osm[idx]
	k["aktif"] = true
	k["seg_idx"] = pilih
	k["a"] = a
	k["b"] = b
	k["panjang"] = float(seg["panjang"])
	k["lebar"] = float(seg["lebar"])
	k["jarak"] = minf(float(seg["panjang"]) * 0.35, 3.0 + idx * 2.5)
	k["laju"] = float(k["laju_target"]) * 0.6
	var u := a.direction_to(b)
	var kanan := Vector3(-u.z, 0.0, u.x)
	k["pos"] = a + u * float(k["jarak"]) - kanan * (float(seg["lebar"]) * 0.24)
	k["yaw"] = atan2(u.x, u.z)
	return true

func lanjutkan_segmen_kendaraan(idx: int, fokus: Vector3) -> bool:
	var k := kendaraan_osm[idx]
	var ujung: Vector3 = k["b"]
	if ujung.distance_squared_to(fokus) > 90.0 * 90.0:
		return false
	var arah_lalu := (k["a"] as Vector3).direction_to(ujung)
	var terbaik := -1
	var balik_terbaik := false
	var skor_terbaik := -INF
	for s_idx in seg_kendaraan.size():
		if s_idx == int(k["seg_idx"]):
			continue
		var seg := seg_kendaraan[s_idx]
		for balik in [false, true]:
			var s_a: Vector3 = seg["b"] if balik else seg["a"]
			var s_b: Vector3 = seg["a"] if balik else seg["b"]
			var d_sambung := ujung.distance_to(s_a)
			if d_sambung > 6.5:
				continue
			var dot := arah_lalu.dot(s_a.direction_to(s_b))
			if dot < -0.25:
				continue
			var skor := dot * 10.0 - d_sambung
			if skor > skor_terbaik:
				skor_terbaik = skor
				terbaik = s_idx
				balik_terbaik = balik
	if terbaik < 0:
		return false
	var seg_baru := seg_kendaraan[terbaik]
	var a_baru: Vector3 = seg_baru["b"] if balik_terbaik else seg_baru["a"]
	var b_baru: Vector3 = seg_baru["a"] if balik_terbaik else seg_baru["b"]
	k["seg_idx"] = terbaik
	k["a"] = a_baru
	k["b"] = b_baru
	k["panjang"] = float(seg_baru["panjang"])
	k["lebar"] = float(seg_baru["lebar"])
	k["jarak"] = 0.2
	return true

func cek_halangan_depan(k: Dictionary, pos: Vector3, u: Vector3, daftar_kendarai: Array, idx_sendiri: int) -> bool:
	var panjang_stop := float(k["setengah_panjang"]) + 7.2
	var batas_samping := float(k["setengah_lebar"]) + 1.35
	if is_instance_valid(kurir) and not bool(kurir.get("sedang_mengemudi")):
		var d := kurir.global_position - pos
		var depan := d.x * u.x + d.z * u.z
		var samping := absf(d.x * (-u.z) + d.z * u.x)
		if depan > 0.0 and depan < panjang_stop and samping < batas_samping:
			return true
	for v_item in daftar_kendarai:
		var v := v_item as Node3D
		if v == null:
			continue
		var d := v.global_position - pos
		var depan := d.x * u.x + d.z * u.z
		var samping := absf(d.x * (-u.z) + d.z * u.x)
		if depan > 0.0 and depan < panjang_stop + 1.5 and samping < batas_samping + 0.5:
			return true
	for j in kendaraan_osm.size():
		if j == idx_sendiri or not bool(kendaraan_osm[j]["aktif"]):
			continue
		var d := (kendaraan_osm[j]["pos"] as Vector3) - pos
		var depan := d.x * u.x + d.z * u.z
		var samping := absf(d.x * (-u.z) + d.z * u.x)
		if depan > 0.0 and depan < panjang_stop + 1.2 and samping < batas_samping:
			return true
	return false

func posisi_obrolan_terdekat(posisi: Vector3) -> Vector3:
	if not visible:
		return Vector3.ZERO
	var terbaik := Vector3.ZERO
	var d2_terbaik := 100.0
	for st in slot_warga:
		if not bool(st["aktif"]):
			continue
		var p: Vector3 = st["pos"]
		var d2 := p.distance_squared_to(posisi)
		if d2 < d2_terbaik:
			d2_terbaik = d2
			terbaik = p + Vector3.UP * 1.5
	return terbaik

func info_mesin_terdekat(_posisi: Vector3) -> Dictionary:
	return info_mesin_cache

func jumlah_warga_aktif() -> int:
	var n := 0
	for st in slot_warga:
		if bool(st["aktif"]):
			n += 1
	return n

func jumlah_kendaraan_aktif() -> int:
	var n := 0
	for k in kendaraan_osm:
		if bool(k["aktif"]):
			n += 1
	return n
