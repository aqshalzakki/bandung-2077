extends "res://kurir.gd"
## Ganti sumber input saja; movement, collision, crouch, kamera tetap kode game.
var arah_uji := Vector3.ZERO
var jongkok_uji := false
func masukan_aktif() -> bool:
	return true
func masukan_arah() -> Vector3:
	return arah_uji
func masukan_jongkok() -> bool:
	return jongkok_uji
