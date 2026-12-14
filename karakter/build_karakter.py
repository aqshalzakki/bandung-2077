# Bangun karakter wanita stylized (body skin-modifier, gaun, rambut, sepatu),
# rig + animasi idle/walk, ekspor GLB, render 4 tampak untuk dicek.
# Jalankan: blender -b --factory-startup --python build_karakter.py -- <out.glb> <render_dir>
import bpy, bmesh, sys, math
from mathutils import Vector, Matrix, Quaternion
import numpy as np

argv = sys.argv[sys.argv.index("--") + 1:]
OUT_GLB, RENDER_DIR = argv[0], argv[1]

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 30

def hexcol(h, a=1.0):
    h = h.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [x ** 2.2 for x in c] + [a]  # sRGB -> linear

def material(name, col, rough=0.6, metal=0.0, image=None, double=False):
    m = bpy.data.materials.new(name)
    m.diffuse_color = hexcol(col)
    try:
        m.use_nodes = True
    except Exception:
        pass
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = hexcol(col)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if image is not None:
        tex = m.node_tree.nodes.new("ShaderNodeTexImage")
        tex.image = image
        m.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    m.use_backface_culling = not double
    return m

def lace_image(size=512):
    # Renda sebagai motif permukaan: bunga gelap di atas ungu, tanpa lubang.
    y, x = np.mgrid[0:size, 0:size] / size
    base = np.array([0x4e, 0x20, 0x62]) / 255
    dark = np.array([0x33, 0x12, 0x42]) / 255
    lite = np.array([0x6a, 0x34, 0x80]) / 255
    img = np.ones((size, size, 3)) * base
    # garis vertikal halus seperti tenunan
    stripe = (np.sin(x * size * 0.9) > 0.6)
    img[stripe] = img[stripe] * 0.9 + dark * 0.1
    rng = np.random.default_rng(7)
    for _ in range(26):
        cx, cy, r = rng.random(), rng.random(), 0.035 + rng.random() * 0.03
        for ox in (-1, 0, 1):
            for oy in (-1, 0, 1):
                dx, dy = x - cx - ox, y - cy - oy
                d = np.sqrt(dx * dx + dy * dy)
                a = np.arctan2(dy, dx)
                petal = d < r * (0.6 + 0.4 * np.abs(np.cos(a * 2.5)))
                img[petal] = lite
                img[d < r * 0.3] = dark
                ring = (d > r * 0.95) & (d < r * 1.05) & petal
                img[ring] = dark
    im = bpy.data.images.new("renda", size, size, alpha=False)
    rgba = np.concatenate([img ** 2.2, np.ones((size, size, 1))], axis=2)
    im.pixels.foreach_set(rgba[::-1].astype(np.float32).ravel())
    im.pack()
    return im

MAT = {
    "kulit": material("Kulit", "e2b597", 0.55),
    "gaun": material("Gaun", "5a2a6e", 0.75, image=lace_image(), double=True),
    "rambut": material("Rambut", "211814", 0.5),
    "sepatu": material("Sepatu", "141414", 0.35),
    "perak": material("Perak", "c8c8cc", 0.3, 1.0),
    "mata": material("Mata", "f2efe9", 0.3),
    "iris": material("Iris", "2a1a12", 0.2),
    "bibir": material("Bibir", "b86b6a", 0.5),
}

def new_obj(name, bm, mat_names):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for n in mat_names:
        me.materials.append(MAT[n])
    ob = bpy.data.objects.new(name, me)
    scene.collection.objects.link(ob)
    return ob

def activate(ob):
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob

# ---------------------------------------------------------------- tubuh
S = 1  # sisi kiri karakter = +X (karakter menghadap -Y)
skel = []   # (posisi, (rx, ry))
edges = []
def v(p, r):
    skel.append((Vector(p), r if isinstance(r, tuple) else (r, r)))
    return len(skel) - 1

pelvis = v((0, 0, 0.93), (0.125, 0.095))
waist = v((0, 0, 1.03), (0.103, 0.078))
chest = v((0, 0, 1.15), (0.12, 0.088))
upch = v((0, 0, 1.26), (0.105, 0.072))
neck = v((0, 0.005, 1.36), 0.055)
headin = v((0, 0.005, 1.44), 0.04)
edges += [(pelvis, waist), (waist, chest), (chest, upch), (upch, neck), (neck, headin)]
J = {}
for s, tag in ((1, "L"), (-1, "R")):
    sh = v((s * 0.16, 0, 1.27), 0.058)
    el = v((s * 0.24, 0.01, 1.02), 0.043)
    wr = v((s * 0.305, 0, 0.785), 0.034)
    ht = v((s * 0.33, -0.012, 0.68), 0.032)
    hp = v((s * 0.085, 0, 0.88), 0.1)
    tm = v((s * 0.088, 0, 0.67), 0.09)
    kn = v((s * 0.09, 0, 0.46), 0.066)
    cf = v((s * 0.09, 0.012, 0.30), (0.066, 0.072))
    an = v((s * 0.09, 0.015, 0.085), 0.043)
    to = v((s * 0.09, -0.085, 0.03), 0.035)
    edges += [(upch, sh), (sh, el), (el, wr), (wr, ht),
              (pelvis, hp), (hp, tm), (tm, kn), (kn, cf), (cf, an), (an, to)]
    J[tag] = dict(sh=sh, el=el, wr=wr, ht=ht, hp=hp, kn=kn, an=an, to=to)

me = bpy.data.meshes.new("Tubuh")
me.from_pydata([p for p, _ in skel], edges, [])
body = bpy.data.objects.new("Tubuh", me)
scene.collection.objects.link(body)
skin = body.modifiers.new("Skin", "SKIN")
skin.branch_smoothing = 0.3
for i, (_, r) in enumerate(skel):
    sv = me.skin_vertices[0].data[i]
    sv.radius = r
    sv.use_root = (i == pelvis)
sub = body.modifiers.new("Sub", "SUBSURF")
sub.levels = 1
activate(body)
bpy.ops.object.modifier_apply(modifier="Skin")
bpy.ops.object.modifier_apply(modifier="Sub")
bpy.ops.object.shade_smooth()
body.data.materials.append(MAT["kulit"])

# ---------------------------------------------------------------- kepala
HC = Vector((0, 0.0, 1.49))
HR = Vector((0.088, 0.1, 0.118))
def head_surface(x, z):
    # titik permukaan depan kepala (y negatif) pada x, z dunia
    lx, lz = x / HR.x, (z - HC.z) / HR.z
    t = max(0.0, 1 - lx * lx - lz * lz)
    return HC.y - HR.y * math.sqrt(t)

bm = bmesh.new()
bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=16, radius=1)
for vert in bm.verts:
    p = vert.co
    x, y, z = p.x * HR.x, p.y * HR.y, p.z * HR.z
    if z < 0:  # rahang mengecil ke dagu
        k = 1 - 0.32 * (-z / HR.z) ** 1.5
        x *= k
        y = y * (1 - 0.15 * (-z / HR.z)) if y > 0 else y
    vert.co = HC + Vector((x, y, z))
for f in bm.faces:
    f.smooth = True
head = new_obj("Kepala", bm, ["kulit"])

# fitur wajah: ellipsoid kecil
def blob(name, c, r, mat, seg=10):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=max(4, seg // 2 + 1), radius=1)
    for vert in bm.verts:
        vert.co = Vector(c) + Vector((vert.co.x * r[0], vert.co.y * r[1], vert.co.z * r[2]))
    for f in bm.faces:
        f.smooth = True
    return new_obj(name, bm, [mat])

face = []
for s in (1, -1):
    ex, ez = s * 0.031, 1.497
    ey = head_surface(ex, ez)
    face.append(blob("Mata", (ex, ey + 0.004, ez), (0.019, 0.006, 0.012), "mata"))
    face.append(blob("Iris", (ex, ey - 0.0015, ez - 0.001), (0.0105, 0.003, 0.011), "iris"))
    face.append(blob("Alis", (s * 0.033, head_surface(s * 0.033, 1.522) - 0.001, 1.522),
                     (0.02, 0.004, 0.0035), "rambut", 8))
face.append(blob("Hidung", (0, head_surface(0, 1.468) - 0.006, 1.468), (0.011, 0.013, 0.016), "kulit"))
face.append(blob("Bibir", (0, head_surface(0, 1.432) + 0.001, 1.432), (0.019, 0.006, 0.0065), "bibir"))

# ---------------------------------------------------------------- rambut
def tube(pts, radii, mat="rambut", sides=6, flat=(1.45, 0.6)):
    # Helai tebal: tabung pipih mengikuti polyline, ujung meruncing.
    bm = bmesh.new()
    rings = []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        out = Vector((p.x - HC.x, p.y - HC.y, 0))
        out = out.normalized() if out.length > 1e-4 else Vector((0, 1, 0))
        sdir = t.cross(out).normalized()
        n = sdir.cross(t).normalized()
        r = radii[i]
        ring = []
        for k in range(sides):
            a = 2 * math.pi * k / sides
            ring.append(bm.verts.new(p + sdir * math.cos(a) * r * flat[0] + n * math.sin(a) * r * flat[1]))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for k in range(sides):
            bm.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
    bm.faces.new(list(reversed(rings[0])))
    tip = bm.verts.new(pts[-1] + (pts[-1] - pts[-2]).normalized() * radii[-1])
    for k in range(sides):
        bm.faces.new((rings[-1][k], rings[-1][(k + 1) % sides], tip))
    for f in bm.faces:
        f.smooth = True
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return new_obj("Helai", bm, [mat])

def smooth_path(ctrl, n=10):
    # Catmull-Rom lewat titik kontrol
    P = [ctrl[0]] + ctrl + [ctrl[-1]]
    out = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
        for j in range(n if i < len(P) - 3 else n + 1):
            t = j / n
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                              + (-p0 + 3 * p1 - 3 * p2 + p3) * t * t * t))
    return out

hair = []
# topi rambut: kulit kepala atas & belakang
bm = bmesh.new()
bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=14, radius=1)
cap_r = HR + Vector((0.012, 0.012, 0.012))
for vert in bm.verts:
    vert.co = HC + Vector((vert.co.x * cap_r.x, vert.co.y * cap_r.y, vert.co.z * cap_r.z)) + Vector((0, 0.004, 0.004))
kill = [vv for vv in bm.verts if (vv.co.z < HC.z + 0.02 and vv.co.y < HC.y + 0.02) or vv.co.z < HC.z - 0.06]
bmesh.ops.delete(bm, geom=kill, context="VERTS")
for f in bm.faces:
    f.smooth = True
hair.append(new_obj("TopiRambut", bm, ["rambut"]))

rng = np.random.default_rng(3)
for layer, (off, bottom, count) in enumerate(((0.014, 1.31, 17), (0.03, 1.27, 13))):
    for i in range(count):
        th = math.radians(-128 + 256 * (i + 0.5 * layer) / count)  # 0 = belakang (+Y), +-180 = depan
        d = Vector((math.sin(th), math.cos(th), 0))
        def at(o, z, w=0.0):
            return Vector((HC.x + d.x * (HR.x + o) + w * d.y, HC.y + d.y * (HR.y + o) - w * d.x, z))
        wav = (rng.random() - 0.5) * 0.03
        sidefront = abs(th) > math.radians(85)
        bot = bottom - (0.02 if sidefront else 0) + rng.random() * 0.03
        ctrl = [at(-0.05, 1.565), at(off * 0.5, 1.55), at(off, 1.47),
                at(off + 0.02, 1.40, wav), at(off + 0.045, (1.40 + bot) / 2, -wav),
                at(off + 0.075, bot, wav)]
        r0 = 0.03 + rng.random() * 0.007
        pts = smooth_path(ctrl, 4)
        radii = [r0 * (0.45 + 0.55 * min(1, k / 4)) * (1 - 0.75 * (k / (len(pts) - 1)) ** 1.6) for k in range(len(pts))]
        hair.append(tube(pts, radii))
# poni
for i in range(7):
    x = -0.066 + 0.022 * i
    zb = 1.528 + rng.random() * 0.008
    ctrl = [Vector((x * 0.6, -0.01, 1.585)), Vector((x * 0.9, -0.075, 1.59)),
            Vector((x, head_surface(x, 1.56) - 0.014, 1.56)), Vector((x * 1.05, head_surface(x, zb) - 0.012, zb))]
    pts = smooth_path(ctrl, 4)
    radii = [0.022 * (0.4 + 0.6 * min(1, k / 3)) * (1 - 0.7 * (k / (len(pts) - 1)) ** 2) for k in range(len(pts))]
    hair.append(tube(pts, radii, flat=(1.3, 0.45)))

# ---------------------------------------------------------------- gaun
RINGS = [  # z, rx, ry, geser y
    (1.352, 0.052, 0.052, 0.004), (1.33, 0.07, 0.062, 0.004), (1.30, 0.105, 0.078, 0.0),
    (1.25, 0.128, 0.093, -0.004), (1.20, 0.135, 0.103, -0.008), (1.15, 0.134, 0.103, -0.008),
    (1.09, 0.122, 0.092, -0.003), (1.035, 0.113, 0.087, 0.0), (1.005, 0.114, 0.088, 0.0),
    (0.95, 0.142, 0.112, 0.0), (0.88, 0.165, 0.132, 0.0), (0.80, 0.182, 0.150, 0.0),
    (0.71, 0.198, 0.166, 0.0), (0.625, 0.212, 0.180, 0.0)]
N = 40
bm = bmesh.new()
uvl = bm.loops.layers.uv.new()
rows = []
for ri, (z, rx, ry, sy) in enumerate(RINGS):
    row = []
    for k in range(N):
        a = 2 * math.pi * k / N
        zz = z + (0.012 * abs(math.sin(a * 9)) if ri == len(RINGS) - 1 else 0)  # kelim bergelombang
        row.append(bm.verts.new((rx * math.sin(a), ry * -math.cos(a) + sy, zz)))
    rows.append(row)
for ri in range(len(rows) - 1):
    for k in range(N):
        k2 = (k + 1) % N
        f = bm.faces.new((rows[ri][k], rows[ri + 1][k], rows[ri + 1][k2], rows[ri][k2]))
        f.smooth = True
        for loop, (rr, kk) in zip(f.loops, ((ri, k), (ri + 1, k), (ri + 1, k + 1), (ri, k + 1))):
            loop[uvl].uv = (kk / N * 3, (RINGS[rr][0] - 0.6) * 4)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
dress = new_obj("Gaun", bm, ["gaun"])
# pastikan normal menghadap keluar
activate(dress)
dress.data.update()
if dress.data.polygons[N * 5].normal.dot(Vector(dress.data.polygons[N * 5].center).to_3d() * Vector((1, 1, 0))) < 0:
    dress.data.flip_normals()

# ---------------------------------------------------------------- sepatu & gelang
shoes = []
for s in (1, -1):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=10, radius=1)
    for vert in bm.verts:
        p = vert.co
        y = p.y * (0.125 if p.y < 0 else 0.08)
        vert.co = Vector((s * 0.09 + p.x * 0.05, -0.035 + y, max(0.0, 0.03 + p.z * 0.034)))
    for f in bm.faces:
        f.smooth = True
    shoes.append(new_obj("Sepatu", bm, ["sepatu"]))

bm = bmesh.new()
bmesh.ops.create_cone(bm, cap_ends=False, segments=16, radius1=0.04, radius2=0.04, depth=0.018)
wr = skel[J["R"]["wr"]][0]
el = skel[J["R"]["el"]][0]
axis = (wr - el).normalized()
rot = Vector((0, 0, 1)).rotation_difference(axis).to_matrix().to_4x4()
bmesh.ops.transform(bm, matrix=Matrix.Translation(wr + axis * -0.025) @ rot, verts=bm.verts)
bmesh.ops.solidify(bm, geom=bm.faces, thickness=0.008)
for f in bm.faces:
    f.smooth = True
bracelet = new_obj("Gelang", bm, ["perak"])

# ---------------------------------------------------------------- rangka
arm_data = bpy.data.armatures.new("Rangka")
rig = bpy.data.objects.new("Rangka", arm_data)
scene.collection.objects.link(rig)
activate(rig)
bpy.ops.object.mode_set(mode="EDIT")
eb = arm_data.edit_bones
def bone(name, h, t, parent=None, connect=False):
    b = eb.new(name)
    b.head, b.tail = Vector(h), Vector(t)
    b.roll = 0
    if parent:
        b.parent = eb[parent]
        b.use_connect = connect
    return b
bone("hips", (0, 0, 0.88), (0, 0, 1.03))
bone("spine", (0, 0, 1.03), (0, 0, 1.15), "hips", True)
bone("chest", (0, 0, 1.15), (0, 0, 1.30), "spine", True)
bone("neck", (0, 0, 1.30), (0, 0.005, 1.42), "chest", True)
bone("head", (0, 0.005, 1.42), (0, 0.005, 1.63), "neck", True)
for tag in "LR":
    j = J[tag]
    P = lambda key: skel[j[key]][0]
    bone(f"upper_arm.{tag}", P("sh"), P("el"), "chest")
    bone(f"forearm.{tag}", P("el"), P("wr"), f"upper_arm.{tag}", True)
    bone(f"hand.{tag}", P("wr"), P("ht"), f"forearm.{tag}", True)
    bone(f"thigh.{tag}", P("hp"), P("kn"), "hips")
    bone(f"shin.{tag}", P("kn"), P("an"), f"thigh.{tag}", True)
    bone(f"foot.{tag}", P("an"), P("to"), f"shin.{tag}", True)
bpy.ops.object.mode_set(mode="OBJECT")
BONES = {b.name: (b.head_local.copy(), b.tail_local.copy()) for b in arm_data.bones}

def seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
    return (p - (a + ab * t)).length

def set_weights(ob, fn):
    groups = {}
    for vert in ob.data.vertices:
        for name, w in fn(ob.matrix_world @ vert.co).items():
            if w <= 0:
                continue
            g = groups.get(name) or ob.vertex_groups.new(name=name)
            groups[name] = g
            g.add([vert.index], w, "REPLACE")

BODY_BONES = [n for n in BONES if n != "head"] + ["head"]
def body_weights(p):
    scores = []
    for n in BODY_BONES:
        a, b = BONES[n]
        if n.startswith(("hand", "foot")):
            pass
        d = seg_dist(p, a, b)
        scores.append((1 / (d ** 4 + 1e-7), n))
    scores.sort(reverse=True)
    top = scores[:2]
    tot = sum(s for s, _ in top)
    return {n: s / tot for s, n in top}

def dress_weights(p):
    z = p.z
    if z > 1.15:
        return {"chest": 1.0}
    if z > 1.03:
        t = (z - 1.03) / 0.12
        return {"chest": t, "spine": 1 - t}
    if z > 0.95:
        t = (z - 0.95) / 0.08
        return {"spine": t, "hips": 1 - t}
    t = min(1.0, (0.95 - z) / 0.33)
    wl = t * 0.55 * min(1.0, max(0.0, 0.5 + p.x / 0.16))
    wr = t * 0.55 * min(1.0, max(0.0, 0.5 - p.x / 0.16))
    return {"hips": 1 - wl - wr, "thigh.L": wl, "thigh.R": wr}

set_weights(body, body_weights)
for o in [head] + face + hair:
    set_weights(o, lambda p: {"head": 1.0})
set_weights(dress, dress_weights)
set_weights(shoes[0], lambda p: {"foot.L": 0.7, "shin.L": 0.3} if p.y > -0.02 else {"foot.L": 1.0})
set_weights(shoes[1], lambda p: {"foot.R": 0.7, "shin.R": 0.3} if p.y > -0.02 else {"foot.R": 1.0})
set_weights(bracelet, lambda p: {"forearm.R": 1.0})

# gabung jadi satu mesh
parts = [body, head, dress, bracelet] + face + hair + shoes
for o in bpy.context.view_layer.objects:
    o.select_set(o in parts)
bpy.context.view_layer.objects.active = body
bpy.ops.object.join()
body.name = "Wanita"
body.data.name = "Wanita"
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
mod = body.modifiers.new("Rangka", "ARMATURE")
mod.object = rig
body.parent = rig

# ---------------------------------------------------------------- animasi
REST = {b.name: b.matrix_local.to_3x3() for b in arm_data.bones}
for pb in rig.pose.bones:
    pb.rotation_mode = "QUATERNION"

def rot(name, axis, ang):
    # rotasi pada sumbu dunia -> rotasi lokal tulang
    B = REST[name]
    q = Quaternion(Vector(axis), ang).to_matrix()
    return (B.inverted() @ q @ B).to_quaternion()

def pose(frame, rots, hip_up=0.0):
    for pb in rig.pose.bones:
        q = Quaternion()
        for axis, ang in rots.get(pb.name, []):
            q = rot(pb.name, axis, ang) @ q
        pb.rotation_quaternion = q
        pb.keyframe_insert("rotation_quaternion", frame=frame)
    hp = rig.pose.bones["hips"]
    hp.location = (0, hip_up, 0)  # sumbu Y tulang hips = atas
    hp.keyframe_insert("location", frame=frame)

X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
ARM_DOWN = 0.2

def make_action(name, length, fn, steps):
    act = bpy.data.actions.new(name)
    rig.animation_data_create()
    rig.animation_data.action = act
    for i in range(steps + 1):
        f = length * i / steps
        rots, up = fn(2 * math.pi * i / steps)
        pose(f, rots, up)
    track = rig.animation_data.nla_tracks.new()
    track.name = name
    track.strips.new(name, 0, act)
    rig.animation_data.action = None
    return act

def idle(p):
    b = math.sin(p)
    return {
        "chest": [(X, 0.015 * b)],
        "spine": [(Y, 0.01 * math.sin(p + 0.5))],
        "head": [(X, -0.01 * b)],
        "upper_arm.L": [(Y, ARM_DOWN + 0.02 * b), (X, 0.02)],
        "upper_arm.R": [(Y, -ARM_DOWN - 0.02 * b), (X, 0.02)],
        "forearm.L": [(X, -0.12)], "forearm.R": [(X, -0.12)],
    }, 0.0

def walk(p):
    s, c = math.sin(p), math.cos(p)
    knee = lambda ph: 0.12 + 0.95 * max(0.0, math.cos(ph)) ** 1.5
    return {
        "hips": [(Z, -0.07 * s), (X, 0.04)],
        "spine": [(X, 0.03)],
        "chest": [(Z, 0.11 * s)],
        "neck": [(Z, -0.05 * s)],
        "thigh.L": [(X, -0.55 * s)],
        "thigh.R": [(X, 0.55 * s)],
        "shin.L": [(X, knee(p))],
        "shin.R": [(X, knee(p + math.pi))],
        "foot.L": [(X, -0.25 * max(0.0, -c))],
        "foot.R": [(X, -0.25 * max(0.0, c))],
        "upper_arm.L": [(Y, ARM_DOWN), (X, 0.42 * s)],
        "upper_arm.R": [(Y, -ARM_DOWN), (X, -0.42 * s)],
        "forearm.L": [(X, -0.45 - 0.15 * max(0.0, -s))],
        "forearm.R": [(X, -0.45 - 0.15 * max(0.0, s))],
    }, 0.025 * math.cos(2 * p) - 0.012

make_action("idle", 60, idle, 16)
make_action("walk", 30, walk, 16)

# ---------------------------------------------------------------- ekspor
tris = sum(len(p.vertices) - 2 for p in body.data.polygons)
print("SEGITIGA", tris)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=OUT_GLB, export_format="GLB", use_selection=True,
                          export_apply=False, export_animations=True,
                          export_animation_mode="NLA_TRACKS", export_yup=True)

# ---------------------------------------------------------------- render cek
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.light = "STUDIO"
scene.display.shading.color_type = "TEXTURE"
scene.render.resolution_x, scene.render.resolution_y = 420, 760
scene.render.film_transparent = False
world = bpy.data.worlds.new("W")
scene.world = world
world.color = (0.7, 0.7, 0.7)
cam_data = bpy.data.cameras.new("Cam")
cam_data.type = "ORTHO"
cam_data.ortho_scale = 1.95
cam = bpy.data.objects.new("Cam", cam_data)
scene.collection.objects.link(cam)
scene.camera = cam

def shot(tag, frame, track=None):
    for t in rig.animation_data.nla_tracks:
        t.mute = (t.name != track) if track else True
    scene.frame_set(int(frame))
    if track is None:
        for pb in rig.pose.bones:
            pb.rotation_quaternion = Quaternion()
            pb.location = (0, 0, 0)
    views = [("depan", (0, -4, 0.85), (math.pi / 2, 0, 0)),
             ("samping_kiri", (4, 0, 0.85), (math.pi / 2, 0, math.pi / 2)),
             ("belakang", (0, 4, 0.85), (math.pi / 2, 0, math.pi)),
             ("samping_kanan", (-4, 0, 0.85), (math.pi / 2, 0, -math.pi / 2))]
    for n, loc, r in views:
        cam.location = loc
        cam.rotation_euler = r
        scene.render.filepath = f"{RENDER_DIR}/{tag}_{n}.png"
        bpy.ops.render.render(write_still=True)

shot("rest", 0)
shot("walk", 7, "walk")
print("SELESAI")
