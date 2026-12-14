extends SceneTree
## Uji jalan dari kapsul pemain, batas peta, dan rute pejalan kaki statis.
const DT := 1.0 / 60.0
const JALUR := [
	Vector2(0, -13), Vector2(0, -19.5), Vector2(10, -19.5), Vector2(18, -18),
	Vector2(18, 0), Vector2(18, 17.3), Vector2(8, 17.3), Vector2(0, 17.5),
	Vector2(0, 13), Vector2(-0.32, 11.2),
]
const DORONG := [
	[Vector3(-4, 0.05, -20), Vector2(-1, 0), 0, -7.0, false, "pagar barat simpang"],
	[Vector3(23, 0.05, -20), Vector2(1, 0), 0, 26.0, true, "barikade timur simpang"],
	[Vector3(5, 0.1, -25.5), Vector2(0, -1), 2, -26.9, false, "batas utara simpang"],
	[Vector3(18, 0.05, 26), Vector2(0, 1), 2, 30.0, true, "pagar selatan Braga"],
	[Vector3(-3, 0.05, 17.5), Vector2(-1, 0), 0, -6.0, false, "barikade pelataran"],
	[Vector3(2, 0.05, 17.5), Vector2(0, 1), 2, 20.0, true, "menara belakang gerbang"],
	[Vector3(8, 0.05, 17.5), Vector2(0, 1), 2, 19.5, true, "blok selatan gang kedua"],
	[Vector3(13, 0.1, 5), Vector2(-1, 0), 0, 12.0, false, "blok antara"],
	[Vector3(23, 0.1, 5), Vector2(1, 0), 0, 24.0, true, "blok timur"],
	[Vector3(-5, 0.05, -18), Vector2(0, 1), 2, -15.0, true, "tepi selatan simpang"],
]
var kurir: CharacterBody3D
var langkah := 0
var target := 0
var indeks_dorong := 0
var tick_dorong := 0
var gagal := 0
var y_min := 999.0

func _initialize() -> void:
	change_scene_to_file.call_deferred("res://Braga.tscn")

func _physics_process(_delta: float) -> bool:
	if kurir == null:
		kurir = root.find_child("Kurir", true, false)
		if kurir != null:
			kurir.set_physics_process(false)
		return false
	if target < JALUR.size():
		var asal := Vector2(kurir.position.x, kurir.position.z)
		var arah := asal.direction_to(JALUR[target])
		gerak(arah, 4.2)
		y_min = minf(y_min, kurir.position.y)
		langkah += 1
		if asal.distance_to(JALUR[target]) < 0.6:
			target += 1
			if target == JALUR.size():
				print("PUTARAN %.2f s, posisi y min %.3f m" % [langkah * DT, y_min])
		if langkah > 60 * 42 or y_min < -0.15:
			push_error("Putaran tersangkut atau jatuh pada titik %d, posisi %s" % [target, kurir.position])
			quit(1)
		return false
	if indeks_dorong == DORONG.size():
		print("Dorong semua batas, gagal=", gagal)
		quit(gagal)
		return false
	var uji: Array = DORONG[indeks_dorong]
	if tick_dorong == 0:
		kurir.position = uji[0]
		kurir.velocity = Vector3.ZERO
	gerak(uji[1], 2.9)
	tick_dorong += 1
	if tick_dorong == 180:
		var nilai: float = kurir.position[uji[2]]
		var ok: bool = nilai < uji[3] if uji[4] else nilai > uji[3]
		print("BATAS %-28s %6.2f %s" % [uji[5], nilai, "OK" if ok else "GAGAL"])
		gagal += int(not ok)
		indeks_dorong += 1
		tick_dorong = 0
	return false

func gerak(arah: Vector2, laju: float) -> void:
	kurir.velocity = Vector3(arah.x * laju, kurir.velocity.y - 12.0 * DT, arah.y * laju)
	kurir.move_and_slide()
