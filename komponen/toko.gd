@tool
extends "res://bentuk.gd"
## Satu toko selebar 5 m: Tembok + Pintu + RollingDoor atau etalase kaca, papan nama,
## kanopi bergaris, dan props gang (DetailGang). x lokal sepanjang tembok,
## z lokal 0 = muka bata, z+ ke arah jalan.

const TEMBOK = preload("res://komponen/Tembok.tscn")
const PINTU = preload("res://komponen/Pintu.tscn")
const ROLLING_DOOR = preload("res://komponen/RollingDoor.tscn")
const DETAIL = preload("res://komponen/DetailGang.tscn")

## Nomor di pintu. Juga menentukan seed props dan pola jendela.
@export var nomor := 1
@export var judul := "TOKO"
@export var neon := GOLD
@export var warna_tembok := "485264"
@export var tinggi := 10.0
@export var beton := false
@export var kanopi := 0.52
## Isi untuk memasang rolling door; kosong = etalase kaca.
@export var pintu_lipat := ""
@export var cat_pintu_lipat := "789794"
## Papan di etalase (mis. "MIE KOCOK"); kaca etalase jadi redup.
@export var papan_etalase := ""
@export var keterangan_etalase := ""

## Pengumpul props bersama. Kosong = toko membuat DetailGang sendiri.
var detail: Node3D
static var mat_kanopi_basah: StandardMaterial3D

func material_kanopi_basah() -> StandardMaterial3D:
	if mat_kanopi_basah == null:
		mat_kanopi_basah = paint(INK).duplicate() as StandardMaterial3D
		mat_kanopi_basah.roughness = 0.30
		mat_kanopi_basah.metallic_specular = 0.80
		mat_kanopi_basah.clearcoat_enabled = true
		mat_kanopi_basah.clearcoat = 0.78
		mat_kanopi_basah.clearcoat_roughness = 0.12
	return mat_kanopi_basah

func _ready():
	var j := nomor - 1
	var tembok = TEMBOK.instantiate()
	tembok.tinggi = tinggi
	tembok.warna = warna_tembok
	tembok.beton = beton
	tembok.pola = j
	add_child(tembok)
	solid(0, 1.32, 0.09, 4.98, 2.64, 0.18)
	var pintu = PINTU.instantiate()
	pintu.nomor = nomor
	pintu.neon = neon
	pintu.position = Vector3(-1.3, 0, 0)
	add_child(pintu)
	box(0.72, 1.36, 0.06, 2.34, 1.58, 0.15, INK)
	if pintu_lipat != "":
		var lipat = ROLLING_DOOR.instantiate()
		lipat.nama = pintu_lipat
		lipat.cat = cat_pintu_lipat
		lipat.position = Vector3(0.72, 0, 0)
		add_child(lipat)
	else:
		etalase()
	box(0.72, 2.39, 0.08, 2.35, 0.39, 0.16, INK)
	for sy in [-0.195, 0.195]:
		box(0.72, 2.39 + sy, 0.09, 2.37, 0.028, 0.18, STEEL, 0, 0.006)
	huruf_timbul(0.72, 2.39, 0.174, judul, minf(0.23, 2.05 / maxf(1.0, judul.length() * 0.50)), IVORY, FONT_PAPAN, 0.034, 0.35)
	# Kanopi bergaris yang menjorok ke gang.
	solid(0, 2.83, kanopi / 2, 3.97, 0.28, kanopi)
	var atap_kanopi := box(0, 2.86, kanopi / 2, 3.98, 0.14, kanopi, INK)
	atap_kanopi.rotation.x = 0.16
	atap_kanopi.material_override = material_kanopi_basah()
	for n in 14:
		box(-1.82 + n * 0.28, 2.76, kanopi, 0.28, 0.17, 0.065, warna_tembok if n % 2 else STEEL)
	box(0, 2.69, kanopi, 3.87, 0.022, 0.07, neon, 3)
	if detail == null:
		detail = DETAIL.instantiate()
		add_child(detail)
		detail.shop(self, j)
		detail.build()
	else:
		detail.shop(self, j)

func etalase():
	for n in 4:
		if papan_etalase != "":
			box(-0.09 + n * 0.54, 1.36, 0.13, 0.5, 1.38, 0.05, "783f60", 0.10)
		else:
			box(-0.09 + n * 0.54, 1.36, 0.13, 0.5, 1.38, 0.05, neon, 0.58)
	if papan_etalase != "":
		box(0.72, 1.36, 0.175, 1.46, 0.41, 0.028, "372739")
		words(0.72, 1.38, 0.196, papan_etalase, 0.19, "f9dbb4", FONT_POSTER)
		words(0.72, 0.79, 0.17, keterangan_etalase, 0.095, "e8c7bf", FONT_POSTER)
	for n in 7:
		box(0.72, 2.01 - n * 0.077, 0.165, 2.2, 0.037, 0.04, warna_tembok)
	box(0.72, 1, 0.16, 2.19, 0.048, 0.04, INK)
