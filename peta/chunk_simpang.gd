@tool
extends "res://peta/chunk.gd"
## Chunk Simpang Cikapundung (x -8..27, z -27..-15). Visual simpang ada di
## komponen Simpang (dibuat gang.gd); chunk ini menambah lantai berpijak, batas
## utara di depan gedung latar, blok barat gang, dan penutup jalan di kedua ujung.

const PAGAR = preload("res://komponen/PagarProyek.tscn")
const BARIKADE = preload("res://komponen/Barikade.tscn")

func _ready():
	# Collision saja: visual aspal dan trotoar sudah ada di Simpang.
	solid(9.5, -0.1, -19.5, 35, 0.2, 9)  # jalan, atas y 0
	solid(9.5, -0.02, -25.5, 35, 0.2, 3)  # trotoar, atas y 0.08 (visual 0.12)
	dinding(-8, 27, -27.3, -26.9)  # depan gedung latar (tanpa collision)
	blok(-9.5, -2.55, -15, 15, 9)  # massa bangunan di balik toko kiri gang
	pasang(PAGAR, Vector3(-7, 0, -15), PI / 2, {"panjang": 11.9, "tulisan": "PROYEK MRT"})
	pasang(BARIKADE, Vector3(26, 0, -26.9), -PI / 2, {"panjang": 11.9})
