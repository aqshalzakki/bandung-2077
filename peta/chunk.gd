@tool
extends "res://bentuk.gd"
## Dasar chunk peta blockout. Node chunk diletakkan di asal dunia, jadi semua
## angka di skrip chunk adalah koordinat dunia. Bentuk polos, belum didekorasi.

## Massa bangunan polos dengan collision.
func blok(x0: float, x1: float, z0: float, z1: float, tinggi: float, hue := "3a4250"):
	var b = box((x0 + x1) / 2, tinggi / 2, (z0 + z1) / 2, x1 - x0, tinggi, z1 - z0, hue, 0, 0.02)
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.material_override = _material_blok(hue)
	solid((x0 + x1) / 2, tinggi / 2, (z0 + z1) / 2, x1 - x0, tinggi, z1 - z0)

## Massa gedung berteksturnya bata gang (albedo + normal + rough), diberi tint hue.
func _material_blok(hue: String) -> StandardMaterial3D:
	var key := "blok_" + hue
	if not materials.has(key):
		var m: StandardMaterial3D = preload("res://material/Bata.tres").duplicate()
		m.albedo_color = Color(hue).lightened(0.35)
		materials[key] = m
	return materials[key]

## Lantai polos dengan collision; atas di y = atas. Undakan maks 0.08 m
## (kapsul kurir r 0.42 masih naik sampai sekitar 0.12 m).
func lantai(x0: float, x1: float, z0: float, z1: float, atas := 0.0, hue := "2a2f38"):
	var b = box((x0 + x1) / 2, atas - 0.1, (z0 + z1) / 2, x1 - x0, 0.2, z1 - z0, hue, 0, 0.01)
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	solid((x0 + x1) / 2, atas - 0.1, (z0 + z1) / 2, x1 - x0, 0.2, z1 - z0)
	return b

## Collision saja, untuk batas di depan benda latar yang tidak punya collision.
func dinding(x0: float, x1: float, z0: float, z1: float, tinggi := 6.0):
	solid((x0 + x1) / 2, tinggi / 2, (z0 + z1) / 2, x1 - x0, tinggi, z1 - z0)

## Penghalang occlusion culling (BoxOccluder3D), dipasang di dalam massa yang
## benar-benar padat dan sedikit lebih kecil, supaya tidak menyembunyikan benda
## yang sebenarnya terlihat.
func penghalang(x0: float, x1: float, z0: float, z1: float, tinggi: float):
	var o := OccluderInstance3D.new()
	var bentuk := BoxOccluder3D.new()
	bentuk.size = Vector3(x1 - x0 - 0.2, tinggi - 0.1, z1 - z0 - 0.2)
	o.occluder = bentuk
	o.position = Vector3((x0 + x1) / 2, (tinggi - 0.1) / 2, (z0 + z1) / 2)
	add_child(o)

func pasang(scene: PackedScene, pos: Vector3, yaw := 0.0, isi := {}) -> Node3D:
	var node: Node3D = scene.instantiate()
	for k in isi:
		node.set(k, isi[k])
	node.position = pos
	node.rotation.y = yaw
	add_child(node)
	return node
