extends SceneTree
const LOKASI := "Peta/ChunkJalanBraga/LaluLintasBraga"
const RUMAH_KURIR := Vector3(-0.32, 0.01, 11.2)
const LANGKAH_LOOP := 6600
var lalu_lintas: Node3D
var kurir: CharacterBody3D
var semua: Array[Node3D] = []
var bentuk: Array[PhysicsShapeQueryParameters3D] = []
var batas_min: Array[Vector3] = []
var batas_max: Array[Vector3] = []
var z_parkir: Array[int] = []
var tick := 0
var nomor := 0
var waktu := 0
var fase := 0
var berhenti_di := Vector3.ZERO
var simpangan := 0
var tabrakan := 0
var gagal := 0

func _initialize() -> void:
	scene_changed.connect(siap)
	change_scene_to_file.call_deferred("res://Braga.tscn")

func siap() -> void:
	lalu_lintas = current_scene.get_node_or_null(LOKASI)
	kurir = current_scene.get_node_or_null("Kurir")
	if lalu_lintas == null or kurir == null:
		push_error("LaluLintasBraga/Kurir belum terhubung ke scene utama.")
		quit(1)
		return
	kurir.set_physics_process(false)
	for nama in ["AngkotListrik", "MotorLintas"]:
		var kendaraan := lalu_lintas.get_node_or_null(nama) as Node3D
		if kendaraan == null:
			push_error("%s tidak dibuat oleh modul." % nama)
			quit(1)
			return
		semua.append(kendaraan)
		batas_min.append(Vector3.INF)
		batas_max.append(-Vector3.INF)
		z_parkir.append(0)
		var dimensi: Vector3 = kendaraan.get("ukuran")
		var kotak := BoxShape3D.new()
		kotak.size = dimensi - Vector3.ONE * 0.06
		var tanya := PhysicsShapeQueryParameters3D.new()
		tanya.shape = kotak
		tanya.collision_mask = 1
		var kecuali: Array[RID] = [kurir.get_rid()]
		if kendaraan is CollisionObject3D:
			kecuali.append(kendaraan.get_rid())
		tanya.exclude = kecuali
		bentuk.append(tanya)

func _physics_process(_delta: float) -> bool:
	if semua.size() != 2:
		return false
	tick += 1
	if tick <= 15:
		return false
	var dunia := root.world_3d.direct_space_state
	for i in semua.size():
		var kendaraan := semua[i]
		var p := kendaraan.global_position
		batas_min[i] = batas_min[i].min(p)
		batas_max[i] = batas_max[i].max(p)
		if p.x < 13.7 or p.x > 22.3 or p.z < -15 or p.z > 30.0:
			simpangan += 1
		if p.z >= 7.2 and p.z <= 9.6:
			z_parkir[i] += 1
		var query := bentuk[i]
		var dimensi: Vector3 = kendaraan.get("ukuran")
		query.transform = kendaraan.global_transform.translated(Vector3.UP * (dimensi.y * 0.5 + 0.08))
		var overlap := dunia.intersect_shape(query, 2)
		if not overlap.is_empty():
			if tabrakan == 0:
				print("P3 sentuh pertama ", kendaraan.name, " p=", p, " collider=", overlap[0].collider)
			tabrakan += 1
	if nomor < semua.size():
		uji_rem(semua[nomor])
	if tick < LANGKAH_LOOP:
		return false
	for i in semua.size():
		print("P3 %s batas %s s.d. %s, sampel lewat motor parkir %d" % [
			semua[i].name, batas_min[i], batas_max[i], z_parkir[i],
		])
		if z_parkir[i] == 0:
			gagal += 1
	print("P3 simpang keluar jalur=%d overlap margin statis=%d gagal=%d" % [simpangan, tabrakan, gagal])
	quit(0 if gagal == 0 and simpangan == 0 and tabrakan == 0 else 1)
	return false

func uji_rem(kendaraan: Node3D) -> void:
	var laju: float = kendaraan.get("laju")
	var jarak: float = kendaraan.get("jarak")
	waktu += 1
	match fase:
		0:
			if laju > 1.0:
				kurir.global_position = lalu_lintas.to_global(lalu_lintas.posisi_rute(jarak + 5.75))
				kurir.global_position.y = 0.01
				fase = 1
				waktu = 0
			elif waktu > 480:
				gagal += 1
				print("P3 gagal berangkat ", kendaraan.name, " laju=", laju)
				berikut()
		1:
			if laju <= 0.02 and waktu >= 12:
				var celah := kendaraan.global_position.distance_to(kurir.global_position)
				print("P3 %s berhenti pada %.1f s, jarak pusat ke kurir %.2f m" % [kendaraan.name, waktu / 60.0, celah])
				var dimensi: Vector3 = kendaraan.get("ukuran")
				if celah < dimensi.z * 0.5 + 0.40:
					gagal += 1
				berhenti_di = kendaraan.global_position
				fase = 2
				waktu = 0
			elif waktu > 420:
				gagal += 1
				print("P3 gagal mengerem ", kendaraan.name, " laju=", laju)
				berikut()
		2:
			if waktu >= 60:
				var selisih := berhenti_di.distance_to(kendaraan.global_position)
				print("P3 %s bergeser %.3f m selama 1 s tertahan" % [kendaraan.name, selisih])
				if selisih > 0.12:
					gagal += 1
				kurir.global_position = RUMAH_KURIR
				fase = 3
				waktu = 0
		3:
			if laju > 1.0:
				print("P3 %s jalan lagi pada %.1f s" % [kendaraan.name, waktu / 60.0])
				berikut()
			elif waktu > 420:
				gagal += 1
				print("P3 gagal jalan lagi ", kendaraan.name)
				berikut()

func berikut() -> void:
	kurir.global_position = RUMAH_KURIR
	nomor += 1
	waktu = 0
	fase = 0

