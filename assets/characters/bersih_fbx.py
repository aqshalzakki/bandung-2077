# Bersihkan heroine_mixamo.fbx untuk Mixamo tanpa memodelkan ulang:
# satu mesh, tanpa armature/empty, transform di-apply, vertex ganda & face
# degenerate dibuang, normal custom/sharp dihapus, sumbu Y-up dipanggang ke
# verteks. Ekspor FBX baru + OBJ zip cadangan.
import bpy, bmesh, sys, os, zipfile, math
argv = sys.argv[sys.argv.index("--") + 1:]
SRC, OUT_FBX, OUT_ZIP, TMP = argv
os.makedirs(TMP, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=SRC)

laporan = {"objek_awal": [(o.name, o.type) for o in bpy.data.objects]}
for o in list(bpy.data.objects):
    if o.type != "MESH":
        bpy.data.objects.remove(o, do_unlink=True)
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
for o in meshes:
    o.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
if len(meshes) > 1:
    bpy.ops.object.join()
ob = bpy.context.view_layer.objects.active
ob.parent = None
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
ob.modifiers.clear()
ob.vertex_groups.clear()
ob.name = ob.data.name = "heroine"
me = ob.data
if me.shape_keys:
    ob.shape_key_clear()

bm = bmesh.new(); bm.from_mesh(me)
v0, f0 = len(bm.verts), len(bm.faces)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-6)
loose = [v for v in bm.verts if not v.link_faces]
bmesh.ops.delete(bm, geom=loose, context="VERTS")
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
laporan.update(verts=(v0, len(bm.verts)), faces=(f0, len(bm.faces)), loose_dibuang=len(loose))
bm.to_mesh(me); bm.free()
if me.has_custom_normals:
    bpy.ops.mesh.customdata_custom_splitnormals_clear()
for name in ("sharp_face", "sharp_edge"):
    a = me.attributes.get(name)
    if a:
        me.attributes.remove(a)
for p in me.polygons:
    p.use_smooth = True
laporan["validate_perlu_fix"] = me.validate(verbose=False)
laporan["uv"] = [u.name for u in me.uv_layers]

# tekstur: simpan ke file agar bisa ditanam (FBX) dan dibawa (OBJ)
texfiles = []
for im in bpy.data.images:
    if im.size[0] == 0:
        continue
    ext = "jpg" if "base" in im.name.lower() else "png"
    path = os.path.join(TMP, f"{im.name.split('.')[0]}.{ext}")
    im.filepath_raw = path
    im.file_format = "JPEG" if ext == "jpg" else "PNG"
    im.save()
    if im.packed_file:
        im.unpack(method="REMOVE")
    im.filepath = path
    texfiles.append(path)
laporan["tekstur"] = [os.path.basename(p) for p in texfiles]

bpy.ops.object.select_all(action="DESELECT")
ob.select_set(True)
bpy.context.view_layer.objects.active = ob
bpy.ops.export_scene.fbx(filepath=OUT_FBX, use_selection=True, object_types={"MESH"},
                         apply_unit_scale=True, apply_scale_options="FBX_SCALE_ALL",
                         axis_forward="-Z", axis_up="Y", bake_space_transform=True,
                         mesh_smooth_type="OFF", use_tspace=False, use_mesh_modifiers=False,
                         add_leaf_bones=False, path_mode="COPY", embed_textures=True)

obj = os.path.join(TMP, "heroine.obj")
bpy.ops.wm.obj_export(filepath=obj, export_selected_objects=True, export_materials=True,
                      path_mode="STRIP", forward_axis="NEGATIVE_Z", up_axis="Y",
                      export_normals=True, export_uv=True, export_triangulated_mesh=True)
with zipfile.ZipFile(OUT_ZIP, "w", zipfile.ZIP_DEFLATED) as z:
    for p in [obj, os.path.join(TMP, "heroine.mtl")] + texfiles:
        z.write(p, os.path.basename(p))
    laporan["zip"] = z.namelist()
print("BERSIH", laporan)
