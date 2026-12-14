extends SceneTree
const CHUNK := "Peta/ChunkJalanBraga"
const TOKO := {
	"KOPI DJAWA": [11, "KOPI TUBRUK"],
	"BANK DAGANG": [12, "SETOR"],
	"PENUKARAN": [6, "KURS"],
	"LOKET": [7, "TIKET MASUK"],
}
const UAP := ["UapKopi", "UapGotUtara", "UapGotSelatan"]
var gagal := 0

func _initialize() -> void:
	scene_changed.connect(uji)
	change_scene_to_file.call_deferred("res://Braga.tscn")

func uji() -> void:
	var braga := current_scene.get_node(CHUNK)
	var uap := braga.find_children("*", "GPUParticles3D", true, false)
	cek(uap.size() == UAP.size(), "jumlah uap %d" % uap.size())
	for node in uap:
		cek(node.name in UAP and node.amount <= 6 and node.position.y < 2.0, "uap %s di %s, %d partikel" % [node.name, node.position, node.amount])
	var toko := {}
	for gedung in braga.get_children():
		for etalase in gedung.get_children():
			var skrip: Script = etalase.get_script()
			if skrip == null or skrip.resource_path != "res://komponen/etalase.gd":
				continue
			if etalase.nama in TOKO:
				toko[etalase.nama] = etalase
	for nama in TOKO:
		var etalase: Node = toko.get(nama)
		cek(etalase != null and etalase.hidup and etalase.ruang == TOKO[nama][0], "%s memiliki interior yang benar" % nama)
		if etalase == null:
			continue
		var label_cocok := false
		for label in etalase.find_children("*", "Label3D", true, false):
			if TOKO[nama][1] in label.text:
				label_cocok = true
				break
		cek(label_cocok, "%s memiliki teks %s" % [nama, TOKO[nama][1]])
	for nama in ["IsiJalanUtara", "IsiJalanTengah", "IsiJalanSelatan"]:
		var lampu := braga.get_node_or_null(nama) as OmniLight3D
		cek(lampu != null and not lampu.shadow_enabled and lampu.omni_range <= 8 and lampu.position.x - lampu.omni_range > 2.5, "%s lokal tanpa bayangan" % nama)
	quit(gagal)

func cek(ok: bool, nama: String) -> void:
	print("P1 %s %s" % ["OK" if ok else "GAGAL", nama])
	gagal += int(not ok)
