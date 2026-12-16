extends RefCounted
## Navigasi koridor Braga: utamakan Recast NavigationServer3D (NavigasiBraga)
## dengan validasi sweep kapsul terhadap rintangan/kendaraan dinamis, lalu
## fallback ke graf waypoint AStar3D lokal bila NavMesh belum siap atau di luar
## area koridor Braga.

static var sumber_terakhir := ""

static func _nav_siap(badan: CharacterBody3D) -> RID:
	if badan == null or not badan.is_inside_tree() or badan.get_world_3d() == null:
		return RID()
	var ada_siap := false
	for node in badan.get_tree().get_nodes_in_group("navigasi_braga"):
		if node.has_method("siap") and bool(node.call("siap")):
			ada_siap = true
			break
	if not ada_siap:
		return RID()
	var map_rid: RID = badan.get_world_3d().navigation_map
	if not map_rid.is_valid() or NavigationServer3D.map_get_iteration_id(map_rid) <= 0:
		return RID()
	return map_rid

static func rute(badan: CharacterBody3D, tujuan: Vector3) -> PackedVector3Array:
	var map_rid := _nav_siap(badan)
	if map_rid.is_valid():
		var jalur := NavigationServer3D.map_get_path(map_rid, badan.global_position, tujuan, true)
		if jalur.size() >= 2:
			var akhir := Vector2(jalur[jalur.size() - 1].x - tujuan.x, jalur[jalur.size() - 1].z - tujuan.z).length()
			if akhir <= 1.5:
				var seg := (jalur[1] - badan.global_position).slide(Vector3.UP)
				if seg.length() > 1.2:
					seg = seg.normalized() * 1.2
				var tf := badan.global_transform.translated(Vector3.UP * 0.025)
				if seg.length_squared() < 0.001 or not badan.test_move(tf, seg):
					sumber_terakhir = "recast"
					return jalur

	sumber_terakhir = "astar"
	var graf := AStar3D.new()
	var titik: Array[Vector3] = [badan.global_position, tujuan]
	for x in [15.3, 18.0, 20.1, 22.85]:
		for z in [-12.0, -6.0, -3.0, 2.0, 7.0, 12.0, 17.5, 20.0]:
			titik.append(Vector3(x, 0.10, z))
	for i in titik.size():
		graf.add_point(i, titik[i])
	for i in titik.size():
		for j in range(i + 1, titik.size()):
			if i > 1 and titik[i].distance_squared_to(titik[j]) > 40.0:
				continue
			var tf := Transform3D(Basis.IDENTITY, titik[i] + Vector3.UP * 0.025)
			if not badan.test_move(tf, titik[j] - titik[i]):
				graf.connect_points(i, j)
	return graf.get_point_path(0, 1)
