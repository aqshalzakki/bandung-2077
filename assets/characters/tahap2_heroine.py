# Tahap 2 heroine: salinan dalam memori -> skala 1.6 m, pivot di antara kaki,
# decimate ~28k segitiga (wajah & tangan dilindungi), tekstur 1K, ekspor FBX.
# File GLB asli tidak pernah disimpan ulang.
import bpy, bmesh, sys, math, os
from mathutils import Vector, Matrix
argv = sys.argv[sys.argv.index("--") + 1:]
SRC, FBX, TEXDIR, RENDER = argv
TARGET, TINGGI = 28000, 1.6

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
ob = next(o for o in bpy.data.objects if o.type == "MESH")
ob.name = "Heroine"
bpy.context.view_layer.objects.active = ob
ob.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = ob.data
tri0 = sum(len(p.vertices) - 2 for p in me.polygons)

scene = bpy.context.scene
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.light = "FLAT"
scene.display.shading.color_type = "TEXTURE"
w = bpy.data.worlds.new("W"); scene.world = w; w.color = (0.75, 0.75, 0.75)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scene.collection.objects.link(cam); scene.camera = cam
cam.data.type = "ORTHO"
def closeup(tag, top, hand_tip, unit):
    # wajah lalu tangan kanan karakter (-X), dalam ukuran relatif tinggi
    scene.render.resolution_x = scene.render.resolution_y = 700
    cam.data.ortho_scale = 0.2 * unit
    cam.location = Vector((0, -3, top - 0.085 * unit)); cam.rotation_euler = (math.pi / 2, 0, 0)
    scene.render.filepath = f"{RENDER}/{tag}_wajah.png"; bpy.ops.render.render(write_still=True)
    cam.data.ortho_scale = 0.16 * unit
    cam.location = Vector((hand_tip.x, -3, hand_tip.z + 0.06 * unit))
    scene.render.filepath = f"{RENDER}/{tag}_tangan.png"; bpy.ops.render.render(write_still=True)
    # wireframe tipis di atas tekstur untuk melihat kerapatan
    scene.display.shading.show_xray = False
zs0 = [v.co.z for v in me.vertices]
closeup("sebelum", max(zs0), Vector((-0.392, -0.057, -0.119)), 1.9)

# 1. gabung verteks di sambungan UV (UV per-loop tetap utuh)
bm = bmesh.new(); bm.from_mesh(me)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
closed = all(e.is_manifold for e in bm.edges)
bm.to_mesh(me); bm.free()
if me.has_custom_normals:
    bpy.ops.mesh.customdata_custom_splitnormals_clear()

# 2. grup "lindung": wajah dan tangan (koordinat asli model, tinggi 1.9 m)
def bobot(p):
    w = 0.0
    if p.z > 0.60 and p.y < 0.0:  # bagian depan kepala: wajah + poni
        w = max(w, min(1.0, (p.z - 0.60) / 0.04) * min(1.0, -p.y / 0.03))
    for s in (1, -1):  # tangan: bola di sekitar telapak, ujung jari z -0.12
        d = (p - Vector((0.375 * s, -0.05, -0.03))).length
        w = max(w, min(1.0, max(0.0, (0.14 - d) / 0.03)))
    return w
g = ob.vertex_groups.new(name="lindung")
lindung0 = 0
for v in me.vertices:
    w = bobot(v.co)
    if w > 0:
        g.add([v.index], w, "REPLACE")
        lindung0 += w > 0.5
def tri_lindung(mesh, grp_index):
    ws = {}
    for v in mesh.vertices:
        for gg in v.groups:
            if gg.group == grp_index and gg.weight > 0.5:
                ws[v.index] = 1
    return sum(1 for p in mesh.polygons if all(i in ws for i in p.vertices))
tri_l0 = tri_lindung(me, g.index)

# 3. decimate: cari rasio yang memberi ~TARGET segitiga
mod = ob.modifiers.new("Decimate", "DECIMATE")
mod.decimate_type = "COLLAPSE"
mod.use_collapse_triangulate = True
mod.vertex_group = "lindung"
mod.invert_vertex_group = True
mod.vertex_group_factor = 1.0
def hitung(r):
    mod.ratio = r
    dg = bpy.context.evaluated_depsgraph_get()
    em = ob.evaluated_get(dg).to_mesh()
    n = sum(len(p.vertices) - 2 for p in em.polygons)
    ob.evaluated_get(dg).to_mesh_clear()
    return n
lo, hi = 0.2, 0.6
for _ in range(14):
    mid = (lo + hi) / 2
    if hitung(mid) > TARGET: hi = mid
    else: lo = mid
mod.ratio = (lo + hi) / 2
bpy.ops.object.modifier_apply(modifier="Decimate")
tri1 = sum(len(p.vertices) - 2 for p in me.polygons)
tri_l1 = tri_lindung(me, ob.vertex_groups["lindung"].index)
bm = bmesh.new(); bm.from_mesh(me)
closed1 = all(e.is_manifold for e in bm.edges)
bm.free()
bpy.ops.object.shade_smooth()

# 4. skala 1.6 m, pivot di antara kaki pada lantai
zs = [v.co.z for v in me.vertices]
h = max(zs) - min(zs)
kaki = [v.co for v in me.vertices if v.co.z < min(zs) + 0.05]
cx = (min(p.x for p in kaki) + max(p.x for p in kaki)) / 2
cy = (min(p.y for p in kaki) + max(p.y for p in kaki)) / 2
s = TINGGI / h
me.transform(Matrix.Scale(s, 4) @ Matrix.Translation((-cx, -cy, -min(zs))))
me.update()
ob.vertex_groups.clear()  # grup bantu, jangan ikut ke Mixamo

# 5. tekstur 1K, simpan ke file supaya bisa ditanam di FBX
os.makedirs(TEXDIR, exist_ok=True)
mat = me.materials[0]
mat.use_backface_culling = closed1  # setara doubleSided = false
nama = {}
for n in mat.node_tree.nodes:
    if n.type == "TEX_IMAGE":
        users = [l.to_socket.name for o in n.outputs for l in o.links]
        tag = "basecolor" if "Base Color" in users else ("normal" if any(l.to_node.type == "NORMAL_MAP" for o in n.outputs for l in o.links) else "orm")
        im = n.image
        im.scale(1024, 1024)
        ext = "jpg" if tag == "basecolor" else "png"
        im.filepath_raw = os.path.join(TEXDIR, f"heroine_{tag}.{ext}")
        im.file_format = "JPEG" if ext == "jpg" else "PNG"
        im.save()
        im.unpack(method="REMOVE") if im.packed_file else None
        im.filepath = im.filepath_raw
        im.reload()
        im.name = f"heroine_{tag}"
        nama[tag] = list(im.size)

# 6. ekspor FBX untuk Mixamo, tekstur ditanam
bpy.ops.object.select_all(action="DESELECT")
ob.select_set(True)
bpy.ops.export_scene.fbx(filepath=FBX, use_selection=True, object_types={"MESH"},
                         path_mode="COPY", embed_textures=True, add_leaf_bones=False,
                         mesh_smooth_type="FACE", apply_scale_options="FBX_SCALE_ALL")

zs = [v.co.z for v in me.vertices]
xs = [v.co.x for v in me.vertices]; ys = [v.co.y for v in me.vertices]
print("HASIL", dict(tri_awal=tri0, tri_akhir=tri1, rasio=round(mod.ratio if False else (lo + hi) / 2, 4),
      tri_wajah_tangan_awal=tri_l0, tri_wajah_tangan_akhir=tri_l1,
      tertutup_sebelum=closed, tertutup_sesudah=closed1, backface_cull=mat.use_backface_culling,
      tinggi=round(max(zs) - min(zs), 4), z_min=round(min(zs), 4),
      x=(round(min(xs), 3), round(max(xs), 3)), y=(round(min(ys), 3), round(max(ys), 3)),
      skala=round(s, 4), tekstur=nama, verts=len(me.vertices)))

# 7. render 4 sisi sesudah (bingkai otomatis, sama seperti render sebelum)
scene.render.resolution_x, scene.render.resolution_y = 600, 1000
H = max(zs) - min(zs)
cam.data.ortho_scale = H * 1.1
c = Vector(((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, (min(zs) + max(zs)) / 2))
dist = 6
for n, d, r in [("depan", (0, -1, 0), (math.pi / 2, 0, 0)), ("samping_kiri", (1, 0, 0), (math.pi / 2, 0, math.pi / 2)),
                ("belakang", (0, 1, 0), (math.pi / 2, 0, math.pi)), ("samping_kanan", (-1, 0, 0), (math.pi / 2, 0, -math.pi / 2))]:
    cam.location = c + Vector(d) * dist
    cam.rotation_euler = r
    scene.render.filepath = f"{RENDER}/sesudah_{n}.png"
    bpy.ops.render.render(write_still=True)
closeup("sesudah", max(zs), Vector(((-0.392 - cx) * s, (-0.057 - cy) * s, (-0.119 - min(zs0)) * s)), TINGGI)
print("SELESAI")
