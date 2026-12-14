@tool
extends "res://peta/chunk.gd"
## Chunk Gang Kedua (x -6..12, z 15..20): dari Jalan Braga ke barat sampai
## pelataran di luar gerbang BANDUNG, lalu masuk lagi ke gang awal. Dinding utara
## = blok antara (chunk Jalan Braga) dan blok barat (chunk Simpang); dinding selatan
## = menara di belakang gerbang dan blok selatan gang kedua.

const BARIKADE = preload("res://komponen/Barikade.tscn")
const LAMPU_JALAN = preload("res://komponen/LampuJalan.tscn")

func _ready():
	lantai(-6.5, 12, 15, 20.2, 0.0, "2a2f38")
	pasang(BARIKADE, Vector3(-6, 0, 20.2), PI / 2, {"panjang": 5.2})
	pasang(LAMPU_JALAN, Vector3(9, 0, 19.25), PI)
	pasang(LAMPU_JALAN, Vector3(-4.6, 0, 19.75), PI)
