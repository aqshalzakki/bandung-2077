extends SceneTree

var gagal := 0

func _initialize() -> void:
	call_deferred("uji")

func cek(ok: bool, pesan: String) -> void:
	print(("OK " if ok else "GAGAL ") + pesan)
	gagal += int(not ok)

func hitung_lod(node: Node) -> int:
	var maks_lod := 0
	if node is MeshInstance3D:
		var m := (node as MeshInstance3D).mesh
		if m is ArrayMesh:
			var am := m as ArrayMesh
			for s in am.get_surface_count():
				var surf := RenderingServer.mesh_get_surface(am.get_rid(), s)
				var lods = surf.get("lods", [])
				maks_lod = maxi(maks_lod, lods.size())
	for c in node.get_children():
		maks_lod = maxi(maks_lod, hitung_lod(c))
	return maks_lod

func uji() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame

	# 1. Verifikasi FastNoiseLite GenanganNoise.tres
	var gen := load("res://material/GenanganNoise.tres")
	cek(gen is NoiseTexture2D, "GenanganNoise.tres bertipe NoiseTexture2D")
	if gen is NoiseTexture2D:
		var nt := gen as NoiseTexture2D
		cek(nt.noise is FastNoiseLite, "GenanganNoise memakai FastNoiseLite")
		cek(nt.seamless and nt.width == 512 and nt.height == 512, "GenanganNoise seamless 512x512")

	# 2. Verifikasi Aspal.tres mengikat peta_genangan
	var aspal := load("res://material/Aspal.tres") as ShaderMaterial
	cek(aspal != null, "Aspal.tres termuat")
	if aspal != null:
		var pg = aspal.get_shader_parameter("peta_genangan")
		cek(pg is NoiseTexture2D, "Aspal.tres shader_parameter/peta_genangan = NoiseTexture2D")

	# 3. Verifikasi Kualitas.mesh_lod_threshold per preset
	var kualitas := current_scene.get_node_or_null("Kualitas")
	cek(kualitas != null, "Node Kualitas ditemukan")
	if kualitas != null:
		var vp := current_scene.get_viewport()
		kualitas.call("terapkan", 0)
		cek(is_equal_approx(vp.mesh_lod_threshold, 2.5), "Preset Rendah mesh_lod_threshold = 2.5")
		kualitas.call("terapkan", 1)
		cek(is_equal_approx(vp.mesh_lod_threshold, 1.5), "Preset Sedang mesh_lod_threshold = 1.5")
		kualitas.call("terapkan", 2)
		cek(is_equal_approx(vp.mesh_lod_threshold, 1.0), "Preset Tinggi mesh_lod_threshold = 1.0")
		kualitas.call("terapkan", 1)

	# 4. Verifikasi meshoptimizer LOD pada model .glb aktif
	for path in ["res://assets/characters/heroine_game.glb", "res://assets/vehicles/kendaraan_cyber.glb"]:
		var ps := load(path) as PackedScene
		var inst := ps.instantiate() if ps != null else null
		var lods := hitung_lod(inst) if inst != null else 0
		print("LOD ", path, " maks_lod=", lods)
		cek(lods > 0, "Model %s mempunyai LOD meshoptimizer (%d)" % [path, lods])
		if inst != null:
			inst.free()

	print("HASIL gagal=", gagal)
	quit(mini(gagal, 1))
