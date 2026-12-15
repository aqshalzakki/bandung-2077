extends SceneTree

const FASAD := preload("res://peta/fasad_osm.gd")

func _initialize() -> void:
	call_deferred("uji")

func uji() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	var peta = current_scene.get_node("Peta/PetaOSM")
	peta.set_process(false)
	var gagal := 0
	var gedung := 0
	var visual := 0
	for k in peta.chunks_data:
		if not peta.chunk_aktif.has(k):
			await peta.muat_chunk(k)
		var chunk: Node3D = peta.chunk_aktif[k]
		var detail = chunk.get_node("DetailOSM")
		var jumlah: int = peta.chunks_data[k].get("gedung", []).size()
		gedung += jumlah
		visual += int(detail.jumlah_toko)
		if detail.jumlah_toko < jumlah:
			print("FASAD KURANG ", k, " muka=", detail.jumlah_toko, " gedung=", jumlah)
			gagal += 1
	var gaya := {}
	for id in peta.gaya_gedung:
		var nilai: int = peta.gaya_gedung[id]
		gaya[nilai] = int(gaya.get(nilai, 0)) + 1
	var kembar := hitung_kembar(peta.chunks_data, peta.gaya_gedung)
	gagal += kembar
	print("FASAD chunk=", peta.chunk_aktif.size(), " gedung=", gedung,
		" muka=", visual, " profil=", gaya, " tetangga kembar=", kembar, " gagal=", gagal)
	quit(gagal)

func hitung_kembar(chunks: Dictionary, gaya: Dictionary) -> int:
	var daftar: Array[Dictionary] = []
	for c in chunks.values():
		for b in c.get("gedung", []):
			var poly := PackedVector2Array()
			var batas := Rect2(Vector2(b.pts[0][0], b.pts[0][1]), Vector2.ZERO)
			for pt in b.pts:
				var t := Vector2(pt[0], pt[1])
				poly.append(t)
				batas = batas.expand(t)
			var id := Vector2(b.pusat[0], b.pusat[1])
			daftar.append({"poly": poly, "batas": batas, "gaya": gaya[id]})
	daftar.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.batas.position.x < b.batas.position.x)
	var jumlah := 0
	for i in daftar.size():
		var a := daftar[i]
		var batas: Rect2 = a.batas.grow(0.85)
		for j in range(i + 1, daftar.size()):
			var b := daftar[j]
			if b.batas.position.x > batas.end.x:
				break
			if a.gaya == b.gaya and batas.intersects(b.batas) and (FASAD.dekat(a.poly, b.poly) or FASAD.dekat(b.poly, a.poly)):
				jumlah += 1
	return jumlah
