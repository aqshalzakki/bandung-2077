import os
import math
import bpy
from mathutils import Matrix, Vector

BASE = r"d:\Learn\Projects\experiment\Games\Bandung2077\assets\characters\neon_sentinel"
ANIM_DIR = os.path.join(BASE, "animasi")
TEX_DIR = os.path.join(BASE, "sumber", "Meshy_AI_Neon_Sentinel_20261216_texture_fbx")
TMP_DIR = os.path.join(BASE, "tmp")
PREVIEW_DIR = r"d:\Learn\Projects\experiment\Games\Bandung2077\preview\neon-sentinel"
OUT_GLB = r"d:\Learn\Projects\experiment\Games\Bandung2077\assets\characters\neon_sentinel_game.glb"

os.makedirs(TMP_DIR, exist_ok=True)
os.makedirs(PREVIEW_DIR, exist_ok=True)

FPS = 30
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = FPS


def impor(nama: str):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=os.path.join(ANIM_DIR, nama + ".fbx"))
    baru = [o for o in bpy.data.objects if o not in before]
    arm = next(o for o in baru if o.type == "ARMATURE")
    act = arm.animation_data.action
    act.name = nama
    return arm, act, baru


rig, _, objs = impor("idle")
rig.name = "NeonSentinelRig"
mesh = next(o for o in objs if o.type == "MESH")
mesh.name = "neon_sentinel"
actions = {"idle": rig.animation_data.action}


def urut(arm):
    hasil = []
    def jalan(b):
        hasil.append(b.name)
        for c in b.children:
            jalan(c)
    for b in arm.data.bones:
        if b.parent is None:
            jalan(b)
    return hasil


URUT = urut(rig)
for pb in rig.pose.bones:
    pb.rotation_mode = "QUATERNION"


def retarget(src, nama: str):
    act = bpy.data.actions.new(nama)
    rig.animation_data.action = act
    f0, f1 = map(int, src.animation_data.action.frame_range)
    Sr = {b.name: b.matrix_local.copy() for b in src.data.bones}
    Tr = {b.name: b.matrix_local.copy() for b in rig.data.bones}
    for f in range(f0, f1 + 1):
        scene.frame_set(f)
        posed = {}
        for b in URUT:
            S = src.pose.bones[b].matrix
            rot = S.to_quaternion().normalized()
            parent = rig.data.bones[b].parent
            if parent is None:
                loc = Tr[b].translation + (S.translation - Sr[b].translation)
            else:
                P = parent.name
                loc = posed[P] @ (Tr[P].inverted() @ Tr[b].translation)
            posed[b] = Matrix.LocRotScale(loc, rot, None)
        for b in URUT:
            parent = rig.data.bones[b].parent
            ref = Tr[b] if parent is None else posed[parent.name] @ Tr[parent.name].inverted() @ Tr[b]
            basis = ref.inverted() @ posed[b]
            pb = rig.pose.bones[b]
            pb.rotation_quaternion = basis.to_quaternion()
            pb.keyframe_insert("rotation_quaternion", frame=f)
            if parent is None:
                pb.location = basis.translation
                pb.keyframe_insert("location", frame=f)
    rig.animation_data.action = None
    return act


for nama in ("walk", "run", "jump", "crouch_idle", "crouch_walk"):
    arm, _, baru = impor(nama)
    actions[nama] = retarget(arm, nama)
    for o in baru:
        bpy.data.objects.remove(o, do_unlink=True)


def fcurves(act):
    return act.layers[0].strips[0].channelbag(act.slots[0]).fcurves


def pakai(act):
    rig.animation_data.action = act
    rig.animation_data.action_slot = act.slots[0]


def geser_kurva(fc, fn):
    for k in fc.keyframe_points:
        d = fn(k.co.x)
        k.co.y += d
        k.handle_left.y += d
        k.handle_right.y += d
    fc.update()


def world_head(pb):
    return rig.matrix_world @ pb.head


HIPS = "mixamorig:Hips"
hips_path = f'pose.bones["{HIPS}"].location'
pb_hips = rig.pose.bones[HIPS]

# Bersihkan perpindahan horizontal root pada walk, run, crouch_idle, crouch_walk
for nama in ("walk", "run", "crouch_idle", "crouch_walk"):
    act = actions[nama]
    pakai(act)
    a, b = map(int, act.frame_range)
    if b <= a:
        continue
    scene.frame_set(a)
    p0 = world_head(pb_hips).copy()
    scene.frame_set(b)
    p1 = world_head(pb_hips).copy()
    delta = Vector((p1.x - p0.x, p1.y - p0.y, 0.0))
    rest = rig.matrix_world @ rig.data.bones[HIPS].head_local
    offset = Vector((p0.x - rest.x, p0.y - rest.y, 0.0))
    basis_root = rig.matrix_world.to_3x3() @ rig.data.bones[HIPS].matrix_local.to_3x3()
    d_local = basis_root.inverted() @ delta
    o_local = basis_root.inverted() @ offset
    for fc in fcurves(act):
        if fc.data_path == hips_path:
            i = fc.array_index
            geser_kurva(fc, lambda f, i=i: -o_local[i] - d_local[i] * (f - a) / max(1, b - a))

# Jump: buang kenaikan hips di atas posisi berdiri
j_act = actions["jump"]
pakai(j_act)
jf0, jf1 = map(int, j_act.frame_range)
B = rig.matrix_world.to_3x3() @ rig.data.bones[HIPS].matrix_local.to_3x3()
kurva = {fc.array_index: fc for fc in fcurves(j_act) if fc.data_path == hips_path}
idx = max(range(3), key=lambda i: abs(B[2][i]))
sgn = 1 if B[2][idx] > 0 else -1
fc_z = kurva[idx]
diam = fc_z.evaluate(jf0)
for k in fc_z.keyframe_points:
    if (k.co.y - diam) * sgn > 0:
        d = diam - k.co.y
        k.co.y += d
        k.handle_left.y += d
        k.handle_right.y += d
fc_z.update()

j_len = max(12, jf1 - jf0)
JUMP_SLICES = {
    "lompat_awal": (jf0 + int(j_len * 0.12), jf0 + int(j_len * 0.28)),
    "lompat_udara": (jf0 + int(j_len * 0.28), jf0 + int(j_len * 0.68)),
    "lompat_mendarat": (jf0 + int(j_len * 0.68), jf0 + int(j_len * 0.95)),
}

# Susun NLA tracks (mulai frame 0 untuk export glTF)
rig.animation_data.action = None


def track(nama: str, act, mulai=None, akhir=None):
    t = rig.animation_data.nla_tracks.new()
    t.name = nama
    s = t.strips.new(nama, 0, act)
    s.action_slot = act.slots[0]
    a, b = (mulai, akhir) if mulai is not None else map(int, act.frame_range)
    if b <= a:
        b = a + 1
    s.action_frame_start, s.action_frame_end = a, b
    s.frame_start = 0
    s.frame_end = b - a
    return t


for nama in ("idle", "walk", "run", "crouch_idle", "crouch_walk"):
    track(nama, actions[nama])
for nama, (a, b) in JUMP_SLICES.items():
    track(nama, j_act, a, b)


# Pasang kembali tekstur PBR asli Meshy (1K)
def muat_1k(src_name: str, out_name: str, non_color: bool):
    img = bpy.data.images.load(os.path.join(TEX_DIR, src_name))
    if img.size[0] != 1024 or img.size[1] != 1024:
        img.scale(1024, 1024)
    out_p = os.path.join(TMP_DIR, out_name)
    img.filepath_raw = out_p
    img.file_format = "PNG"
    img.save()
    loaded = bpy.data.images.load(out_p)
    if non_color:
        loaded.colorspace_settings.name = "Non-Color"
    loaded.pack()
    return loaded


img_alb = muat_1k("Meshy_AI_Neon_Sentinel_20261216_texture.png", "ns_albedo_1k.png", False)
img_met = muat_1k("Meshy_AI_Neon_Sentinel_20261216_texture_metallic.png", "ns_metallic_1k.png", True)
img_rgh = muat_1k("Meshy_AI_Neon_Sentinel_20261216_texture_roughness.png", "ns_roughness_1k.png", True)
img_nor = muat_1k("Meshy_AI_Neon_Sentinel_20261216_texture_normal.png", "ns_normal_1k.png", True)

mat = bpy.data.materials.new("neon_sentinel")
mat.use_nodes = True
mat.use_backface_culling = True
nt = mat.node_tree
bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")

t_alb = nt.nodes.new("ShaderNodeTexImage"); t_alb.image = img_alb
t_met = nt.nodes.new("ShaderNodeTexImage"); t_met.image = img_met
t_rgh = nt.nodes.new("ShaderNodeTexImage"); t_rgh.image = img_rgh
t_nor = nt.nodes.new("ShaderNodeTexImage"); t_nor.image = img_nor
nmap = nt.nodes.new("ShaderNodeNormalMap")

nt.links.new(t_alb.outputs["Color"], bsdf.inputs["Base Color"])
nt.links.new(t_met.outputs["Color"], bsdf.inputs["Metallic"])
nt.links.new(t_rgh.outputs["Color"], bsdf.inputs["Roughness"])
nt.links.new(t_nor.outputs["Color"], nmap.inputs["Color"])
nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])

mesh.data.materials.clear()
mesh.data.materials.append(mat)

# Render preview pose idle & crouch_idle
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.light = "FLAT"
scene.display.shading.color_type = "TEXTURE"
w = bpy.data.worlds.new("W")
scene.world = w
w.color = (0.14, 0.17, 0.22)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scene.collection.objects.link(cam)
scene.camera = cam
cam.data.type = "ORTHO"
cam.data.ortho_scale = 2.05
cam.location = Vector((0.0, -3.5, 0.88))
cam.rotation_euler = (math.pi / 2.0, 0.0, 0.0)
scene.render.resolution_x = 800
scene.render.resolution_y = 800

for pose_name, out_png in (("idle", "hasil_idle.png"), ("crouch_idle", "hasil_crouch.png")):
    pakai(actions[pose_name])
    a, _ = map(int, actions[pose_name].frame_range)
    scene.frame_set(a)
    scene.render.filepath = os.path.join(PREVIEW_DIR, out_png)
    bpy.ops.render.render(write_still=True)

rig.animation_data.action = None
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
mesh.select_set(True)
bpy.context.view_layer.objects.active = rig

bpy.ops.export_scene.gltf(
    filepath=OUT_GLB,
    export_format="GLB",
    use_selection=True,
    export_yup=True,
    export_animations=True,
    export_nla_strips=True,
    export_animation_mode="NLA_TRACKS",
    export_image_format="AUTO",
)

print(f"NEON_SENTINEL_GLB_OK size_kb={os.path.getsize(OUT_GLB)/1024:.1f} tracks={len(rig.animation_data.nla_tracks)}")
