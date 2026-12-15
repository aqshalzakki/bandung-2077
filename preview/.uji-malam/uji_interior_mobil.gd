extends SceneTree

var gagal := 0

func _initialize() -> void:
	uji.call_deferred()

func cek(ok: bool, pesan: String) -> void:
	if not ok:
		gagal += 1
		push_error(pesan)

func uji() -> void:
	DirAccess.make_dir_recursive_absolute("res://preview/interior-mobil/")
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	var mobil := current_scene.find_child("MobilBraga", true, false)
	var kurir := current_scene.get_node("Kurir")
	kurir.set_physics_process(false)
	kurir.visible = false
	await create_timer(0.7).timeout
	mobil.freeze = true
	mobil.set_physics_process(false)
	cek(mobil.visual.has_node("InteriorMobil"), "Interior belum terpasang.")
	cek(mobil.setir_mobil != null and mobil.setir_mobil.get_child_count() == 1, "Setir belum terpasang.")
	var interior := mobil.visual.get_node("InteriorMobil") as MeshInstance3D
	cek(interior.mesh != null and interior.mesh.get_surface_count() >= 3, "Geometri kabin tidak lengkap.")
	var kaca := 0
	for mi in mobil.visual.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_material(i).resource_name == "Kaca":
				var mat: StandardMaterial3D = mi.get_surface_override_material(i)
				cek(mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS and mat.albedo_color.a < .5, "Kaca mobil tidak memperlihatkan kabin.")
				kaca += 1
	cek(kaca >= 2, "Kaca bodi dan pintu belum lengkap.")
	mobil.belok_uji = 1.0
	for _i in 30:
		mobil.proses_mengemudi(1.0/60.0)
	cek(absf(mobil.setir_mobil.rotation.z) > .2, "Setir tidak mengikuti kemudi.")
	mobil.belok_uji = 0.0
	for _i in 60:
		mobil.proses_mengemudi(1.0/60.0)
	cek(absf(mobil.setir_mobil.rotation.z) < .005, "Setir belum kembali ke tengah.")
	var kamera := Camera3D.new()
	kamera.fov = 48
	current_scene.add_child(kamera)
	kamera.make_current()
	for shot in [
		["tertutup", Vector3(2.6,1.65,3.3),Vector3(0,.65,0),0.0],
		["pintu_terbuka", Vector3(2.0,1.36,.8),Vector3(.1,.70,.0),-1.08],
		["dashboard", Vector3(.60,1.13,-.52),Vector3(.13,.77,.43),-1.08],
	]:
		mobil.pintu_kiri.rotation.y = shot[3]
		kamera.global_position = mobil.to_global(shot[1])
		kamera.look_at(mobil.to_global(shot[2]))
		await create_timer(.3).timeout
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://preview/interior-mobil/"+shot[0]+".png")
	print("UJI_INTERIOR gagal=",gagal," kaca=",kaca)
	var peta := current_scene.get_node("Peta/PetaOSM")
	peta.set_process(false)
	peta.muatan.clear()
	for _i in 600:
		if peta.chunk_sedang_muat == "":
			break
		await process_frame
	current_scene.queue_free()
	current_scene = null
	await create_timer(.2).timeout
	quit(gagal)
