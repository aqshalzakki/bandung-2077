@tool
extends CharacterBody3D

const Kit = preload("res://bentuk.gd")
const START = Vector3(-0.32,0.01,11.2)
const HEROINE = preload("res://assets/characters/heroine_game.glb")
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
var model = Kit.new()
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
const MENDARAT = 0.5333 # durasi klip lompat_mendarat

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
	var cam = Camera3D.new()
	cam.fov = 66
	cam.near = 0.035
	arm.add_child(cam)
	cam.current = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud()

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
	if e.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rig.rotation.y -= e.screen_relative.x * 0.0025
		arm.rotation.x = clampf(arm.rotation.x-e.screen_relative.y*0.0025,-0.95,0.39)
	elif e is InputEventKey and e.pressed and e.keycode == KEY_R:
		position = START
		velocity = Vector3.ZERO
		rig.rotation.y = 0
		arm.rotation.x = -0.07
		model.rotation.y = 0

func held(key,arrow) -> int:
	return int(Input.is_physical_key_pressed(key) or Input.is_key_pressed(arrow))

func _physics_process(dt):
	if Engine.is_editor_hint():
		return
	var captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var kualitas = get_parent().get_node("Kualitas")
	var controls := "WASD Jalan  /  Shift Lari  /  Spasi Lompat  /  Mouse Kamera  /  R Ulang  /  Esc Kursor" if captured else "Klik kiri untuk melanjutkan"
	hint.text = "%s  /  F3 %s" % [controls, kualitas.indikator]
	var dir = Vector3.ZERO
	var lari = false
	var spasi = false
	if captured:
		dir = rig.basis * Vector3(held(KEY_D,KEY_RIGHT)-held(KEY_A,KEY_LEFT),0,held(KEY_S,KEY_DOWN)-held(KEY_W,KEY_UP)).normalized()
		lari = Input.is_physical_key_pressed(KEY_SHIFT)
		spasi = Input.is_physical_key_pressed(KEY_SPACE)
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
	if playback.get_current_node() == "lompat_mendarat":
		mendarat += dt
	# lanjut jalan tanpa menunggu bangkit penuh; kalau diam, tunggu klip hampir habis
	bangkit = mendarat > MENDARAT - 0.25 or (dir.length_squared() > 0 and mendarat > 0.12)
	if dir.length_squared() > 0:
		model.rotation.y = lerp_angle(model.rotation.y,atan2(-dir.x,-dir.z),1-exp(-14*dt))
	var speed = get_real_velocity().slide(Vector3.UP).length()
	tree.set("parameters/gerak/blend_position",minf(speed,LARI))
	model.visible = arm.get_hit_length() > 0.62

func hud():
	var layer = CanvasLayer.new()
	add_child(layer)
	for i in 2:
		var l = Label.new()
		layer.add_child(l)
		var bg = StyleBoxFlat.new()
		bg.bg_color = Color("101829dc")
		bg.set_corner_radius_all(7)
		bg.border_width_left = 4
		bg.border_color = Color(Kit.MINT if i==0 else Kit.GOLD)
		for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
			bg.set_content_margin(side,14 if side<2 else 10)
		l.add_theme_stylebox_override("normal",bg)
		l.add_theme_font_size_override("font_size",16 if i==0 else 13)
		if i==0:
			l.add_theme_font_override("font",Kit.FONT_CYBER)
			l.text = "BDG   /   BRAGA      •      2077"
			l.position = Vector2(24,22)
		else:
			l.add_theme_font_override("font",Kit.FONT_MONO)
			hint = l
			l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
			l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			l.grow_vertical = Control.GROW_DIRECTION_BEGIN
			l.offset_right = -24
			l.offset_bottom = -22
