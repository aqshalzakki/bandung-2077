extends Node3D
## Pengelola efek gore bergaya cyberpunk (partikel semburan darah, genangan basah
## mengilap di aspal/trotoar, dan SFX benturan NPC) dengan object pooling ringan.

const SHADER_DARAH := preload("res://material/darah.gdshader")
const SUARA_TABRAK_NPC := preload("res://assets/audio/braga/tabrak_npc.ogg")

const JUMLAH_PARTIKEL := 4
const JUMLAH_GENANGAN := 24
const JUMLAH_AUDIO := 2

var kolam_partikel: Array[GPUParticles3D] = []
var indeks_partikel := 0
var kolam_genangan: Array[Dictionary] = []
var indeks_genangan := 0
var kolam_audio: Array[AudioStreamPlayer3D] = []
var indeks_audio := 0
var jumlah_pemicu := 0
var kualitas: Node

static func dapatkan(asal: Node) -> Node:
	if asal == null or asal.get_tree() == null:
		return null
	var ada := asal.get_tree().get_first_node_in_group("efek_gore")
	if ada != null:
		return ada
	var baru := Node3D.new()
	baru.set_script(preload("res://komponen/efek_gore.gd"))
	baru.name = "EfekGore"
	var induk := asal.get_tree().current_scene
	if induk == null:
		induk = asal.get_tree().root
	induk.add_child(baru)
	return baru

func _ready() -> void:
	add_to_group("efek_gore")
	kualitas = get_parent().get_node_or_null("Kualitas")

	# 4 pool GPUParticles3D semburan darah (tetesan bulat kecil halus)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.065, 0.065)
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.62, 0.025, 0.04, 0.88), Color(0.35, 0.008, 0.015, 0.50), Color(0.20, 0.0, 0.005, 0.0)])
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var tex_tetes := GradientTexture2D.new()
	tex_tetes.width = 32
	tex_tetes.height = 32
	tex_tetes.fill = GradientTexture2D.FILL_RADIAL
	tex_tetes.fill_from = Vector2(0.5, 0.5)
	tex_tetes.fill_to = Vector2(0.95, 0.5)
	tex_tetes.gradient = grad
	var mat_partikel := StandardMaterial3D.new()
	mat_partikel.albedo_texture = tex_tetes
	mat_partikel.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_partikel.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat_partikel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad.material = mat_partikel

	for i in JUMLAH_PARTIKEL:
		var gp := GPUParticles3D.new()
		gp.name = "SemburanDarah_%d" % i
		gp.amount = 12
		gp.lifetime = 0.38
		gp.one_shot = true
		gp.explosiveness = 0.92
		gp.emitting = false
		gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0, 0.65, 0.5)
		pm.spread = 52.0
		pm.initial_velocity_min = 1.6
		pm.initial_velocity_max = 4.2
		pm.gravity = Vector3(0, -12.5, 0)
		pm.scale_min = 0.55
		pm.scale_max = 1.15
		gp.process_material = pm
		gp.draw_pass_1 = quad
		add_child(gp)
		kolam_partikel.append(gp)

	# 24 pool decal genangan darah mengilap dengan 1 material bersama
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.95, 0.95)
	var mat_darah := ShaderMaterial.new()
	mat_darah.shader = SHADER_DARAH

	for i in JUMLAH_GENANGAN:
		var mi := MeshInstance3D.new()
		mi.name = "GenanganDarah_%d" % i
		mi.mesh = plane
		mi.material_override = mat_darah
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		mi.layers = 2
		add_child(mi)
		kolam_genangan.append({
			"node": mi,
			"aktif": false,
			"umur": 0.0,
			"skala_target": 1.0,
		})

	# 2 pool AudioStreamPlayer3D agar benturan beruntun tidak saling memotong
	for i in JUMLAH_AUDIO:
		var ap := AudioStreamPlayer3D.new()
		ap.name = "SuaraTabrakNPC_%d" % i
		ap.stream = SUARA_TABRAK_NPC
		ap.unit_size = 4.5
		ap.max_distance = 22.0
		add_child(ap)
		kolam_audio.append(ap)

func tinggi_lantai(pos: Vector3) -> float:
	var di_trotoar_braga := ((pos.x >= 12.0 and pos.x <= 14.0) or (pos.x >= 22.0 and pos.x <= 24.0)) \
		and pos.z >= -15.0 and pos.z <= 30.5
	return 0.094 if di_trotoar_braga else 0.014

func picu_tabrak_npc(pos: Vector3, vel_kendaraan: Vector3, intensitas := 0.5, berdarah := true) -> void:
	jumlah_pemicu += 1
	var kuat := clampf(intensitas, 0.20, 1.0)
	if berdarah and efek_darah_diizinkan():
		if not kolam_partikel.is_empty():
			var gp := kolam_partikel[indeks_partikel]
			indeks_partikel = (indeks_partikel + 1) % kolam_partikel.size()
			gp.global_position = pos
			gp.amount_ratio = clampf(lerpf(0.40, 0.95, kuat), 0.35, 1.0)
			var arah_v := vel_kendaraan
			arah_v.y = 0.0
			var arah := (arah_v.normalized() * 0.75 + Vector3.UP * 0.55).normalized() if arah_v.length_squared() > 0.01 else Vector3.UP
			var pm := gp.process_material as ParticleProcessMaterial
			if pm != null:
				pm.direction = arah
			gp.restart()
			gp.show()
			gp.emitting = true

		tambah_genangan(pos, lerpf(0.45, 0.85, kuat))

	if not kolam_audio.is_empty():
		var ap := kolam_audio[indeks_audio]
		indeks_audio = (indeks_audio + 1) % kolam_audio.size()
		ap.global_position = pos
		ap.volume_db = lerpf(-24.0, -16.0, kuat)
		ap.pitch_scale = randf_range(0.90, 1.12)
		ap.play()

func tambah_genangan(pos: Vector3, skala := 1.0) -> void:
	if not efek_darah_diizinkan() or kolam_genangan.is_empty():
		return
	var slot := kolam_genangan[indeks_genangan]
	indeks_genangan = (indeks_genangan + 1) % kolam_genangan.size()
	var mi: MeshInstance3D = slot["node"]
	mi.global_position = Vector3(pos.x, tinggi_lantai(pos), pos.z)
	mi.rotation = Vector3(0.0, randf_range(0.0, TAU), 0.0)
	mi.set_instance_shader_parameter("benih", randf())
	mi.set_instance_shader_parameter("pudar", 1.0)
	mi.scale = Vector3.ONE * 0.25
	mi.visible = true
	slot["skala_target"] = skala * randf_range(0.85, 1.25)
	slot["umur"] = 0.0
	slot["aktif"] = true

func efek_darah_diizinkan() -> bool:
	return kualitas == null or bool(kualitas.get("darah_aktif"))

func bersihkan_darah() -> void:
	for gp in kolam_partikel:
		gp.emitting = false
		gp.hide()
		gp.restart()
		gp.emitting = false
	for slot in kolam_genangan:
		slot["aktif"] = false
		slot["node"].hide()

func jumlah_genangan_aktif() -> int:
	var n := 0
	for slot in kolam_genangan:
		if bool(slot["aktif"]):
			n += 1
	return n

func _process(dt: float) -> void:
	for slot in kolam_genangan:
		if not bool(slot["aktif"]):
			continue
		var umur := float(slot["umur"]) + dt
		slot["umur"] = umur
		var mi: MeshInstance3D = slot["node"]
		var target := float(slot["skala_target"])
		if umur < 0.55:
			var t := smoothstep(0.0, 0.55, umur)
			mi.scale = Vector3.ONE * lerpf(0.25, target, t)
		else:
			mi.scale = Vector3.ONE * target
		if umur >= 18.0:
			var p := clampf(1.0 - (umur - 18.0) / 4.0, 0.0, 1.0)
			mi.set_instance_shader_parameter("pudar", p)
			if umur >= 22.0:
				mi.visible = false
				slot["aktif"] = false
