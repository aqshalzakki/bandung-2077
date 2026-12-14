extends SceneTree

const MODUL = preload("res://komponen/LaluLintasBraga.tscn")
var gagal := 0

func _initialize() -> void:
	jalankan.call_deferred()

func wajib(syarat: bool, pesan: String) -> void:
	if not syarat:
		gagal += 1
		push_error(pesan)

func jalankan() -> void:
	var arena := Node3D.new()
	root.add_child(arena)
	var kurir := CharacterBody3D.new()
	kurir.name = "Kurir"
	kurir.collision_layer = 2
	var collider := CollisionShape3D.new()
	var kapsul := CapsuleShape3D.new()
	kapsul.radius = 0.42
	kapsul.height = 1.6
	collider.shape = kapsul
	collider.position.y = 0.80
	kurir.add_child(collider)
	arena.add_child(kurir)
	var lintas = MODUL.instantiate()
	lintas.jalur_kurir = NodePath("../Kurir")
	arena.add_child(lintas)
	var kendaraan := get_nodes_in_group("kendaraan_braga")
	wajib(kendaraan.size() == 2, "Grup kendaraan memiliki dua anggota")
	for badan in kendaraan:
		var nama := String(badan.name)
		var awal: float = badan.jarak
		kurir.position = lintas.posisi_rute(awal + 7.0)
		await langkah(240)
		var jarak: float = kurir.position.distance_to(badan.position)
		print(nama, " berhenti=", badan.laju, " jarak=", jarak)
		wajib(badan.jarak > awal + 1.0 and badan.laju < 0.01, nama + " gagal berhenti")
		wajib(jarak > badan.ukuran.z * 0.5 + kapsul.radius + 0.19, nama + " masuk ke kapsul")
		var hasil_berhenti: float = badan.jarak
		kurir.position = Vector3(0, 0, 0)
		await langkah(100)
		wajib(badan.jarak > hasil_berhenti + 1.0, nama + " gagal lanjut")
		print(nama, " lanjut=", badan.laju)

	var angkot = kendaraan[0]
	var motor = kendaraan[1]
	angkot.jarak = 17.0
	motor.jarak = 6.0
	kurir.position = lintas.posisi_rute(24.0)
	await langkah(300)
	var jarak_pusat := fposmod(angkot.jarak - motor.jarak, lintas.PANJANG_RUTE)
	print("Beruntun, laju=", angkot.laju, "/", motor.laju, " jarak=", jarak_pusat)
	wajib(angkot.laju < 0.01 and motor.laju < 0.01, "Kedua kendaraan berhenti berurutan")
	wajib(jarak_pusat >= (angkot.ukuran.z + motor.ukuran.z) * 0.5 + 1.28, "Jarak pusat kurang")
	kurir.position = Vector3(0, 0, 0)
	await langkah(100)
	wajib(angkot.laju > 1.0 and motor.laju > 1.0, "Antrean gagal lanjut")

	var kanan := 0.0
	var kiri := 99.0
	for i in 830:
		var s: float = i * lintas.PANJANG_RUTE / 830.0
		var t: Transform3D = lintas.transformasi_rute(s)
		for sisi in [-1, 1]:
			for ujung in [-1, 1]:
				var p := t * Vector3(sisi * angkot.ukuran.x * 0.5, 0, ujung * angkot.ukuran.z * 0.5)
				kiri = minf(kiri, p.x)
				kanan = maxf(kanan, p.x)
				wajib(p.x > 14.2 and p.x < 21.8 and p.z > -15 and p.z < 29.5, "Keluar aspal")
				if p.z > 6.55 and p.z < 10.25:
					wajib(p.x < 21.075, "Bersinggungan dengan motor parkir")
	print("Sapuan angkot x=", kiri, "..", kanan, "; gagal=", gagal)
	quit(int(gagal > 0))

func langkah(jumlah: int) -> void:
	for i in jumlah:
		await physics_frame
