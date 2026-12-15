@tool
extends Node3D

const Kit = preload("res://bentuk.gd")
const I = Kit.INK
const S = Kit.STEEL
const A = Kit.GOLD
const C = Kit.MINT
const P = Kit.PINK
const W = Kit.IVORY
const ASPAL = preload("res://material/Aspal.tres")
const BETON = preload("res://material/Beton.tres")
const TOKO = preload("res://komponen/Toko.tscn")
const PAPAN_NEON = preload("res://komponen/PapanNeon.tscn")
const GEROBAK = preload("res://komponen/Gerobak.tscn")
const KABEL_LAMPU = preload("res://komponen/KabelLampu.tscn")
const GERBANG = preload("res://komponen/Gerbang.tscn")
const SIMPANG = preload("res://komponen/Simpang.tscn")
var k = Kit.new()
var detail = preload("res://komponen/DetailGang.tscn").instantiate()


@export_group("Permukaan bercahaya")
## Warna permukaan dan huruf. Warna sorot diatur terpisah pada node Lampu.
@export_color_no_alpha var cyan := Color("25ddff"):
	set(value):
		cyan = value
		update_palette()
## Warna permukaan dan huruf. Warna sorot diatur terpisah pada node Lampu.
@export_color_no_alpha var magenta := Color("ff39bb"):
	set(value):
		magenta = value
		update_palette()
## Warna permukaan dan huruf. Warna sorot diatur terpisah pada node Lampu.
@export_color_no_alpha var hangat := Color("ffad56"):
	set(value):
		hangat = value
		update_palette()
## Pengali emisi gang, tanpa mengubah energi lampu atau warna kurir.
@export_range(0.0, 2.0, 0.01) var emisi := 0.85:
	set(value):
		emisi = value
		update_palette()

func update_palette():
	if not is_instance_valid(k):
		return
	var colors = {C:cyan, P:magenta, A:hangat}
	for mat in Kit.materials.values():
		if mat.emission_enabled:
			var hue = mat.get_meta("hue")
			mat.albedo_color = colors.get(hue,Color(hue))
			mat.emission = mat.albedo_color
			mat.emission_energy_multiplier = mat.get_meta("energy") * emisi
	for label in find_children("*","Label3D",true,false):
		if label.has_meta("hue"):
			var hue = label.get_meta("hue")
			label.modulate = colors.get(hue,Color(hue))

# Gang dirakit dari scene di komponen/. Kit k hanya untuk jalan dan tembok samping.
func _ready():
	add_child(k)
	detail.name = "Detail"
	add_child(detail)
	street()
	for s in [-1,1]:
		k.solid(s*2.25,5,0,0.5,10,30)
		for j in 6:
			shop(Vector3(s*2,0,12.5-5*j),-s*PI/2,j+(6 if s>0 else 0))
		if s > 0:
			var gerbang = GERBANG.instantiate()
			gerbang.terbuka = true  # jalan pulang dari gang kedua
			place(gerbang,Vector3(0,0,15),PI)
	place(SIMPANG.instantiate(),Vector3(0,0,-15)).name = "SimpangCikapundung"
	place(GEROBAK.instantiate(),Vector3(1.15,0,8.85),-0.16)
	signboard(-1,8.45,"KOPI",C)
	signboard(1,5.2,"CUCI",P)
	signboard(-1,0.2,"RADIO",A)
	signboard(1,-4.9,"BUKU",C)
	signboard(-1,-9.8,"MIE",P)
	for z in [8,1,-6,-12]:
		place(KABEL_LAMPU.instantiate(),Vector3(0,0,z))
	detail.build()
	detail.cables()
	update_palette()
	if not Engine.is_editor_hint():
		batch_mesh_statis(k, true)

func place(node: Node3D, pos: Vector3, yaw := 0.0) -> Node3D:
	node.position = pos
	node.rotation.y = yaw
	add_child(node)
	return node

func street():
	k.solid(0,-0.15,0,4,0.3,30)
	k.box(0,-0.19,0,4.2,0.3,30,I)
	k.box(0,-0.05,0,3.19,0.1,30,S,0,0.011).material_override = ASPAL
	for j in 30:
		for s in [-1,1]:
			k.box(s*1.8,-0.04,14.5-j,0.4,0.09,0.99,S).material_override = BETON
			k.box(s*1.52,0.002,14.5-j,0.025,0.005,0.89,"e6ad47")
			if j%5==2:
				for n in 9:
					k.box(s*1.76,0.005,14.18-j+n*0.08,0.22,0.006,0.039,I)
	for z in [6,-4,-10]:
		for s in [-1,1]:
			for j in 2:
				k.box(s*0.14,0.003,z+j*0.23,0.32,0.004,0.05,"d7be7e").rotation.y = -s*0.48

# Isi 12 toko gang. Toko 1, 4, 7, 10 memakai rolling door.
func shop(pos: Vector3, yaw: float, j: int):
	var toko = TOKO.instantiate()
	toko.name = "Toko%02d" % (j+1)
	toko.nomor = j+1
	toko.neon = [A,C,P,A,C,P,P,A,P,C,C,A][j]
	toko.warna_tembok = ["485264","245061","603951","374058"][j%4]
	toko.judul = ["BENGKEL","KOPI BRAGA","SERVIS • 24","RADIO","WARUNG","BAKMI","APOTEK","DAPUR EMA","LAUNDRY","STUDIO","BUKU BEKAS","CILOK"][j]
	toko.tinggi = 10 + j%3*2
	toko.beton = j%3 == 2
	toko.kanopi = 0.72 if j%2 else 0.52
	if j%3 == 0:
		toko.pintu_lipat = ["BUBUT CIKAPUNDUNG","GELOMBANG BRAGA","RACIK PRIANGAN","RUPA CIBADAK"][floori(j / 3.0)]
		toko.cat_pintu_lipat = ["789794","ac8067","9b9a67","8290a9"][floori(j / 3.0)]
	if j == 5:
		toko.papan_etalase = "MIE KOCOK"
		toko.keterangan_etalase = "DAPUR  •  BRAGA"
	toko.detail = detail
	place(toko,pos,yaw)
	if not Engine.is_editor_hint():
		batch_mesh_statis(toko)
		for nama in ["Tembok", "Pintu", "RollingDoor"]:
			var bagian := toko.get_node_or_null(nama) as Node3D
			if bagian != null:
				batch_mesh_statis(bagian)

## Mesh Kit yang berulang memakai material, transform, layer dan bayangan
## yang sama. Simpan batch per toko atau per 10 m agar culling tetap lokal.
func batch_mesh_statis(induk: Node3D, per_ruas := false) -> void:
	var kelompok := {}
	for anak in induk.get_children():
		var mesh := anak as MeshInstance3D
		if mesh == null or mesh.mesh == null or mesh.material_override == null:
			continue
		var ruas := floori((mesh.position.z + 15.0) / 10.0) if per_ruas else 0
		var kunci := [mesh.mesh, mesh.material_override, mesh.layers, mesh.cast_shadow, ruas]
		if not kelompok.has(kunci):
			kelompok[kunci] = []
		kelompok[kunci].append(mesh)
	for ulang in kelompok.values():
		if ulang.size() < 3:
			continue
		var contoh: MeshInstance3D = ulang[0]
		var data := MultiMesh.new()
		data.transform_format = MultiMesh.TRANSFORM_3D
		data.mesh = contoh.mesh
		data.instance_count = ulang.size()
		for i in ulang.size():
			data.set_instance_transform(i, ulang[i].transform)
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = data
		batch.material_override = contoh.material_override
		batch.layers = contoh.layers
		batch.cast_shadow = contoh.cast_shadow
		induk.add_child(batch)
		for mesh: MeshInstance3D in ulang:
			mesh.free()

func signboard(s,z,caption,hue):
	var papan = PAPAN_NEON.instantiate()
	papan.teks = caption
	papan.neon = hue
	papan.sisi = s
	place(papan,Vector3(s*1.19,3.55,z))
