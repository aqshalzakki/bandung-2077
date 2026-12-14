@tool
extends CharacterBody3D

const Kit = preload("res://bentuk.gd")
const START = Vector3(-0.32,0.01,11.2)
var rig: Node3D
var arm: SpringArm3D
var model = Kit.new()
var phase := 0.0
var boots := []
var hint: Label

func _ready():
	add_child(model)
	costume()
	# Exclude moving geometry from static reflection captures.
	for part in model.find_children("*","VisualInstance3D",true,false):
		part.layers = 2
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
	var m = model
	m.shadow(1.25,0.95)
	m.pill(0,0.82,0,0.31,1.22,"e4dbc6")
	m.pill(0,1.16,-0.07,0.31,0.62,m.INK).scale = Vector3(1,0.52,1)
	m.pill(0,0.93,0,0.35,0.7,"fa542a").scale.y = 0.27
	m.box(0,0.65,0.27,0.52,0.49,0.22,m.INK,0,0.09)
	m.box(0,0.67,0.37,0.43,0.39,0.1,"fa632a",0.28)
	m.words(0,0.71,0.425,"07",0.19)
	m.box(0,0.56,0.425,0.25,0.018,0.02,m.MINT,2)
	m.tube(Vector3(-0.19,1.28,0),Vector3(-0.19,1.51,0),0.014,m.INK)
	m.pill(-0.19,1.51,0,0.032,0.064,m.GOLD,3)
	for s in [-1,1]:
		m.pill(s*0.104,1.17,-0.362,0.024,0.094,m.MINT,2)
		m.box(s*0.304,1.15,0,0.11,0.23,0.21,m.STEEL,0,0.05)
		m.box(s*0.36,1.15,0,0.018,0.12,0.06,m.MINT,1)
		m.pill(s*0.325,0.64,0,0.083,0.36,m.STEEL)
		m.pill(s*0.325,0.49,0,0.09,0.18,m.INK)
		var boot = m.group(Vector3(s*0.14,0,0))
		boot.pill(0,0.22,0,0.084,0.34,m.STEEL)
		boot.box(0,0.086,-0.03,0.2,0.17,0.28,m.INK,0,0.07)
		boot.box(0,0.07,0.099,0.12,0.025,0.022,m.GOLD,1)
		boots.append(boot)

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
	var controls := "WASD   Jalan     /     Mouse   Kamera     /     R   Ulang     /     Esc   Kursor" if captured else "Klik kiri untuk melanjutkan"
	hint.text = "%s     /     F3   %s" % [controls, kualitas.indikator]
	var dir = Vector3.ZERO
	if captured:
		dir = rig.basis * Vector3(held(KEY_D,KEY_RIGHT)-held(KEY_A,KEY_LEFT),0,held(KEY_S,KEY_DOWN)-held(KEY_W,KEY_UP)).normalized()
	velocity.x = move_toward(velocity.x,dir.x*2.8,dt*16)
	velocity.z = move_toward(velocity.z,dir.z*2.8,dt*16)
	velocity.y -= 12*dt
	move_and_slide()
	if dir.length_squared() > 0:
		model.rotation.y = lerp_angle(model.rotation.y,atan2(-dir.x,-dir.z),1-exp(-14*dt))
	var speed = get_real_velocity().slide(Vector3.UP).length()
	phase += speed*dt*6
	for i in 2:
		var t = phase + PI*i
		boots[i].position.z = sin(t)*0.054*speed
		boots[i].position.y = maxf(0,-cos(t))*0.028*speed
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
		l.add_theme_font_size_override("font_size",16 if i==0 else 14)
		if i==0:
			l.add_theme_font_override("font",model.font)
			l.text = "BDG   /   BRAGA      •      2077"
			l.position = Vector2(24,22)
		else:
			hint = l
			l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
			l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			l.grow_vertical = Control.GROW_DIRECTION_BEGIN
			l.offset_right = -24
			l.offset_bottom = -22
