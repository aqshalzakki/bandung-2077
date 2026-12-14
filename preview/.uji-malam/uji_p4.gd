extends SceneTree
var drone: Node3D
var kucing: Node3D
var drone_sebelum: Vector3
var kucing_sebelum: Vector3
var drone_jejak := 0.0
var kucing_jejak := 0.0
var dmin := Vector3.INF
var dmax := -Vector3.INF
var kmin := Vector3.INF
var kmax := -Vector3.INF
var gagal := 0
var tick := 0

func _initialize() -> void:
	scene_changed.connect(siap)
	change_scene_to_file.call_deferred("res://Braga.tscn")

func siap() -> void:
	var braga := current_scene.get_node("Peta/ChunkJalanBraga")
	var suasana := braga.find_child("SuasanaBraga", true, false)
	if suasana == null:
		push_error("SuasanaBraga belum ada.")
		quit(1)
		return
	drone = suasana.get_node_or_null("Drone") as Node3D
	kucing = suasana.get_node_or_null("Kucing") as Node3D
	var holo := suasana.get_node_or_null("Hologram") as Node3D
	cek(drone != null and kucing != null and holo != null, "drone, kucing, hologram")
	cek(suasana.find_children("*", "CollisionObject3D", true, false).is_empty(), "dekorasi tidak menghalangi jalur")
	if holo != null:
		cek(holo.find_children("*", "MeshInstance3D", true, false).size() > 0, "mesh hologram")
	if gagal > 0:
		quit(gagal)
		return
	drone_sebelum = drone.global_position
	kucing_sebelum = kucing.global_position
	var jalan: MeshInstance3D
	for node in braga.get_children():
		if node is MeshInstance3D and node.material_override == preload("res://material/Aspal.tres"):
			jalan = node
			break
	cek(jalan != null, "aspal Braga tetap menggunakan material Aspal bersama")
	if jalan != null:
		var nilai: Variant = jalan.get_instance_shader_parameter("pengali_riak_lokal")
		print("P4 nilai riak lokal dari renderer ", nilai)
		var mat := jalan.material_override as ShaderMaterial
		cek("pengali_riak_lokal : hint_range(0.0, 2.0) = 1.0;" in mat.shader.code, "default riak di luar Braga 1.0")
		var cuaca := current_scene.get_node("Cuaca")
		var hujan := cuaca.get_node("Hujan") as GPUParticles3D
		cek(bool(mat.get_shader_parameter("hujan_aktif")) and hujan.emitting, "hujan awal nyala")
		tekan_h(cuaca)
		cek(not bool(mat.get_shader_parameter("hujan_aktif")) and not hujan.emitting, "H mematikan riak dan hujan")
		tekan_h(cuaca)
		cek(bool(mat.get_shader_parameter("hujan_aktif")) and hujan.emitting, "H menyalakan kembali riak dan hujan")
	var etalase_kedip := 0
	for gedung in braga.get_children():
		for etalase in gedung.get_children():
			var sumber: Script = etalase.get_script()
			if sumber != null and sumber.resource_path == "res://komponen/etalase.gd" and etalase.neon_berkedip:
				etalase_kedip += 1
	cek(etalase_kedip >= 5, "%d etalase mengaktifkan neon berkedip" % etalase_kedip)
	var flicker := false
	for mesh: MeshInstance3D in braga.find_children("*", "MeshInstance3D", true, false):
		var mat := mesh.material_override as ShaderMaterial
		if mat != null and mat.shader.resource_path == "res://material/neon_kedip.gdshader":
			flicker = true
			break
	cek(flicker, "material kedip neon aktif pada mesh Braga")

func tekan_h(cuaca: Node) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_H
	key.pressed = true
	cuaca._unhandled_key_input(key)

func _process(_delta: float) -> bool:
	if drone == null or kucing == null:
		return false
	tick += 1
	var d := drone.global_position
	var k := kucing.global_position
	dmin = dmin.min(d)
	dmax = dmax.max(d)
	kmin = kmin.min(k)
	kmax = kmax.max(k)
	drone_jejak += drone_sebelum.distance_to(d)
	kucing_jejak += kucing_sebelum.distance_to(k)
	drone_sebelum = d
	kucing_sebelum = k
	if tick >= 900:
		print("P4 drone bergerak %.2f m; batas %s s.d. %s" % [drone_jejak, dmin, dmax])
		print("P4 kucing bergerak %.2f m; batas %s s.d. %s" % [kucing_jejak, kmin, kmax])
		cek(drone_jejak > 2.0 and dmin.y > 4.0 and dmin.x >= 14.0 and dmax.x <= 22.0, "patroli drone di atas Braga")
		cek(kucing_jejak > 1.0 and kmin.z >= 20.0 and kmax.z <= 22.5 and kmax.x < 14.0, "kucing pada trotoar Rialto")
		quit(gagal)
	return false

func cek(ok: bool, pesan: String) -> void:
	print("P4 %s %s" % ["OK" if ok else "GAGAL", pesan])
	gagal += int(not ok)

