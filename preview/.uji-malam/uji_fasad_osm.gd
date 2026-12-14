extends SceneTree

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
			peta.muat_chunk(k)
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
	print("FASAD chunk=", peta.chunk_aktif.size(), " gedung=", gedung,
		" muka=", visual, " profil=", gaya, " gagal=", gagal)
	quit(gagal)
