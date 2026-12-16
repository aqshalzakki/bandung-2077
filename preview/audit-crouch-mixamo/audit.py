import bpy, sys, os, json, math, hashlib, statistics
from mathutils import Vector
from pathlib import Path
root = Path.cwd()
chars = root / 'assets' / 'characters'
out = root / 'preview' / 'audit-crouch-mixamo'
out.mkdir(parents=True, exist_ok=True)
base = (chars / 'bangun_heroine_game.py').read_text(encoding='utf-8')
# Gunakan pipeline rig/material/rok yang ada, berhenti sebelum export GLB.
sys.argv = ['blender', '--', str(chars)]
exec(base[:base.index('bpy.ops.object.select_all(action="DESELECT")')], globals())
for tr in rig.animation_data.nla_tracks:
    tr.mute = True
scene.render.engine = 'BLENDER_WORKBENCH'
scene.render.resolution_x = 440
scene.render.resolution_y = 560
scene.render.resolution_percentage = 100
scene.display.shading.light = 'STUDIO'
scene.display.shading.color_type = 'TEXTURE'
scene.display.shading.show_shadows = True
scene.display.shading.show_cavity = True
scene.display.shading.background_type = 'WORLD'
world = bpy.data.worlds.new('AuditWorld')
world.color = (0.32, 0.32, 0.32)
scene.world = world
cam = bpy.data.objects.new('AuditCamera', bpy.data.cameras.new('AuditCamera'))
scene.collection.objects.link(cam)
scene.camera = cam
cam.data.type = 'ORTHO'
cam.data.ortho_scale = 1.9
rows = []
samples = {}
names = ['Crouch Walking', 'Crouched Walking (1)', 'Crouched Walking', 'Idle Crouching', 'Idle Crouching Aiming', 'Crouch Idle']
for index, name in enumerate(names):
    path = Path('C:/Users/devso/Downloads') / (name + '.fbx')
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=str(path))
    imported = [o for o in bpy.data.objects if o not in before]
    src = next(o for o in imported if o.type == 'ARMATURE')
    act_src = src.animation_data.action
    start, end = map(int, act_src.frame_range)
    missing = [b for b in URUT if b not in src.pose.bones]
    row = {'file': path.name, 'frames': end-start+1, 'seconds': (end-start)/30, 'source_action':act_src.name,
           'bones':len(src.data.bones), 'missing_bones':missing, 'hash':hashlib.sha256(path.read_bytes()).hexdigest()}
    if missing:
        rows.append(row)
        for ob in imported: bpy.data.objects.remove(ob, do_unlink=True)
        continue
    row['rest_delta_cm'] = max((src.data.bones[b].head_local - rig.data.bones[b].head_local).length for b in URUT) * 100 * rig.matrix_world.to_scale().x
    poses = []
    hips_positions = []
    hip_height, head_height, lean, knees = [], [], [], []
    for f in range(start, end+1):
        scene.frame_set(f)
        hips_positions.append((src.matrix_world @ src.pose.bones[HIPS].head).copy())
        hips = src.matrix_world @ src.pose.bones[HIPS].head
        chest = src.matrix_world @ src.pose.bones['mixamorig:Spine2'].head
        head = src.matrix_world @ src.pose.bones['mixamorig:Head'].head
        hip_height.append(hips.z)
        head_height.append(head.z)
        d = chest-hips
        lean.append(math.degrees(math.atan2(-d.y, d.z)))
    row['root_displacement_m'] = (hips_positions[-1] - hips_positions[0]).to_2d().length
    row['hip_height_m'] = [min(hip_height), max(hip_height)]
    row['head_bone_height_m'] = [min(head_height), max(head_height)]
    row['torso_lean_deg'] = [min(lean), max(lean)]
    row['hand_rest_difference_cm'] = (src.data.bones['mixamorig:RightHand'].head_local - rig.data.bones['mixamorig:RightHand'].head_local).length * 100 * rig.matrix_world.to_scale().x
    # Simpan fingerprint rotasi pada 5 fase; perbedaan nama berkas belum tentu gerak berbeda.
    for t in [0,.25,.5,.75,1]:
        scene.frame_set(round(start+(end-start)*t))
        poses.append([tuple(round(v,5) for v in src.pose.bones[b].matrix.to_quaternion()) for b in URUT])
    samples[name] = poses
    # Validasi skala root dari panjang kaki sumber/target sebelum membandingkan pose.
    def leg_length(arm, side):
        pts = [arm.matrix_world @ arm.data.bones['mixamorig:'+side+part].head_local for part in ['UpLeg','Leg','Foot']]
        return (pts[1]-pts[0]).length+(pts[2]-pts[1]).length
    ratio = statistics.mean(leg_length(rig,side)/leg_length(src,side) for side in ['Left','Right'])
    row['root_translation_scale'] = ratio
    action = retarget(src, 'audit_' + str(index))
    for fc in fcurves(action):
        if fc.data_path == hips_path:
            for kp in fc.keyframe_points:
                kp.co.y *= ratio
                kp.handle_left.y *= ratio
                kp.handle_right.y *= ratio
            fc.update()
    for ob in imported: bpy.data.objects.remove(ob, do_unlink=True)
    pakai(action)
    # Hapus drift root hanya pada preview agar semua pose berada di tengah kamera.
    curves = fcurves(action)
    for fc in curves:
        if fc.data_path == hips_path:
            a,b = fc.evaluate(start),fc.evaluate(end)
            geser_kurva(fc, lambda f,a=a,b=b: -(b-a)*(f-start)/max(1,end-start))
    phases = [.15,.40,.65,.90] if 'Walking' in name else [.2,.7]
    for phase in phases:
        frame = round(start + (end-start)*phase)
        scene.frame_set(frame)
        origin = world_head(rig.pose.bones[HIPS]).copy()
        for label, vec in [('side',Vector((4,0,.8))), ('front',Vector((2.8,-4,.9)))]:
            target = Vector((origin.x,origin.y,.77))
            cam.location = Vector((origin.x,origin.y,0)) + vec
            cam.rotation_euler = (target-cam.location).to_track_quat('-Z','Y').to_euler()
            fname = f'{index+1}_{name.replace(" ","_").replace("(","").replace(")","")}_{label}_{int(phase*100)}.png'
            scene.render.filepath = str(out / fname)
            bpy.ops.render.render(write_still=True)
    rows.append(row)
    print('AUDIT_ROW',json.dumps(row))
(out / 'audit.json').write_text(json.dumps({'clips':rows,'pose_fingerprints':samples},indent=2),encoding='utf-8')
print('AUDIT_SELESAI')
