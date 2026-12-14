extends SceneTree
var pejalan: Node
var bentuk := PhysicsShapeQueryParameters3D.new()
var posisi_awal: PackedVector3Array
var posisi_lalu: PackedVector3Array
var waktu_diam := PackedFloat32Array()
var sudah_berhenti := PackedByteArray()
var jarak := PackedFloat32Array()
var tick := 0
var bertemu := 0
var paling_banyak := 0
var keluar_jalur := 0
var tabrakan := 0
var collision_dilaporkan := false
var variasi := false

func _initialize() -> void:
	scene_changed.connect(siap)
	change_scene_to_file.call_deferred("res://Braga.tscn")

func siap() -> void:
	pejalan = current_scene.find_child("PejalanBraga", true, false)
	if pejalan == null:
		push_error("PejalanBraga tidak ada di scene utama.")
		quit(1)
		return
	posisi_awal = pejalan.get("posisi_pejalan")
	var n := posisi_awal.size()
	if n < 8 or n > 12:
		push_error("Jumlah pejalan kaki %d di luar rentang 8–12." % n)
		quit(1)
		return
	posisi_lalu = posisi_awal.duplicate()
	waktu_diam.resize(n)
	sudah_berhenti.resize(n)
	jarak.resize(n)

	var kapsul := CapsuleShape3D.new()
	kapsul.radius = 0.22
	kapsul.height = 1.30
	bentuk.shape = kapsul
	var jaket := pejalan.get_node("Warga/Jaket") as MultiMeshInstance3D
	var payung := pejalan.get_node("Warga/Payung") as MultiMeshInstance3D
	if jaket == null or payung == null:
		push_error("Batch warga tidak lengkap.")
		quit(1)
		return
	var warna := {}
	var tinggi := {}
	var data: Dictionary = pejalan.get_script().get_script_constant_map()
	for pilihan in data.get("WARNA_JAKET", []):
		warna[pilihan] = true
	for ukuran in data.get("TINGGI", []):
		tinggi[ukuran] = true
	var jumlah_payung := payung.multimesh.instance_count
	variasi = warna.size() >= 4 and tinggi.size() >= 4 and jumlah_payung > 0 and jumlah_payung < n
	print("P2 variasi warna=%d tinggi=%d payung=%d" % [warna.size(), tinggi.size(), jumlah_payung])

func _physics_process(_delta: float) -> bool:
	if pejalan == null:
		return false
	tick += 1
	if tick % 12 != 0:
		return false

	var posisi: PackedVector3Array = pejalan.get("posisi_pejalan")
	var obrolan: PackedVector3Array = pejalan.posisi_obrolan()
	var direct := root.world_3d.direct_space_state
	if not obrolan.is_empty():
		bertemu += 1
		paling_banyak = maxi(paling_banyak, obrolan.size())
	for i in posisi.size():
		var p := posisi[i]
		var dx := p.distance_to(posisi_lalu[i])
		jarak[i] += dx
		waktu_diam[i] = waktu_diam[i] + 0.2 if dx < 0.005 else 0.0
		if waktu_diam[i] >= 0.8:
			sudah_berhenti[i] = 1
		var barat := p.x >= 12.0 and p.x <= 14.0
		var timur := p.x >= 22.0 and p.x <= 24.0
		if (not barat and not timur) or p.z < -15.0 or p.z > 30.0:
			keluar_jalur += 1
		bentuk.transform.origin = p + Vector3.UP * 0.68
		var overlap := direct.intersect_shape(bentuk, 1)
		if not overlap.is_empty():
			tabrakan += 1
			if not collision_dilaporkan:
				print("Awal overlap pejalan ", i, " di ", p, " terhadap ", overlap[0].collider)
				collision_dilaporkan = true
	posisi_lalu = posisi.duplicate()
	if tick < 2880:
		return false
	print("P2 jumlah=%d jarak=%s berhenti=%s cuplikan_obrolan=%d puncak_pasangan=%d keluar_jalur=%d overlap=%d" % [
		posisi.size(), jarak, sudah_berhenti, bertemu, paling_banyak, keluar_jalur, tabrakan,
	])
	var berhasil := float(Array(jarak).min()) > 3.0 and sudah_berhenti.count(1) >= 2
	berhasil = berhasil and variasi and bertemu > 0 and keluar_jalur == 0 and tabrakan == 0
	quit(0 if berhasil else 1)
	return false



