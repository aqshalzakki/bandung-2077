extends SceneTree

const VFX := preload("res://komponen/vfx_tempur.gd")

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

	var daftar := get_nodes_in_group("vfx_tempur")
	cek(daftar.size() == 1, "Node VfxTempur terdaftar di grup vfx_tempur")
	if daftar.is_empty():
		print("HASIL gagal=", gagal)
		quit(mini(gagal, 1))
		return

	var vfx := daftar[0]
	var info: Dictionary = vfx.call("info_pool")
	cek(int(info.get("percik", 0)) == 4 and int(info.get("ledak", 0)) == 3,
		"Pool VFX siap (percik=%d, ledak=%d)" % [int(info.get("percik", 0)), int(info.get("ledak", 0))])

	var bayangan_mati := true
	for g in vfx.find_children("*", "GPUParticles3D", true, false):
		if (g as GPUParticles3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			bayangan_mati = false
	cek(bayangan_mati, "Semua GPUParticles3D VFX mematikan cast_shadow")

	VFX.percik(current_scene, Vector3(0.0, 1.0, 8.0), Vector3.UP, "")
	VFX.percik(current_scene, Vector3(0.3, 1.0, 8.0), Vector3.RIGHT, "EMP")
	VFX.percik(current_scene, Vector3(-0.3, 1.0, 8.0), Vector3.LEFT, "API")
	VFX.ledak_cyber(current_scene, Vector3(0.0, 1.0, 6.0), false)
	VFX.ledak_cyber(current_scene, Vector3(0.5, 1.0, 6.0), true)

	await process_frame
	var ada_cincin := false
	for slot in vfx.pool_ledak:
		if (slot["cincin"] as MeshInstance3D).visible:
			ada_cincin = true
	cek(ada_cincin, "Cincin kejut ledakan tampil setelah dipicu")

	# Tunggu 0,4 detik agar cincin kejut selesai & tersembunyi kembali
	for _i in 28:
		await physics_frame
	await process_frame
	var masih_tampil := false
	for slot in vfx.pool_ledak:
		if (slot["cincin"] as MeshInstance3D).visible:
			masih_tampil = true
	cek(not masih_tampil, "Cincin kejut kembali tersembunyi setelah durasi selesai")

	print("HASIL gagal=", gagal)
	quit(mini(gagal, 1))
