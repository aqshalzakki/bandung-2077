extends SceneTree
const SEMUA := [
	"WISMA KENCANA", "GEDUNG SINAR", "HOTEL PARAHYANGAN 77", "TOKO DE ZON", "BIOSKOP RIALTO",
	"BANK DAGANG", "APOTEK SANTOSA", "GEDUNG MERAPI", "RUMAH DANSA", "KANTOR POS 77", "PASAR SENI",
]
const KOLOM := 13
const BARIS := 447
const JARAK_Z := 0.10
const JARAK_X := 0.095
var hasil := 0
var baru := false
var kurir: CharacterBody3D

func _initialize() -> void:
	baru = "--p6" in OS.get_cmdline_user_args()
	change_scene_to_file.call_deferred("res://Braga.tscn")

func _physics_process(_delta: float) -> bool:
	if kurir == null:
		kurir = root.find_child("Kurir", true, false)
		return false
	var braga := current_scene.get_node("Peta/ChunkJalanBraga")
	var etalase := 0
	var hidup := 0
	var gedung: Dictionary = {}
	for node in braga.get_children():
		var sumber: Script = node.get_script()
		if sumber == null or sumber.resource_path != "res://komponen/gedung_art_deco.gd":
			continue
		gedung[node.nama] = node.hidup
		for anak in node.get_children():
			var skrip: Script = anak.get_script()
			if skrip == null or skrip.resource_path != "res://komponen/etalase.gd":
				continue
			etalase += 1
			hidup += int(anak.hidup)
	print("P6 %s gedung, %d/%d etalase hidup %s" % [gedung.size(), hidup, etalase, gedung])
	if baru:
		for nama in SEMUA:
			if not bool(gedung.get(nama, false)):
				push_error("Gedung belum hidup: " + nama)
				hasil += 1
		if hidup != etalase or etalase != 23:
			push_error("Cakupan etalase aktual berbeda dari 23 etalase hidup.")
			hasil += 1
	var collider := PhysicsShapeQueryParameters3D.new()
	var kap := CapsuleShape3D.new()
	kap.radius = 0.42
	kap.height = 1.54
	collider.shape = kap
	collider.exclude = [kurir.get_rid()]
	collider.collision_mask = 1
	jalur("barat", 12.43, collider)
	jalur("timur", 22.43, collider)
	quit(hasil)
	return false

func jalur(nama: String, batas_x: float, tabel: PhysicsShapeQueryParameters3D) -> void:
	var world := root.world_3d.direct_space_state
	var kosong := PackedByteArray()
	kosong.resize(KOLOM * BARIS)
	var antrean: Array[Vector2i] = []
	var semua_mati: Array[float] = []
	for baris in BARIS:
		var z := -14.8 + baris * JARAK_Z
		var bebas := 0
		for kolom in KOLOM:
			var x := batas_x + kolom * JARAK_X
			tabel.transform.origin = Vector3(x, 0.08 + 0.77 + 0.007, z)
			if world.intersect_shape(tabel, 1).is_empty():
				kosong[baris * KOLOM + kolom] = 1 if baris else 2
				bebas += 1
				if baris == 0:
					antrean.append(Vector2i(kolom, 0))
		if bebas == 0:
			semua_mati.append(z)
	var indeks := 0
	var jauh := 0
	var delta := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	while indeks < antrean.size():
		var p := antrean[indeks]
		indeks += 1
		jauh = maxi(p.y, jauh)
		for dir: Vector2i in delta:
			var q := p + dir
			if q.x < 0 or q.x >= KOLOM or q.y < 0 or q.y >= BARIS:
				continue
			var i := q.y * KOLOM + q.x
			if kosong[i] == 1:
				kosong[i] = 2
				antrean.append(q)
	print("P6 trotoar %s panjang terhubung %.2f/%.2f m; baris buntu z=%s" % [
		nama, jauh * JARAK_Z, (BARIS - 1) * JARAK_Z, semua_mati,
	])
