extends SkeletonModifier3D
## Dijalankan sesudah PoseJongkok, sebelum Skeleton3D memperbarui attachment/skin.
var sistem_tembak: Node3D

func _process_modification() -> void:
	if not is_instance_valid(sistem_tembak):
		return
	var kurir: CharacterBody3D = sistem_tembak.get("kurir")
	if kurir == null or bool(kurir.get("sedang_mengemudi")):
		return
	var w: float = sistem_tembak.get("bobot_siaga")
	if w > 0.01:
		sistem_tembak.call("terapkan_pose_tembak", w)
