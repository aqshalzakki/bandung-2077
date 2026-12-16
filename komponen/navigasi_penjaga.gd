extends RefCounted
## Graf waypoint koridor Braga. Sweep kapsul menyaring tiap sambungan; tidak
## memerlukan bake navmesh pada kota prosedural dan tidak mengubah collision.
static func rute(badan: CharacterBody3D, tujuan: Vector3) -> PackedVector3Array:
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
