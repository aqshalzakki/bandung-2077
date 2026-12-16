extends SkeletonModifier3D
## IK tangan sesudah animasi locomotion/crouch, sebelum attachment/skin diperbarui.
var sistem_tembak: Node3D

func _process_modification() -> void:
	if not is_instance_valid(sistem_tembak):
		return
	var kurir: CharacterBody3D = sistem_tembak.get("kurir")
	if kurir == null:
		return
	sistem_tembak.call("perbarui_koreksi_rok")
	if bool(kurir.get("sedang_mengemudi")):
		return
	sistem_tembak.call("perbarui_stabilisasi_jongkok")
	var w: float = sistem_tembak.get("bobot_siaga")
	if w > 0.01:
		sistem_tembak.call("terapkan_pose_tembak", w)
