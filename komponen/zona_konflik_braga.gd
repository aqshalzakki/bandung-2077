extends Node3D
## Zona konflik uji Tahap 2 di koridor Jalan Braga (2 Penembak, 1 Rusher, 1 Drone).

signal skuad_bersih()

const MUSUH := preload("res://komponen/musuh_cyber.gd")
const LOOT_DUNIA := preload("res://komponen/loot_dunia.gd")

const FORMASI := [
	{"tipe": 0, "pos": Vector3(15.8, 0.05, -8.5)},
	{"tipe": 0, "pos": Vector3(20.2, 0.05, -4.5)},
	{"tipe": 1, "pos": Vector3(17.5, 0.05, -11.0)},
	{"tipe": 2, "pos": Vector3(18.0, 2.50, -6.5)},
]

var daftar_musuh: Array[Node3D] = []

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group("zona_konflik")
	call_deferred("munculkan_skuad")

func munculkan_skuad() -> void:
	for m in daftar_musuh:
		if is_instance_valid(m):
			m.queue_free()
	daftar_musuh.clear()
	for i in FORMASI.size():
		var f: Dictionary = FORMASI[i]
		var m := MUSUH.new()
		m.name = "MusuhBraga_%d" % i
		m.tipe = int(f["tipe"])
		add_child(m)
		m.global_position = f["pos"]
		m.tumbang.connect(_on_musuh_tumbang)
		daftar_musuh.append(m)

func jumlah_hidup() -> int:
	var n := 0
	for m in daftar_musuh:
		if is_instance_valid(m) and bool(m.get("hidup")):
			n += 1
	return n

func _on_musuh_tumbang(_musuh: Node3D, pos: Vector3, tipe_m: int) -> void:
	# Jatuhkan loot RPG ber-tier dari musuh yang tumbang
	var kurir := get_tree().current_scene.find_child("Kurir", true, false)
	var rpg: Node = kurir.get("data_rpg") as Node if kurir != null else null
	if rpg != null and rpg.has_method("gulung_loot_musuh"):
		var daftar_loot: Array = rpg.call("gulung_loot_musuh", tipe_m == 2)
		for i in daftar_loot.size():
			var l := LOOT_DUNIA.new()
			add_child(l)
			var sudut := float(i) * 2.4 + randf_range(-0.4, 0.4)
			l.inisialisasi(daftar_loot[i], pos, Vector3(cos(sudut), 0.0, sin(sudut)))
	if jumlah_hidup() == 0:
		skuad_bersih.emit()
		for h in get_tree().get_nodes_in_group("hud_cyber"):
			if h.has_method("tampilkan_dialog"):
				h.call("tampilkan_dialog", "FIXER BRAGA", "Skuad geng di Jalan Braga bersih! Ambil loot bercahaya lalu tekan Tab/I untuk cek Inventori.", Color("39E58C"), 3.8)
