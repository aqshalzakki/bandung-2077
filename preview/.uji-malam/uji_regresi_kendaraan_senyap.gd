extends "res://preview/.uji-malam/uji_kendarai_osm.gd"
func _initialize() -> void:
	node_added.connect(func(n: Node):
		if n.name == "DataRPG":
			n.set("jalur_save", "user://regresi_kendaraan_tanpa_save.json")
			n.set("auto_save", false))
	super._initialize()
