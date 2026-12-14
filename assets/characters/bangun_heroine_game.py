# Gabungkan rig Mixamo heroine (idle With Skin + walk/run/jump Without Skin)
# jadi satu GLB untuk game: heroine_game.glb.
# - walk: root motion maju dihapus (in place), sway tetap
# - jump: kenaikan hips dibuang (fisika game yang mengangkat badan),
#   lalu dipecah jadi lompat_awal / lompat_udara / lompat_mendarat
# - material: warna dasar dari Mixamo + heroine_orm_1k.png (G roughness, B metallic)
# - mencetak kecepatan alami walk & run untuk penyelarasan langkah di kurir.gd
# Jalankan: blender -b --factory-startup --python bangun_heroine_game.py -- <folder_characters> [folder_render]
import bpy, sys, os, math, statistics
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
D = argv[0]
RENDER = argv[1] if len(argv) > 1 else None
FPS = 30
JUMP = {"lompat_awal": (9, 16), "lompat_udara": (16, 34), "lompat_mendarat": (34, 50)}

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = FPS

def impor(nama):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=os.path.join(D, nama + ".fbx"))
    baru = [o for o in bpy.data.objects if o not in before]
    arm = next(o for o in baru if o.type == "ARMATURE")
    act = arm.animation_data.action
    act.name = nama
    return arm, act, baru

rig, _, objs = impor("idle")
rig.name = "Heroine"
mesh = next(o for o in objs if o.type == "MESH")
mesh.name = "heroine"
actions = {"idle": rig.animation_data.action}
from mathutils import Matrix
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

def retarget(src, nama):
    # File "Without Skin" punya rest pose (T-pose) berbeda dengan rig idle
    # (pose ikat A), jadi kunci rotasi lokalnya tidak bisa dipakai langsung.
    # Tulangnya sama, jadi orientasi tiap tulang di ruang armature disalin
    # apa adanya; posisi mengikuti rantai induk (panjang tulang sama).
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
                # offset anak di ruang lokal induk dari rest target (sama di kedua rig)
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

for nama in ("walk", "run", "jump"):
    arm, act, baru = impor(nama)
    actions[nama] = retarget(arm, nama)
    for o in baru:
        bpy.data.objects.remove(o, do_unlink=True)
rig.animation_data.action = actions["idle"]
rig.animation_data.action_slot = actions["idle"].slots[0]

def fcurves(act):
    return act.layers[0].strips[0].channelbag(act.slots[0]).fcurves

HIPS = "mixamorig:Hips"
hips_path = f'pose.bones["{HIPS}"].location'
pb_hips = rig.pose.bones[HIPS]

def pakai(act):
    rig.animation_data.action = act
    rig.animation_data.action_slot = act.slots[0]

def world_head(pb):
    return rig.matrix_world @ pb.head

def geser_kurva(fc, fungsi):
    for k in fc.keyframe_points:
        d = fungsi(k.co.x)
        k.co.y += d
        k.handle_left.y += d
        k.handle_right.y += d
    fc.update()

# --- walk: ukur kecepatan alami lalu hapus drift linear hips
w = actions["walk"]
pakai(w)
f0, f1 = map(int, w.frame_range)
scene.frame_set(f0); p0 = world_head(pb_hips).copy()
scene.frame_set(f1); p1 = world_head(pb_hips).copy()
jarak = (p1 - p0).to_2d().length
v_walk = jarak / ((f1 - f0) / FPS)
for fc in fcurves(w):
    if fc.data_path == hips_path:
        a, b = fc.evaluate(f0), fc.evaluate(f1)
        geser_kurva(fc, lambda x, a=a, b=b: -(b - a) * (x - f0) / (f1 - f0))
scene.frame_set(f0); q0 = world_head(pb_hips).copy()
scene.frame_set(f1); q1 = world_head(pb_hips).copy()
sisa_walk = (q1 - q0).to_2d().length

# --- run: kecepatan alami dari kaki tumpu (in place: kaki di lantai bergerak mundur)
r = actions["run"]
pakai(r)
f0, f1 = map(int, r.frame_range)
v = []
for kaki in ("mixamorig:LeftFoot", "mixamorig:RightFoot"):
    pb = rig.pose.bones[kaki]
    pos = []
    for f in range(f0, f1 + 1):
        scene.frame_set(f); pos.append(world_head(pb).copy())
    zmin = min(p.z for p in pos)
    for i in range(len(pos) - 1):
        if pos[i].z < zmin + 0.02 and pos[i + 1].z < zmin + 0.02:
            v.append((pos[i + 1] - pos[i]).to_2d().length * FPS)
v_run = statistics.median(v)

# --- jump: buang kenaikan hips di atas posisi berdiri (frame 1)
j = actions["jump"]
pakai(j)
B = rig.matrix_world.to_3x3() @ rig.data.bones[HIPS].matrix_local.to_3x3()
kurva = {fc.array_index: fc for fc in fcurves(j) if fc.data_path == hips_path}
idx = max(range(3), key=lambda i: abs(B[2][i]))
sgn = 1 if B[2][idx] > 0 else -1
fc = kurva[idx]
diam = fc.evaluate(1)
for k in fc.keyframe_points:
    if (k.co.y - diam) * sgn > 0:
        d = diam - k.co.y
        k.co.y += d; k.handle_left.y += d; k.handle_right.y += d
fc.update()
scene.frame_set(25)
apex_hips = world_head(pb_hips).z

# --- NLA: satu track per animasi game
rig.animation_data.action = None
def track(nama, act, mulai=None, akhir=None):
    t = rig.animation_data.nla_tracks.new()
    t.name = nama
    # exporter glTF mulai dari frame 0, jadi semua strip ditaruh di frame 0
    s = t.strips.new(nama, 0, act)
    s.action_slot = act.slots[0]
    a, b = (mulai, akhir) if mulai is not None else map(int, act.frame_range)
    s.action_frame_start, s.action_frame_end = a, b
    s.frame_start = 0
    s.frame_end = b - a
    return t
for nama in ("idle", "walk", "run"):
    track(nama, actions[nama])
for nama, (a, b) in JUMP.items():
    track(nama, actions["jump"], a, b)

# --- material
lama = mesh.data.materials[0]
base_img = next(n.image for n in lama.node_tree.nodes if n.type == "TEX_IMAGE" and n.image)
base_img.pack()
orm = bpy.data.images.load(os.path.join(D, "heroine_orm_1k.png"))
orm.colorspace_settings.name = "Non-Color"
orm.pack()
m = bpy.data.materials.new("heroine")
nt = m.node_tree
bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
tb = nt.nodes.new("ShaderNodeTexImage"); tb.image = base_img
to = nt.nodes.new("ShaderNodeTexImage"); to.image = orm
sep = nt.nodes.new("ShaderNodeSeparateColor")
nt.links.new(tb.outputs["Color"], bsdf.inputs["Base Color"])
nt.links.new(to.outputs["Color"], sep.inputs["Color"])
nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
nt.links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])
m.use_backface_culling = True
mesh.data.materials.clear()
mesh.data.materials.append(m)

# --- bobot rok: Mixamo menempelkan rok ke tiap paha sehingga rok terbelah.
# Vertex gaun (warna ungu di tekstur) antara pinggang dan kelim dialihkan ke
# Hips, dengan pengaruh paha sebagian (lebih besar di depan, tempat lutut maju).
import numpy as np
px = np.array(base_img.pixels[:], dtype=np.float32).reshape(base_img.size[1], base_img.size[0], 4)
me = mesh.data
uv = me.uv_layers.active.data
uv_v = {}
for loop in me.loops:
    uv_v.setdefault(loop.vertex_index, uv[loop.index].uv.copy())
def ungu(vi):
    u, vv = uv_v[vi]
    x = min(base_img.size[0] - 1, max(0, int(u * base_img.size[0])))
    y = min(base_img.size[1] - 1, max(0, int(vv * base_img.size[1])))
    r, g, b = px[y, x, :3]
    return b > g * 1.25 and r > g * 1.1 and r < 0.6
mw = mesh.matrix_world
co = {vv.index: mw @ vv.co for vv in me.vertices}
dress = [i for i in co if ungu(i)]
z_hem = float(np.percentile([co[i].z for i in dress], 2))
z_hips = world_head(pb_hips).z  # pose berdiri tidak relevan; pakai rest di bawah
rest_hips = rig.matrix_world @ rig.data.bones[HIPS].head_local
z_waist = rest_hips.z + 0.12
legs = {s: (rig.matrix_world @ rig.data.bones[f"mixamorig:{s}UpLeg"].head_local,
            rig.matrix_world @ rig.data.bones[f"mixamorig:{s}UpLeg"].tail_local) for s in ("Left", "Right")}
def seg(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
    return (p - (a + ab * t)).length
def smooth(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)
vg = {g.index: g.name for g in mesh.vertex_groups}
gH = mesh.vertex_groups[HIPS]
gL = mesh.vertex_groups["mixamorig:LeftUpLeg"]
gR = mesh.vertex_groups["mixamorig:RightUpLeg"]
xL = legs["Left"][0].x
diubah = 0
for vv in me.vertices:
    p = co[vv.index]
    if not (z_hem - 0.04 < p.z < z_waist):
        continue
    if any(("Arm" in vg[g.group] or "Hand" in vg[g.group]) and g.weight > 0.01 for g in vv.groups):
        continue  # tangan tergantung setinggi pinggul: jangan disentuh
    dleg = min(seg(p, *legs["Left"]), seg(p, *legs["Right"]))
    # kulit paha di bawah kelim tetap ikut paha; permukaan rok dialihkan
    m = smooth(0.075, 0.11, dleg) * smooth(z_waist, z_waist - 0.08, p.z)
    if p.z < z_hem:
        m *= smooth(z_hem - 0.04, z_hem, p.z)
    if m <= 0:
        continue
    t = smooth(z_waist, z_hem, p.z)
    depan = smooth(0.02, -0.08, p.y)  # 1 di depan (karakter menghadap -Y)
    a = t * (0.3 + 0.3 * depan)
    sL = smooth(-abs(xL), abs(xL), p.x * (1 if xL > 0 else -1))
    target = {HIPS: 1 - a, "mixamorig:LeftUpLeg": a * sL, "mixamorig:RightUpLeg": a * (1 - sL)}
    lama_w = {vg[g.group]: g.weight for g in vv.groups}
    tot = sum(lama_w.values()) or 1
    baru = {n: (1 - m) * w_ / tot for n, w_ in lama_w.items()}
    for n, w_ in target.items():
        baru[n] = baru.get(n, 0) + m * w_
    for n, w_ in baru.items():
        mesh.vertex_groups[n].add([vv.index], w_, "REPLACE")
    diubah += 1
print("ROK", dict(z_hem=round(z_hem, 3), z_waist=round(z_waist, 3), vertex_gaun=len(dress), vertex_diubah=diubah, xL=round(xL, 3)))

tinggi = max((mesh.matrix_world @ vv.co).z for vv in mesh.data.vertices)
print("INFO", dict(v_walk=round(v_walk, 4), sisa_drift_walk=round(sisa_walk, 4), v_run=round(v_run, 4),
      walk_len=round((actions["walk"].frame_range[1] - actions["walk"].frame_range[0]) / FPS, 4),
      run_len=round((actions["run"].frame_range[1] - actions["run"].frame_range[0]) / FPS, 4),
      idle_len=round((actions["idle"].frame_range[1] - actions["idle"].frame_range[0]) / FPS, 4),
      jump=JUMP, apex_hips_setelah_clamp=round(apex_hips, 3), tinggi_mesh=round(tinggi, 3),
      tracks=[t.name for t in rig.animation_data.nla_tracks]))

bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True); mesh.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(D, "heroine_game.glb"), export_format="GLB",
                          use_selection=True, export_animations=True, export_animation_mode="NLA_TRACKS",
                          export_yup=True, export_apply=False)

if RENDER:
    os.makedirs(RENDER, exist_ok=True)
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "TEXTURE"
    scene.render.resolution_x, scene.render.resolution_y = 420, 700
    wd = bpy.data.worlds.new("W"); scene.world = wd; wd.color = (0.75, 0.75, 0.75)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    scene.collection.objects.link(cam); scene.camera = cam
    cam.data.type = "ORTHO"; cam.data.ortho_scale = 1.9
    for t in rig.animation_data.nla_tracks:
        t.mute = True
    for nama, f in (("walk", 14), ("run", 5), ("run", 15), ("jump", 25), ("jump", 11)):
        pakai(actions[nama]); scene.frame_set(f)
        for sisi, loc, rot in (("depan", (0, -4, 0.85), (math.pi / 2, 0, 0)), ("samping", (4, 0, 0.85), (math.pi / 2, 0, math.pi / 2))):
            cam.location = loc; cam.rotation_euler = rot
            scene.render.filepath = os.path.join(RENDER, f"pose_{nama}{f}_{sisi}.png")
            bpy.ops.render.render(write_still=True)
print("SELESAI")
