import os
import re
import math
import zipfile
import bpy
import bmesh
from mathutils import Vector

BASE = r"d:\Learn\Projects\experiment\Games\Bandung2077\assets\characters\neon_sentinel"
SUMBER_DIR = os.path.join(BASE, "sumber", "Meshy_AI_Neon_Sentinel_20261216_texture_fbx")
SRC_FBX = os.path.join(SUMBER_DIR, "Meshy_AI_Neon_Sentinel_20261216_texture.fbx")
SRC_TEX = os.path.join(SUMBER_DIR, "Meshy_AI_Neon_Sentinel_20261216_texture.png")
PREVIEW_DIR = r"d:\Learn\Projects\experiment\Games\Bandung2077\preview\neon-sentinel"
TMP_DIR = os.path.join(BASE, "tmp")
os.makedirs(TMP_DIR, exist_ok=True)
os.makedirs(PREVIEW_DIR, exist_ok=True)

TARGET_TRIS = 25000
TARGET_TINGGI = 1.75
ROT_Z_DEG = 0.0

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=SRC_FBX)

# Hapus non-mesh dan gabung seluruh mesh menjadi satu objek
for o in list(bpy.data.objects):
    if o.type != "MESH":
        bpy.data.objects.remove(o, do_unlink=True)

meshes = [o for o in bpy.data.objects if o.type == "MESH"]
if not meshes:
    raise RuntimeError("Tidak ada mesh di FBX sumber.")

bpy.ops.object.select_all(action="DESELECT")
for o in meshes:
    o.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
if len(meshes) > 1:
    bpy.ops.object.join()

ob = bpy.context.view_layer.objects.active
ob.parent = None
ob.modifiers.clear()
ob.vertex_groups.clear()
ob.name = ob.data.name = "NeonSentinel"
me = ob.data
if me.shape_keys:
    ob.shape_key_clear()

if abs(ROT_Z_DEG) > 0.01:
    ob.rotation_euler.z += math.radians(ROT_Z_DEG)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

# Normalisasi tinggi ke 1.75 m, kaki di Z = 0, pusat X/Y di (0, 0)
pts = [v.co for v in me.vertices]
xs = [p.x for p in pts]
ys = [p.y for p in pts]
zs = [p.z for p in pts]
tinggi_awal = max(zs) - min(zs)
skala = TARGET_TINGGI / max(0.001, tinggi_awal)
ob.scale = (skala, skala, skala)
bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)

pts = [v.co for v in me.vertices]
cx = (min(p.x for p in pts) + max(p.x for p in pts)) * 0.5
cy = (min(p.y for p in pts) + max(p.y for p in pts)) * 0.5
min_z = min(p.z for p in pts)
ob.location = (-cx, -cy, -min_z)
bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)

# Bersihkan geometri
bm = bmesh.new()
bm.from_mesh(me)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-6)
loose = [v for v in bm.verts if not v.link_faces]
if loose:
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
tri_awal = sum(max(0, len(f.verts) - 2) for f in bm.faces)
bm.to_mesh(me)
bm.free()

if me.has_custom_normals:
    bpy.ops.mesh.customdata_custom_splitnormals_clear()
for attr_name in ("sharp_face", "sharp_edge"):
    attr = me.attributes.get(attr_name)
    if attr is not None:
        me.attributes.remove(attr)

# Decimate jika > 26k tris
if tri_awal > 26000:
    mod = ob.modifiers.new("Decimate", "DECIMATE")
    mod.decimate_type = "COLLAPSE"
    mod.ratio = TARGET_TRIS / float(tri_awal)
    mod.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=mod.name)

bm = bmesh.new()
bm.from_mesh(me)
bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
for f in bm.faces:
    f.smooth = True
tri_akhir = len(bm.faces)
bm.to_mesh(me)
bm.free()

# Siapkan tekstur 1K dan material bersih
tex_1k = os.path.join(TMP_DIR, "neon_sentinel_albedo.png")
img = bpy.data.images.load(SRC_TEX)
if img.size[0] != 1024 or img.size[1] != 1024:
    img.scale(1024, 1024)
img.filepath_raw = tex_1k
img.file_format = "PNG"
img.save()

me.materials.clear()
mat = bpy.data.materials.new("NeonSentinelMat")
mat.use_nodes = True
nt = mat.node_tree
bsdf = nt.nodes.get("Principled BSDF")
tex_node = nt.nodes.new("ShaderNodeTexImage")
tex_node.image = bpy.data.images.load(tex_1k)
nt.links.new(tex_node.outputs["Color"], bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value = 0.55
me.materials.append(mat)

# Render preview cepat Workbench (depan & samping)
scene = bpy.context.scene
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.light = "FLAT"
scene.display.shading.color_type = "TEXTURE"
w = bpy.data.worlds.new("W")
scene.world = w
w.color = (0.16, 0.19, 0.24)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scene.collection.objects.link(cam)
scene.camera = cam
cam.data.type = "ORTHO"
cam.data.ortho_scale = 2.05
scene.render.resolution_x = 900
scene.render.resolution_y = 900

cam.location = Vector((0.0, -3.5, 0.88))
cam.rotation_euler = (math.pi / 2.0, 0.0, 0.0)
scene.render.filepath = os.path.join(PREVIEW_DIR, "depan.png")
bpy.ops.render.render(write_still=True)

cam.location = Vector((3.5, 0.0, 0.88))
cam.rotation_euler = (math.pi / 2.0, 0.0, math.pi / 2.0)
scene.render.filepath = os.path.join(PREVIEW_DIR, "samping.png")
bpy.ops.render.render(write_still=True)

# Ekspor OBJ + MTL + PNG lalu kemas ke neon_sentinel_mixamo.zip
bpy.ops.object.select_all(action="DESELECT")
ob.select_set(True)
bpy.context.view_layer.objects.active = ob

obj_path = os.path.join(TMP_DIR, "neon_sentinel.obj")
mtl_path = os.path.join(TMP_DIR, "neon_sentinel.mtl")
bpy.ops.wm.obj_export(
    filepath=obj_path,
    export_selected_objects=True,
    global_scale=100.0,
    forward_axis="NEGATIVE_Z",
    up_axis="Y",
    export_materials=True,
    path_mode="COPY",
    export_uv=True,
    export_normals=True,
)

with open(mtl_path, "r", encoding="utf-8") as f:
    mtl_txt = f.read()
mtl_txt = re.sub(r"(?m)^Ka\s+.*$", "Ka 0.050000 0.050000 0.050000\nKd 0.850000 0.850000 0.850000", mtl_txt)
mtl_txt = re.sub(r"(?m)^Ks\s+.*$", "Ks 0.050000 0.050000 0.050000", mtl_txt)
mtl_txt = re.sub(r"(?m)^map_Kd\s+.*$", "map_Kd neon_sentinel_albedo.png", mtl_txt)
with open(mtl_path, "w", encoding="utf-8") as f:
    f.write(mtl_txt)

zip_path = os.path.join(BASE, "neon_sentinel_mixamo.zip")
with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as zf:
    zf.write(obj_path, "neon_sentinel.obj")
    zf.write(mtl_path, "neon_sentinel.mtl")
    zf.write(tex_1k, "neon_sentinel_albedo.png")

fbx_out = os.path.join(BASE, "neon_sentinel_mixamo.fbx")
bpy.ops.export_scene.fbx(
    filepath=fbx_out,
    use_selection=True,
    object_types={"MESH"},
    path_mode="COPY",
    embed_textures=True,
    axis_forward="-Z",
    axis_up="Y",
)

zs_fin = [v.co.z for v in me.vertices]
tinggi_fin = max(zs_fin) - min(zs_fin)
print(
    f"NEON_SENTINEL_OK tris={tri_awal}->{tri_akhir} tinggi={tinggi_fin:.3f} "
    f"zip_kb={os.path.getsize(zip_path)/1024:.1f} fbx_kb={os.path.getsize(fbx_out)/1024:.1f}"
)
