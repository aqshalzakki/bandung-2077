extends RigidBody3D
## Proksi fisika untuk kendaraan lalu lintas yang ditabrak: bodi kinematik/visual tetap milik pemanggil,
## proksi ini yang terpental, berguling, dan bertumbukan (massa, titik tumbuk, gesekan) lalu
## pemanggil menyalin `global_transform`-nya tiap frame. Tidak punya mesh sendiri.

const BATAS_UMUR := 16.0
var umur := 0.0

## Buat proksi di `tf` (asal = telapak ban), kotak tumbuk `ukuran` (lebar, tinggi, panjang).
static func buat(induk: Node, tf: Transform3D, ukuran: Vector3, massa: float, vel: Vector3) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.set_script(load("res://komponen/bangkai_kendaraan.gd"))
	rb.name = "BangkaiKendaraan"
	rb.mass = massa
	rb.collision_layer = 1
	rb.collision_mask = 1
	rb.continuous_cd = true
	rb.linear_damp = 0.05
	rb.angular_damp = 0.45
	rb.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	rb.center_of_mass = Vector3(0.0, ukuran.y * 0.30, 0.0)
	var bahan := PhysicsMaterial.new()
	bahan.friction = 0.85
	bahan.bounce = 0.12
	rb.physics_material_override = bahan
	var bentuk := CollisionShape3D.new()
	var kotak := BoxShape3D.new()
	kotak.size = ukuran
	bentuk.shape = kotak
	bentuk.position = Vector3(0.0, ukuran.y * 0.5 + 0.05, 0.0)
	rb.add_child(bentuk)
	induk.add_child(rb)
	rb.global_transform = tf
	rb.linear_velocity = vel
	return rb

## Pertukaran momentum tumbukan hampir plastis dengan restitusi `e`, diterapkan pada proksi (dan lawan bila RigidBody).
## Mengembalikan kecepatan relatif sepanjang normal (m/s).
static func tumbukan(rb: RigidBody3D, lawan: RigidBody3D, titik: Vector3, e := 0.25) -> float:
	var n := rb.global_position - lawan.global_position
	n.y = 0.0
	n = n.normalized() if n.length_squared() > 0.0001 else Vector3.FORWARD
	var v_rel := lawan.linear_velocity - rb.linear_velocity
	var vn := v_rel.dot(n)
	if vn <= 0.0:
		return 0.0
	var mu := rb.mass * lawan.mass / (rb.mass + lawan.mass)
	var j := (1.0 + e) * mu * vn
	rb.apply_impulse(n * j, titik - rb.global_position)
	lawan.apply_impulse(-n * j, titik - lawan.global_position)
	return vn

func _physics_process(dt: float) -> void:
	umur += dt

func sudah_diam() -> bool:
	return umur > 2.0 and linear_velocity.length_squared() < 0.04 and angular_velocity.length_squared() < 0.04
