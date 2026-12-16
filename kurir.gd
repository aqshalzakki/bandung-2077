@tool
extends CharacterBody3D

const Kit = preload("res://bentuk.gd")
const START = Vector3(-0.32,0.01,11.2)
const HEROINE = preload("res://assets/characters/heroine_game.glb")
const SENTINEL = preload("res://assets/characters/neon_sentinel_game.glb")
const SUARA_MENDARAT = preload("res://assets/audio/braga/mendarat.ogg")
const SUARA_KENA = preload("res://assets/audio/braga/tabrak_npc.ogg")
const SISTEM_TEMBAK = preload("res://komponen/sistem_tembak.gd")
const DATA_RPG = preload("res://komponen/data_rpg.gd")
# Kecepatan alami klip (dicetak assets/characters/bangun_heroine_game.py).
# Klip direnggangkan supaya kaki menapak pas pada kecepatan JALAN dan LARI.
const WALK_ALAMI = 1.1044 # m/s pada durasi asli WALK_DUR
const WALK_DUR = 1.1667
const RUN_ALAMI = 4.95
const RUN_DUR = 0.6333
const JALAN = 1.3
const LARI = 4.2
const GRAVITASI = 12.0
const ANCANG = 0.2333 # durasi lompat_awal, impuls diberikan di akhirnya
const V_LOMPAT = 3.6 # waktu di udara ~0,6 s = durasi lompat_udara
const LAPIS_KURIR = 8 # layer visual karakter, hanya disinari lampu wajah
const CROUCH_WALK_ALAMI := 1.0695393
const CROUCH_WALK_DUR := 1.1666667
const TINGGI_BERDIRI := 1.54
const TINGGI_JONGKOK := 1.10
const LAJU_JONGKOK := 0.95
var mengendap := false
var bobot_jongkok := 0.0
var kapsul_kurir: CollisionShape3D
var rig: Node3D
var arm: SpringArm3D
var cam: Camera3D
var audio_mendarat: AudioStreamPlayer3D
var model = Kit.new()
var badan_aktif: Node3D
var jenis_karakter := 0
var fase_ayun := 0.0
var tree: AnimationTree
var playback: AnimationNodeStateMachinePlayback
var hint: Label
var lompat := 0 # 0 di tanah, 1 ancang-ancang, 2 di udara
var lepas := false
var ancang := 0.0
var udara := 0.0
var mendarat := 0.0
var spasi_lalu := false
var bangkit := false # dibaca advance_expression: keluar dari lompat_mendarat
var pakai_gamepad := false
var joy_id := -1
var sedang_mengemudi := false
var sistem_tembak: Node3D
var data_rpg: Node
var baru_tangkap_kursor := false
var dash_input_lalu := false
var jarak_kamera := 3.15
var hp_maks := 100.0
var hp := 100.0
var medkit := 2
var kebal_sisa := 0.0
var audio_kena: AudioStreamPlayer
const MENDARAT = 0.5333 # durasi klip lompat_mendarat
const DEADZONE_GERAK = 0.18
const DEADZONE_KAMERA = 0.15

func _ready():
	add_to_group("mc")
	var k := get_node_or_null("../Kualitas")
	if k != null:
		jenis_karakter = clampi(int(k.get("karakter_indeks")), 0, 1)
	add_child(model)
	costume()
	# Exclude moving geometry from static reflection captures.
	for part in model.find_children("*","VisualInstance3D",true,false):
		part.layers = 2 | LAPIS_KURIR
	# Lampu isi wajah: hanya menyinari karakter (cull mask), tanpa bayangan.
	var wajah = OmniLight3D.new()
	wajah.position = Vector3(0,1.52,-0.6)
	wajah.omni_range = 1.4
	wajah.light_energy = 0.55
	wajah.light_color = Color("ffe6d2")
	wajah.light_specular = 0.15
	wajah.shadow_enabled = false
	wajah.light_cull_mask = LAPIS_KURIR
	model.add_child(wajah)
	if Engine.is_editor_hint():
		return
	var collider = CollisionShape3D.new()
	var shape = CapsuleShape3D.new()
	shape.height = 1.54
	shape.radius = 0.42
	collider.shape = shape
	add_child(collider)
	collider.position.y = 0.77
	kapsul_kurir = collider
	rig = Node3D.new()
	arm = SpringArm3D.new()
	add_child(rig)
	rig.position.y = 1.48
	rig.add_child(arm)
	arm.position.x = 0.29
	arm.spring_length = 3.15
	arm.rotation.x = -0.07
	arm.margin = 0.03
	var ball = SphereShape3D.new()
	ball.radius = 0.11
	arm.shape = ball
	cam = Camera3D.new()
	cam.fov = 66
	cam.near = 0.035
	arm.add_child(cam)
	cam.current = true
	audio_mendarat = AudioStreamPlayer3D.new()
	audio_mendarat.stream = SUARA_MENDARAT
	audio_mendarat.volume_db = -23.0
	audio_mendarat.unit_size = 3.0
	add_child(audio_mendarat)
	audio_kena = AudioStreamPlayer.new()
	audio_kena.stream = SUARA_KENA
	audio_kena.volume_db = -11.0
	add_child(audio_kena)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		joy_id = pads[0]
		pakai_gamepad = true
	Input.joy_connection_changed.connect(_on_joy_changed)
	sistem_tembak = SISTEM_TEMBAK.new()
	sistem_tembak.name = "SistemTembak"
	add_child(sistem_tembak)
	data_rpg = DATA_RPG.new()
	data_rpg.name = "DataRPG"
	add_child(data_rpg)
	hud()

func _on_joy_changed(device: int, connected: bool) -> void:
	if connected:
		joy_id = device
		pakai_gamepad = true
	else:
		var pads := Input.get_connected_joypads()
		joy_id = pads[0] if not pads.is_empty() else -1
		if joy_id < 0:
			pakai_gamepad = false

func ganti_layar_penuh() -> void:
	var mode := DisplayServer.window_get_mode()
	var penuh := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if penuh else DisplayServer.WINDOW_MODE_FULLSCREEN)

func reset_posisi() -> void:
	position = START
	velocity = Vector3.ZERO
	atur_jongkok(false)
	rig.rotation.y = 0
	arm.rotation.x = -0.07
	model.rotation.y = 0
	hp = hp_maks
	medkit = maxi(medkit, 2)
	_sinkron_hud_hp()
	for z in get_tree().get_nodes_in_group("zona_konflik"):
		if z.has_method("reset_skuad"):
			z.call("reset_skuad")

func costume():
	model.shadow(1.25, 0.95)
	ganti_karakter(jenis_karakter)

func ganti_karakter(indeks: int) -> void:
	jenis_karakter = clampi(indeks, 0, 1)
	if badan_aktif != null and is_instance_valid(badan_aktif):
		badan_aktif.queue_free()
		badan_aktif = null
	var sumber := SENTINEL if jenis_karakter == 1 else HEROINE
	var badan := sumber.instantiate() as Node3D
	badan.rotation.y = PI # GLB menghadap +Z, MC maju ke -Z
	model.add_child(badan)
	badan_aktif = badan
	for part in badan.find_children("*", "VisualInstance3D", true, false):
		part.layers = 2 | LAPIS_KURIR
	var player: AnimationPlayer = badan.get_node("AnimationPlayer")
	for n in player.get_animation_list():
		player.get_animation(n).loop_mode = Animation.LOOP_NONE if n.begins_with("lompat") else Animation.LOOP_LINEAR
	tree = AnimationTree.new()
	tree.tree_root = mesin_animasi()
	badan.add_child(tree)
	tree.anim_player = NodePath("../AnimationPlayer")
	tree.advance_expression_base_node = tree.get_path_to(self)
	tree.active = not Engine.is_editor_hint()
	playback = tree.get("parameters/playback")
	if sistem_tembak != null and sistem_tembak.has_method("pasang_ke_skeleton"):
		sistem_tembak.call_deferred("pasang_ke_skeleton")

func klip(nama: String, loop: bool, durasi := 0.0) -> AnimationNodeAnimation:
	var a = AnimationNodeAnimation.new()
	a.animation = nama
	if durasi > 0: # direnggangkan ke durasi baru (irama langkah)
		a.use_custom_timeline = true
		a.timeline_length = durasi
		a.stretch_time_scale = true
		a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	return a

func mesin_animasi() -> AnimationNodeStateMachine:
	var gerak = AnimationNodeBlendSpace1D.new()
	gerak.min_space = 0.0
	gerak.max_space = LARI
	gerak.add_blend_point(klip("idle",true),0.0,-1,"idle")
	gerak.add_blend_point(klip("walk",true,WALK_DUR*WALK_ALAMI/JALAN),JALAN,-1,"walk")
	gerak.add_blend_point(klip("run",true,RUN_DUR*RUN_ALAMI/LARI),LARI,-1,"run")
	var jongkok := AnimationNodeBlendSpace1D.new()
	jongkok.min_space = 0.0
	jongkok.max_space = LAJU_JONGKOK
	jongkok.add_blend_point(klip("crouch_idle", true), 0.0, -1, "idle")
	jongkok.add_blend_point(klip("crouch_walk", true, CROUCH_WALK_DUR * CROUCH_WALK_ALAMI / LAJU_JONGKOK), LAJU_JONGKOK, -1, "walk")
	var sm = AnimationNodeStateMachine.new()
	sm.add_node("gerak",gerak)
	sm.add_node("jongkok",jongkok)
	for n in ["lompat_awal","lompat_udara","lompat_mendarat"]:
		sm.add_node(n,klip(n,false))
	var sambung = func(a,b,fade,otomatis,syarat := ""):
		var t = AnimationNodeStateMachineTransition.new()
		t.xfade_time = fade
		if otomatis:
			t.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
			if syarat.is_empty():
				t.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_AT_END
			else:
				t.advance_expression = syarat
		sm.add_transition(a,b,t)
	sambung.call("Start","gerak",0.0,true)
	sambung.call("gerak","jongkok",0.20,false)
	sambung.call("jongkok","gerak",0.20,false)
	sambung.call("jongkok","lompat_udara",0.15,false)
	sambung.call("gerak","lompat_awal",0.1,false)
	sambung.call("lompat_awal","lompat_udara",0.06,true)
	sambung.call("gerak","lompat_udara",0.2,false) # jatuh tanpa melompat
	sambung.call("lompat_udara","lompat_mendarat",0.05,false)
	sambung.call("lompat_mendarat","gerak",0.25,true,"bangkit")
	sambung.call("lompat_mendarat","lompat_awal",0.1,false)
	return sm

func _unhandled_input(e):
	if Engine.is_editor_hint():
		return
	if e is InputEventJoypadButton and e.pressed:
		joy_id = e.device
		pakai_gamepad = true
		if e.button_index == JOY_BUTTON_BACK and not sedang_mengemudi:
			reset_posisi()
		elif e.button_index == JOY_BUTTON_X and not sedang_mengemudi and sistem_tembak != null:
			sistem_tembak.call("minta_reload")
		elif e.button_index == JOY_BUTTON_B and not sedang_mengemudi and sistem_tembak != null:
			sistem_tembak.call("minta_dash", _arah_gerak_aktual())
		elif e.button_index == JOY_BUTTON_DPAD_RIGHT and not sedang_mengemudi:
			pakai_medkit()
		elif e.button_index == JOY_BUTTON_RIGHT_STICK and not sedang_mengemudi:
			jarak_kamera = 1.35 if jarak_kamera > 2.6 else (2.15 if jarak_kamera < 1.7 else 3.15)
		return
	if e is InputEventJoypadMotion and absf(e.axis_value) > 0.22:
		joy_id = e.device
		pakai_gamepad = true
		return
	if e is InputEventKey and e.pressed:
		pakai_gamepad = false
		if e.keycode == KEY_F11 or (e.keycode == KEY_ENTER and e.alt_pressed):
			ganti_layar_penuh()
			get_viewport().set_input_as_handled()
			return
	if e.is_action_pressed("ui_cancel"):
		var menu := get_node_or_null("../MenuCyber")
		if menu != null and menu.has_method("buka_pause"):
			menu.call("buka_pause")
			get_viewport().set_input_as_handled()
			return
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif e is InputEventMouseButton and e.pressed:
		pakai_gamepad = false
		if e.button_index == MOUSE_BUTTON_LEFT:
			if not get_tree().paused and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				baru_tangkap_kursor = true
		elif not sedang_mengemudi and not get_tree().paused:
			if e.button_index == MOUSE_BUTTON_WHEEL_UP:
				jarak_kamera = maxf(1.15, jarak_kamera - 0.28)
			elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				jarak_kamera = minf(4.25, jarak_kamera + 0.28)
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		pakai_gamepad = false
		if not sedang_mengemudi:
			var sens := 0.0017 if (sistem_tembak != null and bool(sistem_tembak.get("membidik"))) else 0.0025
			rig.rotation.y -= e.screen_relative.x * sens
			arm.rotation.x = clampf(arm.rotation.x-e.screen_relative.y*sens,-0.95,0.39)
	elif e is InputEventKey and e.pressed and not e.echo and not sedang_mengemudi:
		if e.keycode == KEY_R and sistem_tembak != null:
			sistem_tembak.call("minta_reload")
		elif e.keycode == KEY_Q and sistem_tembak != null:
			sistem_tembak.call("aktifkan_siaga")
		elif e.keycode == KEY_V:
			pakai_medkit()
		elif e.keycode == KEY_F8:
			reset_posisi()

func _sinkron_hud_hp() -> void:
	for h in get_tree().get_nodes_in_group("hud_cyber"):
		if h.has_method("atur_kesehatan"):
			h.call("atur_kesehatan", roundi(hp))
		if h.has_method("atur_medkit"):
			h.call("atur_medkit", medkit)

func terima_damage(jumlah: float, _sumber := Vector3.ZERO) -> void:
	if sedang_mengemudi or kebal_sisa > 0.0 or jumlah <= 0.0:
		return
	if sistem_tembak != null and bool(sistem_tembak.get("sedang_dash")):
		return # Kebal singkat (i-frame) saat Dash
	hp = maxf(0.0, hp - jumlah)
	kebal_sisa = 0.32
	if audio_kena != null:
		audio_kena.pitch_scale = randf_range(0.92, 1.08)
		audio_kena.play()
	if arm != null:
		arm.rotation.x = clampf(arm.rotation.x + randf_range(-0.025, 0.025), -0.95, 0.39)
	_sinkron_hud_hp()
	for h in get_tree().get_nodes_in_group("hud_cyber"):
		if h.has_method("kilas_luka"):
			h.call("kilas_luka")
	if hp <= 0.0:
		pulih_di_gang()

func pakai_medkit() -> bool:
	if sedang_mengemudi or medkit <= 0 or hp >= hp_maks:
		return false
	medkit -= 1
	hp = minf(hp_maks, hp + 45.0)
	_sinkron_hud_hp()
	for h in get_tree().get_nodes_in_group("hud_cyber"):
		if h.has_method("kilas_pulih"):
			h.call("kilas_pulih")
	return true

func pulih_di_gang() -> void:
	var hangus := 0
	if data_rpg != null and data_rpg.has_method("hanguskan_tas_misi"):
		hangus = int(data_rpg.call("hanguskan_tas_misi"))
	reset_posisi()
	for gig in get_tree().get_nodes_in_group("sistem_gig"):
		if gig.has_method("ulang_checkpoint_neon"):
			gig.call("ulang_checkpoint_neon")
	hp = hp_maks
	medkit = maxi(medkit, 2)
	kebal_sisa = 1.5
	_sinkron_hud_hp()
	var msg := "Kesehatan kritis. Dipulihkan di pos aman Gang Braga."
	if hangus > 0:
		msg = "Kesehatan kritis! %d item di Tas Misi hangus sebelum ekstraksi. Gear terpasang & Stash tetap aman." % hangus
	for h in get_tree().get_nodes_in_group("hud_cyber"):
		if h.has_method("tampilkan_dialog"):
			h.call("tampilkan_dialog", "SISTEM MEDIS", msg, Color("FF3B8D"), 4.0)

func _arah_gerak_aktual() -> Vector3:
	var d := Vector3.ZERO
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		d = rig.basis * Vector3(held(KEY_D,KEY_RIGHT)-held(KEY_A,KEY_LEFT),0,held(KEY_S,KEY_DOWN)-held(KEY_W,KEY_UP)).normalized()
	if joy_id >= 0:
		var stick := Vector2(Input.get_joy_axis(joy_id, JOY_AXIS_LEFT_X), Input.get_joy_axis(joy_id, JOY_AXIS_LEFT_Y))
		if stick.length() > DEADZONE_GERAK:
			d = (rig.basis * Vector3(stick.x, 0.0, stick.y)).normalized()
	return d

func held(key,arrow) -> int:
	return int(Input.is_physical_key_pressed(key) or Input.is_key_pressed(arrow))

func masukan_arah() -> Vector3:
	return rig.basis * Vector3(held(KEY_D,KEY_RIGHT)-held(KEY_A,KEY_LEFT),0,held(KEY_S,KEY_DOWN)-held(KEY_W,KEY_UP)).normalized()

func masukan_aktif() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED

func masukan_jongkok() -> bool:
	return (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and (Input.is_physical_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_CTRL))) or (joy_id >= 0 and Input.is_joy_button_pressed(joy_id, JOY_BUTTON_LEFT_SHOULDER))

func ruang_berdiri_bebas() -> bool:
	var kepala := CapsuleShape3D.new()
	kepala.height = TINGGI_BERDIRI
	kepala.radius = 0.42
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = kepala
	q.collision_mask = collision_mask
	q.exclude = [get_rid()]
	q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (TINGGI_BERDIRI * 0.5 + 0.012))
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

func atur_jongkok(aktif: bool) -> bool:
	if kapsul_kurir == null:
		return false
	if aktif and (sedang_mengemudi or lompat != 0):
		return false
	if not aktif and mengendap and not ruang_berdiri_bebas():
		return false
	mengendap = aktif
	var tinggi := TINGGI_JONGKOK if aktif else TINGGI_BERDIRI
	(kapsul_kurir.shape as CapsuleShape3D).height = tinggi
	kapsul_kurir.position.y = tinggi * 0.5
	if playback != null and lompat == 0 and playback.get_current_node() in [&"gerak", &"jongkok"]:
		playback.travel("jongkok" if aktif else "gerak")
	return true

func _physics_process(dt):
	if Engine.is_editor_hint():
		return
	var captured = masukan_aktif()
	var kualitas = get_parent().get_node("Kualitas")
	if sedang_mengemudi:
		atur_jongkok(false)
		if sistem_tembak != null:
			sistem_tembak.call("perbarui_fisika", dt, false, false, 0.0)
		return
	if kebal_sisa > 0.0:
		kebal_sisa = maxf(0.0, kebal_sisa - dt)
	var controls: String
	if pakai_gamepad:
		controls = "LS Gerak · RB Lari · LB Crouch · LT Bidik · RT Tembak · X Reload · B Dash · A Lompat"
		hint.text = "%s  |  D-Pad↓ %s" % [controls, kualitas.indikator]
	else:
		controls = "WASD Gerak · Shift Lari · Ctrl Crouch · RMB Bidik · LMB Tembak · R Reload · C Dash · F8 Reset" if captured else "Klik kiri untuk lanjut"
		hint.text = "%s  |  F3 %s" % [controls, kualitas.indikator]
	var dir = Vector3.ZERO
	var lari = false
	var spasi = false
	var bidik = false
	var tembak = false
	var dash_tekan = false
	if captured:
		dir = masukan_arah()
		lari = Input.is_physical_key_pressed(KEY_SHIFT)
		spasi = Input.is_physical_key_pressed(KEY_SPACE)
		bidik = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
		if baru_tangkap_kursor:
			if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				baru_tangkap_kursor = false
		else:
			tembak = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		dash_tekan = Input.is_physical_key_pressed(KEY_C)
	if joy_id >= 0:
		var lx := Input.get_joy_axis(joy_id, JOY_AXIS_LEFT_X)
		var ly := Input.get_joy_axis(joy_id, JOY_AXIS_LEFT_Y)
		var stick := Vector2(lx, ly)
		if stick.length() > DEADZONE_GERAK:
			var mag := clampf((stick.length() - DEADZONE_GERAK) / (1.0 - DEADZONE_GERAK), 0.0, 1.0)
			var arah_joy := rig.basis * Vector3(stick.x, 0.0, stick.y).normalized()
			dir = arah_joy * mag
		var rx := Input.get_joy_axis(joy_id, JOY_AXIS_RIGHT_X)
		var ry := Input.get_joy_axis(joy_id, JOY_AXIS_RIGHT_Y)
		var sens_gp := 1.55 if bidik else 2.4
		if absf(rx) > DEADZONE_KAMERA:
			rig.rotation.y -= rx * sens_gp * dt
		if absf(ry) > DEADZONE_KAMERA:
			arm.rotation.x = clampf(arm.rotation.x - ry * (sens_gp * 0.75) * dt, -0.95, 0.39)
		if Input.is_joy_button_pressed(joy_id, JOY_BUTTON_RIGHT_SHOULDER) or Input.is_joy_button_pressed(joy_id, JOY_BUTTON_LEFT_STICK):
			lari = true
		if Input.is_joy_button_pressed(joy_id, JOY_BUTTON_A):
			spasi = true
		if Input.get_joy_axis(joy_id, JOY_AXIS_TRIGGER_LEFT) > 0.35:
			bidik = true
		if Input.get_joy_axis(joy_id, JOY_AXIS_TRIGGER_RIGHT) > 0.45:
			tembak = true
	var jongkok_tekan := masukan_jongkok()
	if jongkok_tekan != mengendap:
		atur_jongkok(jongkok_tekan)
	bobot_jongkok = move_toward(bobot_jongkok, 1.0 if mengendap else 0.0, dt * 7.0)
	if mengendap:
		lari = false
		spasi = false
		dash_tekan = false
	if sistem_tembak != null and bool(sistem_tembak.get("paksa_bidik")):
		bidik = true
	if dash_tekan and not dash_input_lalu and sistem_tembak != null:
		sistem_tembak.call("minta_dash", dir)
	dash_input_lalu = dash_tekan
	if sistem_tembak != null:
		var spd_now := get_real_velocity().slide(Vector3.UP).length()
		sistem_tembak.call("perbarui_fisika", dt, bidik, tembak, spd_now, lompat != 0)
	var sedang_dash := sistem_tembak != null and bool(sistem_tembak.get("sedang_dash"))
	var sedang_bidik := sistem_tembak != null and bool(sistem_tembak.get("membidik"))
	if sedang_dash:
		var arah_d: Vector3 = sistem_tembak.get("arah_dash")
		var laju_d := float(sistem_tembak.get("LAJU_DASH"))
		velocity.x = arah_d.x * laju_d
		velocity.z = arah_d.z * laju_d
	else:
		var bonus_spd := float(data_rpg.call("bonus_lari")) if (data_rpg != null and data_rpg.has_method("bonus_lari")) else 0.0
		var laju := LAJU_JONGKOK if mengendap else (2.1 if sedang_bidik else ((LARI + bonus_spd) if lari else JALAN))
		velocity.x = move_toward(velocity.x,dir.x*laju,dt*16)
		velocity.z = move_toward(velocity.z,dir.z*laju,dt*16)
	velocity.y -= GRAVITASI*dt
	# Lompat: ancang-ancang (klip lompat_awal), impuls di akhir ancang-ancang.
	if spasi and not spasi_lalu and is_on_floor() and lompat == 0:
		lompat = 1
		ancang = ANCANG
		playback.travel("lompat_awal")
	spasi_lalu = spasi
	if lompat == 1:
		ancang -= dt
		if ancang <= 0:
			velocity.y = V_LOMPAT
			lompat = 2
			lepas = false
	move_and_slide()
	var di_tanah = is_on_floor()
	udara = 0.0 if di_tanah else udara + dt
	if lompat == 0 and udara > 0.2: # jatuh dari pinggiran
		lompat = 2
		lepas = true
		playback.travel("lompat_udara")
	if lompat == 2:
		if not di_tanah:
			lepas = true
		elif lepas:
			lompat = 0
			mendarat = 0.0
			playback.travel("lompat_mendarat")
			if audio_mendarat != null:
				audio_mendarat.pitch_scale = randf_range(0.95, 1.05)
				audio_mendarat.play()
	if playback.get_current_node() == "lompat_mendarat":
		mendarat += dt
	# lanjut jalan tanpa menunggu bangkit penuh; kalau diam, tunggu klip hampir habis
	bangkit = mendarat > MENDARAT - 0.25 or (dir.length_squared() > 0 and mendarat > 0.12)
	var sedang_tembak := sistem_tembak != null and float(sistem_tembak.get("sisa_pose_tembak")) > 0.05
	if sedang_bidik or sedang_tembak:
		model.rotation.y = lerp_angle(model.rotation.y, rig.rotation.y, 1-exp(-18*dt))
	elif dir.length_squared() > 0:
		model.rotation.y = lerp_angle(model.rotation.y,atan2(-dir.x,-dir.z),1-exp(-14*dt))
	var speed = get_real_velocity().slide(Vector3.UP).length()
	tree.set("parameters/gerak/blend_position",minf(speed,LARI))
	tree.set("parameters/jongkok/blend_position", minf(speed, LAJU_JONGKOK))
	# Setelah mendarat, state machine kembali ke gerak; sinkronkan lagi bila Ctrl
	# masih ditahan agar animasi tidak berdiri dengan kapsul yang masih crouch.
	if lompat == 0 and playback.get_current_node() in [&"gerak", &"jongkok"]:
		var tujuan := &"jongkok" if mengendap else &"gerak"
		if playback.get_current_node() != tujuan:
			playback.travel(tujuan)
	var f_bidik := float(sistem_tembak.get("faktor_bidik")) if sistem_tembak != null else 0.0
	var geser_bidik := 0.62 if jenis_karakter == 1 else 0.56
	arm.position.x = lerpf(0.29, geser_bidik, f_bidik)
	var target_jarak := lerpf(jarak_kamera, minf(jarak_kamera, 1.68), f_bidik)
	arm.spring_length = lerpf(arm.spring_length, target_jarak, minf(dt * 12.0, 1.0))
	if cam != null:
		var fov_dasar := 66.0 + clampf((speed - JALAN) / (LARI - JALAN), 0.0, 1.0) * 4.5 + (6.0 if sedang_dash else 0.0)
		var target_fov := lerpf(fov_dasar, 52.0, f_bidik)
		cam.fov = lerpf(cam.fov, target_fov, minf(dt * 10.0, 1.0))
	var tinggi_rig := 1.60 if jenis_karakter == 1 else 1.48
	if di_tanah and speed > 0.25:
		fase_ayun += dt * (9.5 if speed > 2.4 else 6.2)
		rig.position.y = lerpf(rig.position.y, tinggi_rig - bobot_jongkok * 0.44 + sin(fase_ayun) * (0.022 if speed > 2.4 else 0.012), minf(dt * 12.0, 1.0))
	else:
		rig.position.y = lerpf(rig.position.y, tinggi_rig - bobot_jongkok * 0.44, minf(dt * 8.0, 1.0))
	model.visible = arm.get_hit_length() > 0.62

func hud():
	var layer = CanvasLayer.new()
	add_child(layer)
	for i in 2:
		var l = Label.new()
		l.visible = false
		layer.add_child(l)
		if i == 0:
			l.text = "BDG · 2077"
			l.position = Vector2(18, 18)
		else:
			hint = l
			l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
			l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			l.grow_vertical = Control.GROW_DIRECTION_BEGIN
			l.offset_right = -18
			l.offset_bottom = -18
