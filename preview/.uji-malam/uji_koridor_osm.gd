extends SceneTree

const RUTE := {
	"Braga": [[18,27],[18,35],[23.21,29.42],[25.78,39.38],[27.95,46.84],
		[34.32,70.71],[48.05,121.57],[81.57,233.5],[85.58,232.52],[88.38,238.3],
		[92.98,242.0],[97.26,244.47],[105.49,246.01],[105.3,250.69],
		[105.07,255.39],[101.01,256.69],[97.51,258.46]],
	"Asia Afrika": [[27.95,46.84],[23.25,48.07],[74.79,235.55],[75.06,238.92],
		[74.29,240.67],[76.11,247.82],[76.95,252.33],[38.37,253.66],[-12.03,254.25],
		[-14.99,256.61],[-18.69,261.65],[-20.03,267.12],[-20.16,268.23],[-37.81,412.68]],
	"Alun-alun": [[27.95,46.84],[34.32,70.71],[48.05,121.57],[81.57,233.5],
		[85.93,248.18],[87.88,259.13],[87.59,263.4],[86.46,280.22],[86.08,285.75],
		[84.32,312.09],[83.01,348.78],[79.1,380.27],[70.92,433.85],[77.29,434.65],
		[79.79,439.55],[82.13,440.07],[81.8,443.83],[81.02,451.19],[85.83,451.82],
		[68.18,590.23],[-52.74,576.11],[-76.62,573.43],[-83.43,572.63],[-161.93,563.37],
		[-161.03,556.0],[-163.07,554.14],[-158.48,488.43],[-162.01,488.07],[-168.32,487.61],
		[-174.03,487.2],[-178.31,486.59]]
}

func _initialize() -> void:
	call_deferred("uji")

func uji() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	await process_frame
	var peta = current_scene.get_node("Peta/PetaOSM")
	var peta_hud = current_scene.get_node("MinimapHUD")
	var kamera := Camera3D.new()
	current_scene.add_child(kamera)
	kamera.make_current()
	var gagal := 0
	for mode in [1, 2, 0]:
		peta_hud.atur_mode(mode)
		gagal += int(peta_hud.wadah.visible != (mode != 2))
		gagal += int(peta_hud.kanvas.zoom_jauh != (mode == 1))
	var kredit := peta_hud.wadah.get_node("AtribusiPeta") as LinkButton
	gagal += int(kredit.uri != "https://www.openstreetmap.org/copyright")
	var sel_lama := Vector2i(99999, 99999)
	for nama in RUTE:
		var pts: Array = RUTE[nama]
		var jarak := 0.0
		var celah := 0
		var hambatan := 0
		for i in range(1, pts.size()):
			var a := Vector3(pts[i-1][0], 0, pts[i-1][1])
			var b := Vector3(pts[i][0], 0, pts[i][1])
			var jumlah := ceili(a.distance_to(b) / 2.0)
			jarak += a.distance_to(b)
			var akhir := a
			for j in range(1, jumlah + 1):
				var p := a.lerp(b, float(j) / jumlah)
				var sel := Vector2i(floori(p.x / 120.0), floori(p.z / 120.0))
				if sel != sel_lama:
					kamera.global_position = p + Vector3.UP * 2
					for n in 13:
						await process_frame
					await physics_frame
					sel_lama = sel
				var dunia := kamera.get_world_3d().direct_space_state
				var cek := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.5, p - Vector3.UP * 0.14)
				if dunia.intersect_ray(cek).is_empty():
					celah += 1
					print("CELAH ", nama, " ", p)
				var tabrak := dunia.intersect_ray(PhysicsRayQueryParameters3D.create(akhir + Vector3.UP * 0.7, p + Vector3.UP * 0.7))
				if not tabrak.is_empty() and tabrak.collider is StaticBody3D:
					hambatan += 1
					print("HAMBATAN ", nama, " ", tabrak.position, " ", tabrak.collider.get_path())
				akhir = p
		print("KORIDOR ", nama, " m=", snappedf(jarak, 0.1), " celah=", celah, " hambatan=", hambatan)
		gagal += celah + hambatan
	print("HASIL rute=", RUTE.size(), " chunk aktif=", peta.jumlah_chunk_aktif(), "/87 gagal=", gagal)
	quit(mini(gagal, 1))
