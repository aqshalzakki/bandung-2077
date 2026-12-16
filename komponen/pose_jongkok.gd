extends SkeletonModifier3D
## Pose tambahan di atas Mixamo; tulang kembali ke animasi asal sesudah modifier.
var kurir: CharacterBody3D
var indeks_tulang: Dictionary = {}
var skel: Skeleton3D

func _idx(nama: String) -> int:
	if not indeks_tulang.has(nama):
		indeks_tulang[nama] = skel.find_bone(nama)
	return int(indeks_tulang[nama])

func _process_modification() -> void:
	if kurir == null or float(kurir.get("bobot_jongkok")) <= 0.001 or bool(kurir.get("sedang_mengemudi")):
		return
	skel = get_skeleton()
	var w: float = kurir.get("bobot_jongkok")
	var hips := _idx("mixamorig_Hips")
	var kiri := _idx("mixamorig_LeftFoot")
	var kanan := _idx("mixamorig_RightFoot")
	if hips < 0 or kiri < 0 or kanan < 0:
		return
	var telapak_l := skel.get_bone_global_pose(kiri)
	var telapak_r := skel.get_bone_global_pose(kanan)
	var kaki_l := skel.to_global(telapak_l.origin)
	var kaki_r := skel.to_global(telapak_r.origin)
	# Pinggul mundur sedikit; torso mencondong mengikuti engsel pinggul, lalu
	# punggung melengkung ringan. Bukan sekadar menurunkan badan yang tetap tegak.
	var belakang: Vector3 = kurir.model.global_basis.z
	var turun := skel.global_basis.inverse() * ((Vector3.DOWN * 0.44 + belakang * 0.10) * w)
	skel.set_bone_pose_position(hips, skel.get_bone_pose_position(hips) + turun)
	skel.force_update_bone_child_transform(hips)
	var sumbu_kanan: Vector3 = (skel.global_basis.inverse() * kurir.model.global_basis.x).normalized()
	_putar_global(hips, sumbu_kanan, deg_to_rad(-28.0) * w)
	_putar_global(_idx("mixamorig_Spine1"), sumbu_kanan, deg_to_rad(-9.0) * w)
	_putar_global(_idx("mixamorig_Head"), sumbu_kanan, deg_to_rad(22.0) * w)
	var depan: Vector3 = (skel.global_basis.inverse() * -kurir.model.global_basis.z).normalized()
	_ik_kaki("mixamorig_LeftUpLeg", "mixamorig_LeftLeg", "mixamorig_LeftFoot", kaki_l, 1.0, depan)
	_ik_kaki("mixamorig_RightUpLeg", "mixamorig_RightLeg", "mixamorig_RightFoot", kaki_r, 1.0, depan)
	# IK mengubah arah betis; telapak tetap mengikuti orientasi langkah asal.
	_basis_global(kiri, telapak_l.basis)
	_basis_global(kanan, telapak_r.basis)

func _basis_global(idx: int, basis: Basis) -> void:
	if idx < 0:
		return
	var induk := skel.get_bone_parent(idx)
	var basis_induk := skel.get_bone_global_pose(induk).basis if induk >= 0 else Basis.IDENTITY
	skel.set_bone_pose_rotation(idx, (basis_induk.inverse() * basis).orthonormalized().get_rotation_quaternion())
	skel.force_update_bone_child_transform(idx)

func _putar_global(idx: int, sumbu: Vector3, sudut: float) -> void:
	if idx >= 0:
		_basis_global(idx, Basis(sumbu, sudut) * skel.get_bone_global_pose(idx).basis)

func _ik_kaki(nama_arm: String, nama_fore: String, nama_hand: String, target_global: Vector3, bobot: float, kutub_lokal: Vector3) -> void:
	var arm_idx := _idx(nama_arm)
	var fore_idx := _idx(nama_fore)
	var hand_idx := _idx(nama_hand)
	if arm_idx < 0 or fore_idx < 0 or hand_idx < 0:
		return

	var tgt := skel.to_local(target_global)
	var g_sh := skel.get_bone_global_pose(arm_idx)
	var g_el := skel.get_bone_global_pose(fore_idx)
	var g_ha := skel.get_bone_global_pose(hand_idx)
	var p_sh := g_sh.origin
	var p_el := g_el.origin
	var p_ha := g_ha.origin

	var l1 := p_sh.distance_to(p_el)
	var l2 := p_el.distance_to(p_ha)
	if l1 < 0.01 or l2 < 0.01:
		return

	var d := tgt - p_sh
	var dist := clampf(d.length(), maxf(0.05, absf(l1 - l2) + 0.01), (l1 + l2) * 0.992)
	var dir_d := d.normalized() if d.length_squared() > 0.0001 else Vector3.FORWARD

	var ortho := kutub_lokal - dir_d * kutub_lokal.dot(dir_d)
	if ortho.length_squared() < 0.0001:
		ortho = Vector3.DOWN.cross(dir_d)
	ortho = ortho.normalized()

	var cos_a := clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0)
	var sin_a := sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	var p_el_target := p_sh + dir_d * (l1 * cos_a) + ortho * (l1 * sin_a)

	var v1 := (p_el - p_sh).normalized()
	var v2 := (p_el_target - p_sh).normalized()
	var q_arm_delta := Quaternion(v1, v2)
	var par_arm := skel.get_bone_parent(arm_idx)
	var g_par_arm := skel.get_bone_global_pose(par_arm) if par_arm >= 0 else Transform3D.IDENTITY
	var b_arm_lokal := (g_par_arm.basis.inverse() * Basis(q_arm_delta) * g_sh.basis).orthonormalized()
	var q_arm_asal := skel.get_bone_pose_rotation(arm_idx)
	skel.set_bone_pose_rotation(arm_idx, q_arm_asal.slerp(b_arm_lokal.get_rotation_quaternion(), bobot))
	skel.force_update_bone_child_transform(arm_idx)

	var g_el2 := skel.get_bone_global_pose(fore_idx)
	var g_ha2 := skel.get_bone_global_pose(hand_idx)
	var vf1 := (g_ha2.origin - g_el2.origin).normalized()
	var vf2 := (tgt - g_el2.origin).normalized()
	var q_fore_delta := Quaternion(vf1, vf2)
	var g_arm2 := skel.get_bone_global_pose(arm_idx)
	var b_fore_lokal := (g_arm2.basis.inverse() * Basis(q_fore_delta) * g_el2.basis).orthonormalized()
	var q_fore_asal := skel.get_bone_pose_rotation(fore_idx)
	skel.set_bone_pose_rotation(fore_idx, q_fore_asal.slerp(b_fore_lokal.get_rotation_quaternion(), bobot))
	skel.force_update_bone_child_transform(fore_idx)

