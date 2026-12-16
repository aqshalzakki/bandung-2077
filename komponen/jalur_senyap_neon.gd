extends Node3D
## Kotak utilitas rendah pada bahu/trotoar timur; tidak mengganti bangunan.
## Badan setinggi 1,25 m memutus LOS pada crouch, kepala berdiri tetap terlihat.
@export var posisi_x := 21.95
@export var z_awal := -13.5
@export var jumlah := 10
@export var panjang := 3.0
@export var tinggi := 1.25
var collision: Array[StaticBody3D] = []
var _status_aktif := false

func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("354a51")
	material.metallic = 0.45
	material.roughness = 0.75
	var mat_tepi := StandardMaterial3D.new()
	mat_tepi.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_tepi.albedo_color = Color("6f9792")
	for i in jumlah:
		var badan := StaticBody3D.new()
		badan.name = "KotakUtilitas%d" % i
		badan.position = Vector3(posisi_x, 0.08 + tinggi * 0.5, z_awal + (i + 0.5) * panjang)
		add_child(badan)
		collision.append(badan)
		var mesh := MeshInstance3D.new()
		var kotak := BoxMesh.new()
		kotak.size = Vector3(0.18, tinggi, panjang - 0.05)
		mesh.mesh = kotak
		mesh.material_override = material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		badan.add_child(mesh)
		var tutup := MeshInstance3D.new()
		var bilah := BoxMesh.new()
		bilah.size = Vector3(0.21, 0.035, panjang - 0.05)
		tutup.mesh = bilah
		tutup.position.y = tinggi * 0.5 - 0.02
		tutup.material_override = mat_tepi
		tutup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		badan.add_child(tutup)
		if i % 3 == 0:
			for sisi in [-1.0, 1.0]:
				var label := Label3D.new()
				label.text = "JARINGAN BRAGA\nPANEL SERVIS 07"
				label.position = Vector3(sisi * 0.095, 0.12, 0.0)
				label.rotation.y = sisi * PI * 0.5
				label.pixel_size = 0.002
				label.modulate = Color("b5cbc6")
				badan.add_child(label)
		var bentuk := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = kotak.size
		bentuk.shape = box
		badan.add_child(bentuk)
	for z in [17.5, -14.5]:
		var label := Label3D.new()
		label.text = "AKSES SERVIS →\nTAHAN CTRL / LB // MENGENDAP"
		label.position = Vector3(22.8, 1.8, z)
		label.pixel_size = 0.0024
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color("a7d8cb")
		add_child(label)
	atur_aktif(false)

func atur_aktif(aktif: bool) -> void:
	visible = aktif
	for badan in collision:
		badan.collision_layer = 1 if aktif else 0
	if _status_aktif != aktif:
		_status_aktif = aktif
		if is_inside_tree():
			get_tree().call_group("navigasi_braga", "rebake")
