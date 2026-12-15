@tool
extends "res://bentuk.gd"
## Halte bus "HALTE BRAGA". Lampu atap dan lampu papan rute adalah node anak di
## Halte.tscn. Asal node di tanah, tengah halte; z+ menghadap jalan.

@export var nama := "HALTE BRAGA"
@export var rute := "07"

func _ready():
	solid(0, 1.4, -0.15, 6.9, 2.8, 2.6)  # satu kotak: halte tidak bisa dimasuki
	# Panggung tunggu dengan atap kantilever, penahan angin, dan bangku.
	box(0,0.17,-0.03,6.7,0.18,2.42,"718193")
	box(0,0.24,1.13,6.48,0.05,0.10,"d1ad67")
	box(0,2.70,0.06,6.9,0.19,2.65,"516879")
	box(0,2.73,1.36,6.9,0.35,0.12,"193342")
	box(0,2.57,1.37,6.61,0.028,0.15,MINT,1.5)
	huruf_timbul(0,2.76,1.434,nama,0.29,IVORY,FONT_PAPAN,0.032,0.85)
	huruf_timbul(2.68,2.76,1.434,rute,0.24,GOLD,FONT_PAPAN,0.032,0.85)
	for x in [-2.94,0,2.94]:
		box(x,1.46,-0.94,0.11,2.5,0.12,"98a3ab")
		box(x,2.53,-0.05,0.085,0.12,1.88,STEEL)
	for x in [-1.48,1.48]:
		box(x,1.47,-1.02,2.82,1.89,0.06,"324650")
		box(x,2.55,0.16,1.64,0.045,0.20,IVORY,2.8)
	for x in [-1.9,-0.1]:
		box(x,0.46,-0.28,0.12,0.42,0.48,STEEL)
	box(-1.0,0.69,-0.28,3.18,0.11,0.54,"aa7859")
	box(-1.0,0.95,-0.48,3.18,0.26,0.07,"997054")
	box(1.78,1.46,-0.9,1.04,1.57,0.07,INK)
	box(1.78,1.46,-0.84,0.94,1.46,0.035,"bdd6c7",0.42)
	words(1.78,1.94,-0.8,"RUTE  " + rute,0.14,INK,FONT_MONO)
	box(1.51,1.4,-0.8,0.036,0.67,0.014,"9c593d")
	for n in 3:
		box(1.51,1.08+n*0.32,-0.78,0.09,0.09,0.018,INK)
		box(1.83,1.08+n*0.32,-0.78,0.41,0.026,0.018,STEEL)
