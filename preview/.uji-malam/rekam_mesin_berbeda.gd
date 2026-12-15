extends SceneTree

const MESIN := preload("res://komponen/suara_mesin.gd")

func _initialize() -> void:
	rekam.call_deferred()

func rekam() -> void:
	var folder := "res://preview/mesin-berbeda/"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			folder = arg.trim_prefix("--out=").trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(folder)
	var dunia := Node3D.new()
	root.add_child(dunia)
	var kamera := Camera3D.new()
	dunia.add_child(kamera)
	kamera.make_current()
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, "RekamMesin")
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 0.5
	AudioServer.add_bus_effect(idx, capture)
	for jenis in 3:
		var mesin := MESIN.new()
		mesin.position.z = -2.0
		mesin.unit_size = 3.5
		mesin.bus = "RekamMesin"
		dunia.add_child(mesin)
		mesin.atur_jenis(jenis)
		var rekaman := PackedByteArray()
		var awal := Time.get_ticks_usec()
		var lalu := awal
		var peak := 0.0
		while Time.get_ticks_usec() - awal < 7_000_000:
			await process_frame
			var kini := Time.get_ticks_usec()
			var dt := (kini - lalu) / 1000000.0
			lalu = kini
			var t := (kini - awal) / 1000000.0
			var laju := clampf((t - 2.0) * 3.5, 0.0, 10.0) if t < 5.0 else maxf(0.0, 10.0 - (t - 5.0) * 4.0)
			mesin.perbarui(laju, 1.0 if t >= 2.0 and t < 5.0 else 0.0, true, dt, -12.0 + minf(laju * 0.8, 6.0))
			var data := capture.get_buffer(capture.get_frames_available())
			var offset := rekaman.size()
			rekaman.resize(offset + data.size() * 4)
			for i in data.size():
				peak = maxf(peak, maxf(absf(data[i].x), absf(data[i].y)))
				rekaman.encode_s16(offset + i * 4, clampi(roundi(data[i].x * 32767.0), -32768, 32767))
				rekaman.encode_s16(offset + i * 4 + 2, clampi(roundi(data[i].y * 32767.0), -32768, 32767))
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.stereo = true
		wav.mix_rate = roundi(AudioServer.get_mix_rate())
		wav.data = rekaman
		var nama: String = ["mobil", "motor", "angkot"][jenis]
		var hasil := wav.save_to_wav(folder + nama + ".wav")
		print("REKAM_MESIN ", nama, " bytes=", rekaman.size(), " peak=", peak, " simpan=", hasil)
		if peak <= 0.0001 or peak >= 1.0 or hasil != OK:
			quit(1)
			return
		mesin.perbarui(0.0, 0.0, false, 1.0, -60.0)
		mesin.queue_free()
		await process_frame
		capture.clear_buffer()
	dunia.queue_free()
	AudioServer.remove_bus(idx)
	await create_timer(0.2).timeout
	quit()
