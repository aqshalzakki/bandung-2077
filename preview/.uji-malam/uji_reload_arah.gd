extends SceneTree

var gagal := 0

func _cek(kondisi: bool, ket: String) -> void:
	if kondisi:
		print("OK ", ket)
	else:
		print("GAGAL ", ket)
		gagal += 1

func _kunci(kode: Key, tekan: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = kode
	ev.physical_keycode = kode
	ev.pressed = tekan
	Input.parse_input_event(ev)

func _initialize() -> void:
	call_deferred("_uji")

func _uji() -> void:
	change_scene_to_file("res://Braga.tscn")
	await process_frame
	for _i in 10:
		await physics_frame

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var mc := current_scene.get_node_or_null("MC") as CharacterBody3D
	var st := mc.get_node_or_null("SistemTembak")
	_cek(mc != null and st != null, "MC dan SistemTembak ditemukan")

	# Kurangi peluru agar bisa reload
	var akt: Dictionary = st.get("senjata_aktif")
	akt["peluru"] = 1
	st.set("senjata_aktif", akt)
	_cek(bool(st.call("minta_reload")), "Reload dimulai")

	_kunci(KEY_SHIFT, true)
	var kasus := [
		["kiri (A)", KEY_A, Vector3(-1, 0, 0)],
		["kanan (D)", KEY_D, Vector3(1, 0, 0)],
		["belakang (S)", KEY_S, Vector3(0, 0, 1)],
	]
	for item in kasus:
		var label: String = item[0]
		var kode: Key = item[1]
		var arah_lokal: Vector3 = item[2]
		_kunci(kode, true)
		for _f in 25:
			await physics_frame
		var dir_dunia: Vector3 = (mc.rig.basis * arah_lokal).normalized()
		var target_yaw := atan2(-dir_dunia.x, -dir_dunia.z)
		var selisih := absf(angle_difference(mc.model.rotation.y, target_yaw))
		_cek(bool(st.get("sedang_reload")) and not bool(st.get("membidik")), "Status reload aktif saat lari " + label)
		_cek(selisih < 0.15, "Arah model sesuai arah lari %s (selisih=%.3f)" % [label, selisih])
		_kunci(kode, false)
		# Perpanjang reload jika hampir habis
		st.set("waktu_reload", 0.2)

	# Uji saat membidik (RMB) sambil lari kiri: model harus menghadap kamera (rig.rotation.y)
	var ev_rmb := InputEventMouseButton.new()
	ev_rmb.button_index = MOUSE_BUTTON_RIGHT
	ev_rmb.pressed = true
	Input.parse_input_event(ev_rmb)
	_kunci(KEY_A, true)
	for _f in 25:
		await physics_frame
	var selisih_bidik := absf(angle_difference(mc.model.rotation.y, mc.rig.rotation.y))
	_cek(selisih_bidik < 0.15, "Saat bidik model menghadap kamera (selisih=%.3f)" % selisih_bidik)

	_kunci(KEY_A, false)
	_kunci(KEY_SHIFT, false)
	ev_rmb.pressed = false
	Input.parse_input_event(ev_rmb)

	print("UJI_RELOAD_ARAH gagal=%d" % gagal)
	quit(1 if gagal > 0 else 0)
