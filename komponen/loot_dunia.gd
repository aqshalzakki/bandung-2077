extends Node3D
## Objek loot 3D di dunia: animasi pop-arc, pilar cahaya rarity, putaran,
## label nama saat dekat, auto-pickup, dan suara drop/pickup berbeda per tier.

const SFX_DROP := preload("res://assets/audio/senjata/loot_drop.ogg")
const SFX_EPIK := preload("res://assets/audio/senjata/loot_epik.ogg")
const SFX_AMBIL := preload("res://assets/audio/senjata/loot_ambil.ogg")

var item: Dictionary = {}
var vel := Vector3.ZERO
var y_lantai := 0.05
var mendarat := false
var diambil := false
var waktu := 0.0

var visual: Node3D
var pilar: MeshInstance3D
var label_3d: Label3D
var kurir: CharacterBody3D

func inisialisasi(data_item: Dictionary, pos_awal: Vector3, arah_lontar: Vector3) -> void:
	item = data_item
	global_position = pos_awal + Vector3(0.0, 0.75, 0.0)
	y_lantai = maxf(0.04, pos_awal.y + 0.04)
	var a := arah_lontar
	a.y = 0.0
	if a.length_squared() < 0.01:
		a = Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
	vel = a.normalized() * randf_range(1.6, 2.8) + Vector3(0.0, randf_range(3.8, 4.8), 0.0)

func _ready() -> void:
	add_to_group("loot_dunia")
	kurir = get_tree().current_scene.find_child("Kurir", true, false) as CharacterBody3D
	bangun_visual()
	_bunyikan_drop()

func _warna_item() -> Color:
	return Color(str(item.get("warna_hex", "39E58C")))

func bangun_visual() -> void:
	var warna := _warna_item()
	var tier := str(item.get("tier", "UMUM"))
	var tinggi_pilar := 3.1 if tier == "LEGENDARIS" else (2.5 if tier == "EPIK" else (1.9 if tier == "LANGKA" else 1.45))

	visual = Node3D.new()
	add_child(visual)

	# Kotak/kapsul loot bercahaya
	var badan := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var kat := str(item.get("kategori", ""))
	bm.size = Vector3(0.28, 0.14, 0.18) if kat == "SENJATA" else (Vector3(0.18, 0.18, 0.18) if kat == "CYBERWARE" else Vector3(0.20, 0.10, 0.14))
	badan.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("161c26")
	mat.metallic = 0.65
	mat.roughness = 0.3
	mat.emission_enabled = true
	mat.emission = warna
	mat.emission_energy_multiplier = 2.4
	badan.material_override = mat
	badan.position.y = 0.18
	badan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.add_child(badan)

	# Pilar cahaya vertikal rarity (tanpa lampu dinamis -> ramah 60+ FPS)
	pilar = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.028 if tier in ["EPIK", "LEGENDARIS"] else 0.018
	cm.bottom_radius = 0.095 if tier in ["EPIK", "LEGENDARIS"] else 0.065
	cm.height = tinggi_pilar
	cm.radial_segments = 8
	pilar.mesh = cm
	var mat_p := StandardMaterial3D.new()
	mat_p.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_p.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_p.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat_p.albedo_color = Color(warna.r, warna.g, warna.b, 0.55 if tier in ["EPIK", "LEGENDARIS"] else 0.36)
	mat_p.cull_mode = BaseMaterial3D.CULL_DISABLED
	pilar.material_override = mat_p
	pilar.position.y = tinggi_pilar * 0.5
	pilar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pilar)

	# Label mengambang saat dekat
	label_3d = Label3D.new()
	label_3d.text = "[%s] %s" % [tier, str(item.get("nama", "LOOT"))]
	label_3d.modulate = warna
	label_3d.outline_size = 6
	label_3d.pixel_size = 0.0045
	label_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label_3d.position.y = 0.72
	label_3d.visible = false
	add_child(label_3d)

func _bunyikan_drop() -> void:
	var tier := str(item.get("tier", "UMUM"))
	var p := AudioStreamPlayer.new()
	p.stream = SFX_EPIK if tier in ["EPIK", "LEGENDARIS"] else SFX_DROP
	p.volume_db = -4.0 if tier in ["EPIK", "LEGENDARIS"] else -8.0
	p.pitch_scale = 1.15 if tier == "LEGENDARIS" else (1.0 if tier == "EPIK" else randf_range(0.95, 1.08))
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

func _physics_process(dt: float) -> void:
	if diambil:
		return
	waktu += dt
	if not mendarat:
		vel.y -= 14.0 * dt
		global_position += vel * dt
		if global_position.y <= y_lantai:
			global_position.y = y_lantai
			if vel.y < -2.0:
				vel.y = -vel.y * 0.28
				vel.x *= 0.45
				vel.z *= 0.45
			else:
				mendarat = true
				vel = Vector3.ZERO
	if visual != null:
		visual.rotation.y += dt * 2.2
		visual.position.y = sin(waktu * 3.8) * 0.05 if mendarat else 0.0

	if kurir == null or not is_instance_valid(kurir):
		return
	var d := global_position.distance_to(kurir.global_position)
	if label_3d != null:
		label_3d.visible = mendarat and d < 5.5
	if mendarat and d < 1.55 and not bool(kurir.get("sedang_mengemudi")):
		ambil()

func ambil() -> void:
	if diambil:
		return
	diambil = true
	var rpg: Node = kurir.get("data_rpg") as Node if kurir != null else null
	if rpg != null and rpg.has_method("tambah_ke_tas"):
		rpg.call("tambah_ke_tas", item)
	# Suara pickup
	var p := AudioStreamPlayer.new()
	p.stream = SFX_AMBIL
	p.volume_db = -5.0
	get_tree().current_scene.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	# Toast HUD
	var tier := str(item.get("tier", "UMUM"))
	var teks := "+ [%s] %s" % [tier, str(item.get("nama", "ITEM"))]
	for h in get_tree().get_nodes_in_group("hud_cyber"):
		if h.has_method("tampilkan_toast"):
			h.call("tampilkan_toast", teks, _warna_item())
	queue_free()
