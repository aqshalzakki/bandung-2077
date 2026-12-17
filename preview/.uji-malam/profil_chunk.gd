extends SceneTree
# Profil GPU satu titik audit (default chunk 1,2): ukur ms GPU sambil menyembunyikan kelompok node / fitur environment.
# Pakai: --script res://preview/.uji-malam/profil_chunk.gd -- --chunk=1,2

var osm
var kamera: Camera3D
var vp: RID

func _initialize() -> void:
	call_deferred("uji")

func ukur(label: String) -> float:
	for i in 20:
		await RenderingServer.frame_post_draw
	var gpu := 0.0
	var cpu_render := 0.0
	var proses := 0.0
	var fisika := 0.0
	var n := 0
	var stamp := Time.get_ticks_usec()
	while Time.get_ticks_usec() - stamp < 1_500_000:
		await RenderingServer.frame_post_draw
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		cpu_render += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
		proses += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		fisika += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		n += 1
	var frame := (Time.get_ticks_usec() - stamp) / 1000.0 / n
	print("PROFIL %-28s frame=%.2f gpu=%.2f cpu_render=%.2f proses=%.2f fisika=%.2f draw=%d" % [label, frame, gpu / n, cpu_render / n,
		proses / n, fisika / n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	return frame

func uji() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	osm = current_scene.get_node("Peta/PetaOSM")
	var kurir: CharacterBody3D = current_scene.get_node("MC")
	kurir.set_physics_process(false)
	kamera = Camera3D.new()
	kamera.far = 450.0
	current_scene.add_child(kamera)
	kamera.make_current()
	vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var k := "1,2"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--chunk="):
			k = arg.trim_prefix("--chunk=")
	# Titik kamera sama dengan audit_osm.gd.
	var data: Dictionary = osm.chunks_data[k]
	var titik := Vector3.ZERO
	var arah := Vector3.FORWARD
	var skor := -1.0
	for seg in data.get("jalan", []):
		var a := Vector3(seg.a[0], 0, seg.a[1])
		var b := Vector3(seg.b[0], 0, seg.b[1])
		var p := a.lerp(b, 0.4)
		if Rect2(-20, -36, 64, 72).has_point(Vector2(p.x, p.z)):
			continue
		var nilai := a.distance_to(b) * 0.2 + float(seg.lebar) * 4.0
		if nilai > skor:
			skor = nilai
			titik = p
			arah = a.direction_to(b)
	kurir.global_position = titik + arah * 3.2
	kurir.rotation.y = atan2(-arah.x, -arah.z)
	kamera.global_position = titik + Vector3.UP * 2.35
	kamera.look_at(kamera.global_position + arah * 12.0 + Vector3.DOWN * 1.25)
	await create_timer(5.0).timeout
	if "--segitiga" in OS.get_cmdline_user_args():
		var per := {}
		for ck in osm.chunk_aktif:
			var dg: Node = osm.chunk_aktif[ck].get_node_or_null("DetailOSM/DetailGang")
			if dg == null:
				continue
			for mmi in dg.find_children("*", "MultiMeshInstance3D", true, false):
				var mm: MultiMesh = mmi.multimesh
				if mm == null or mm.mesh == null:
					continue
				var tri := 0
				for si in mm.mesh.get_surface_count():
					var arr := mm.mesh.surface_get_arrays(si)
					var idx = arr[Mesh.ARRAY_INDEX]
					tri += (idx.size() if idx != null and idx.size() > 0 else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
				var e: Array = per.get_or_add(String(mmi.name).rstrip("0123456789_@"), [0, 0, 0, mmi.cast_shadow])
				e[0] += mm.instance_count
				e[1] += mm.instance_count * tri
				e[2] = tri
		var urut := per.keys()
		urut.sort_custom(func(a, b): return per[a][1] > per[b][1])
		for n in urut.slice(0, 18):
			print("SEGITIGA %-22s inst=%6d tri/mesh=%5d total=%7dk bayang=%d" % [n, per[n][0], per[n][2], per[n][1] / 1000, per[n][3]])
		quit()
		return
	var dasar := await ukur("dasar")

	# Kelompok node: nama anak di setiap chunk aktif + anak PetaOSM + kehidupan.
	var kelompok := {}
	for ck in osm.chunk_aktif:
		var chunk: Node3D = osm.chunk_aktif[ck]
		for c in chunk.get_children():
			if c is Node3D:
				(kelompok.get_or_add("chunk/" + c.name, []) as Array).append(c)
				if c.name == "DetailOSM":
					for d in c.get_children():
						if d is Node3D:
							(kelompok.get_or_add("detail/" + String(d.name).rstrip("0123456789_"), []) as Array).append(d)
	for c in osm.get_children():
		if c is Node3D:
			(kelompok.get_or_add("osm/" + c.name, []) as Array).append(c)
	var hasil := []
	for nama in kelompok:
		var nodes: Array = kelompok[nama]
		for n in nodes:
			n.visible = not n.visible
		var ms := await ukur(nama)
		for n in nodes:
			n.visible = not n.visible
		hasil.append([dasar - ms, nama])

	var env: Environment = current_scene.get_node("WorldEnvironment").environment
	for fitur in ["volumetric_fog_enabled", "ssr_enabled", "ssao_enabled", "glow_enabled", "fog_enabled", "ssil_enabled"]:
		if env.get(fitur):
			env.set(fitur, false)
			var ms := await ukur("env " + fitur)
			env.set(fitur, true)
			hasil.append([dasar - ms, "env " + fitur])
	var bulan := current_scene.find_child("BulanMalam", true, false) as Light3D
	if bulan:
		bulan.shadow_enabled = not bulan.shadow_enabled
		var ms := await ukur("bayangan bulan")
		bulan.shadow_enabled = not bulan.shadow_enabled
		hasil.append([dasar - ms, "bayangan bulan"])
	hasil.sort_custom(func(a, b): return a[0] > b[0])
	print("--- hemat terbesar (ms) dari dasar ", snappedf(dasar, 0.01))
	for h in hasil.slice(0, 14):
		print("HEMAT %.2f  %s" % [h[0], h[1]])
	quit()
