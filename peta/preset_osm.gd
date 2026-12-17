extends RefCounted
## Palet dan anggaran penerangan yang dipakai bersama semua chunk OSM.

const ASPAL := preload("res://material/Aspal.tres")
const BETON := preload("res://material/Beton.tres")
const LAMPU_JALAN := ["ffcf99", 5.6, 16.0]
const LAMPU_TOKO := ["ffd29e", 2.45, 5.5]
const LAMPU_ISI := ["c2d2ff", 0.95, 5.4]
const NEON := ["42fff0", "ff365c"]
const JARAK_TIANG := 18.0
const JANGKAUAN_AKTIF := 43.0
const JUMLAH_LAMPU_JALAN := 5
const JUMLAH_LAMPU_TOKO := 2  # pendar toko sebagian besar dari volume cahaya palsu (detail_osm.gd pendar())

static func siapkan_lampu(n: OmniLight3D, profil: Array) -> void:
	n.light_color = Color(profil[0])
	n.light_energy = profil[1]
	n.omni_range = profil[2]
	n.omni_attenuation = 1.5
	n.light_specular = 0.24
	n.light_volumetric_fog_energy = 0.18
	n.shadow_enabled = false
	n.hide()
