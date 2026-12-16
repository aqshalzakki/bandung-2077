extends SceneTree

var gagal := 0

func _initialize() -> void:
	call_deferred("uji")

func cek(ok: bool, pesan: String) -> void:
	print(("OK " if ok else "GAGAL ") + pesan)
	gagal += int(not ok)

func uji() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame

	var mat := load("res://material/TrotoarBraga.tres") as StandardMaterial3D
	cek(mat != null, "TrotoarBraga.tres termuat sebagai StandardMaterial3D")
	if mat != null:
		for nama in ["albedo_texture", "normal_texture", "roughness_texture"]:
			var tex := mat.get(nama) as Texture2D
			cek(tex != null and tex.get_width() == 1024 and tex.get_height() == 1024,
				"TrotoarBraga.%s berukuran 1024x1024" % nama)
		cek(mat.uv1_triplanar and mat.uv1_world_triplanar, "TrotoarBraga memakai world triplanar")

	var chunk := current_scene.find_child("ChunkJalanBraga", true, false)
	cek(chunk != null, "ChunkJalanBraga ditemukan")
	if chunk != null:
		var jumlah := 0
		for c in chunk.get_children():
			if c is MeshInstance3D and (c as MeshInstance3D).material_override == mat:
				jumlah += 1
		cek(jumlah == 2, "Trotoar barat & timur Jalan Braga memakai TrotoarBraga.tres (%d)" % jumlah)

	print("HASIL gagal=", gagal)
	quit(mini(gagal, 1))
