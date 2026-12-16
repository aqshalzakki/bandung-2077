extends "res://preview/.uji-malam/uji_gig_ekstraksi_tahap4.gd"
## Jalankan regresi kontrak lama tanpa membaca atau menulis save pemain.
func _initialize() -> void:
	node_added.connect(func(n: Node):
		if n.name == "DataRPG":
			n.set("jalur_save", "user://regresi_neon_tanpa_save.json")
			n.set("auto_save", false))
	super._initialize()
