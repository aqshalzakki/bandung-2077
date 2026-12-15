@tool
extends CharacterBody3D

const Kit = preload("res://bentuk.gd")
const START = Vector3(-0.32,0.01,11.2)
const HEROINE = preload("res://assets/characters/heroine_game.glb")
const SUARA_MENDARAT = preload("res://assets/audio/braga/mendarat.ogg")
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
var rig: Node3D
var arm: SpringArm3D
var cam: Camera3D
var audio_mendarat: AudioStreamPlayer3D
var model = Kit.new()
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
const MENDARAT = 0.5333 # durasi klip lompat_mendarat
const DEADZONE_GERAK = 0.18
const DEADZONE_KAMERA = 0.15

func _ready():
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
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		joy_id = pads[0]
		pakai_gamepad = true
	Input.joy_connection_changed.connect(_on_joy_changed)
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
	rig.rotation.y = 0
	arm.rotation.x = -0.07
	model.rotation.y = 0

func costume():
	model.shadow(1.25,0.95)
	var badan = HEROINE.instantiate()
	badan.rotation.y = PI # GLB menghadap +Z, kurir maju ke -Z
	model.add_child(badan)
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
	var sm = AnimationNodeStateMachine.new()
	sm.add_node("gerak",gerak)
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
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		pakai_gamepad = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		pakai_gamepad = false
		if not sedang_mengemudi:
			rig.rotation.y -= e.screen_relative.x * 0.0025
			arm.rotation.x = clampf(arm.rotation.x-e.screen_relative.y*0.0025,-0.95,0.39)
	elif e is InputEventKey and e.pressed and e.keycode == KEY_R and not sedang_mengemudi:
		reset_posisi()

func held(key,arrow) -> int:
	return int(Input.is_physical_key_pressed(key) or Input.is_key_pressed(arrow))

func _physics_process(dt):
	if Engine.is_editor_hint():
		return
	var captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var kualitas = get_parent().get_node("Kualitas")
	if sedang_mengemudi:
		return
	var controls: String
	if pakai_gamepad:
		controls = "LS Gerak · RB Lari · A Lompat · RS Kamera · D-Pad↑ Hujan"
		hint.text = "%s  |  D-Pad↓ %s" % [controls, kualitas.indikator]
	else:
		controls = "WASD Gerak · Shift Lari · Spasi Lompat · R Reset · Esc Kursor" if captured else "Klik kiri untuk lanjut"
		hint.text = "%s  |  F3 %s" % [controls, kualitas.indikator]
	var dir = Vector3.ZERO
	var lari = false
	var spasi = false
	if captured:
		dir = rig.basis * Vector3(held(KEY_D,KEY_RIGHT)-held(KEY_A,KEY_LEFT),0,held(KEY_S,KEY_DOWN)-held(KEY_W,KEY_UP)).normalized()
		lari = Input.is_physical_key_pressed(KEY_SHIFT)
		spasi = Input.is_physical_key_pressed(KEY_SPACE)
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
		if absf(rx) > DEADZONE_KAMERA:
			rig.rotation.y -= rx * 2.4 * dt
		if absf(ry) > DEADZONE_KAMERA:
			arm.rotation.x = clampf(arm.rotation.x - ry * 1.8 * dt, -0.95, 0.39)
		if Input.is_joy_button_pressed(joy_id, JOY_BUTTON_RIGHT_SHOULDER) or Input.is_joy_button_pressed(joy_id, JOY_BUTTON_LEFT_STICK) or Input.get_joy_axis(joy_id, JOY_AXIS_TRIGGER_RIGHT) > 0.4:
			lari = true
		if Input.is_joy_button_pressed(joy_id, JOY_BUTTON_A):
			spasi = true
	var laju = LARI if lari else JALAN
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
	if dir.length_squared() > 0:
		model.rotation.y = lerp_angle(model.rotation.y,atan2(-dir.x,-dir.z),1-exp(-14*dt))
	var speed = get_real_velocity().slide(Vector3.UP).length()
	tree.set("parameters/gerak/blend_position",minf(speed,LARI))
	if cam != null:
		var target_fov := 66.0 + clampf((speed - JALAN) / (LARI - JALAN), 0.0, 1.0) * 4.5
		cam.fov = lerpf(cam.fov, target_fov, minf(dt * 6.0, 1.0))
	if di_tanah and speed > 0.25:
		fase_ayun += dt * (9.5 if speed > 2.4 else 6.2)
		rig.position.y = lerpf(rig.position.y, 1.48 + sin(fase_ayun) * (0.022 if speed > 2.4 else 0.012), minf(dt * 12.0, 1.0))
	else:
		rig.position.y = lerpf(rig.position.y, 1.48, minf(dt * 8.0, 1.0))
	model.visible = arm.get_hit_length() > 0.62

func hud():
	var layer = CanvasLayer.new()
	add_child(layer)
	for i in 2:
		var l = Label.new()
		layer.add_child(l)
		var bg = StyleBoxFlat.new()
		bg.bg_color = Color("0a101dd2") if i == 0 else Color("0a101dcc")
		bg.set_corner_radius_all(5)
		bg.border_width_left = 2
		bg.border_width_top = 1
		bg.border_width_right = 1
		bg.border_width_bottom = 1
		bg.border_color = Color("42fff066") if i == 0 else Color("ff963666")
		for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
			bg.set_content_margin(side, (11 if i == 0 else 10) if side < 2 else 5)
		l.add_theme_stylebox_override("normal", bg)
		l.add_theme_font_size_override("font_size", 13 if i == 0 else 11)
		l.add_theme_color_override("font_color", Color("e4f6ff") if i == 0 else Color("d6e2f0"))
		if i == 0:
			l.add_theme_font_override("font", Kit.FONT_CYBER)
			l.text = "BDG  ·  2077"
			l.position = Vector2(18, 18)
		else:
			l.add_theme_font_override("font", Kit.FONT_MONO)
			hint = l
			l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
			l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			l.grow_vertical = Control.GROW_DIRECTION_BEGIN
			l.offset_right = -18
			l.offset_bottom = -18
