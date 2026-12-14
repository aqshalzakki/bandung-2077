"""Bangun 3 prop destructible utuh + 6 pecahan pre-fractured per prop dengan Blender 5.3:
1. PetiUtuh + PetiPecah_0..5 (peti kayu)
2. PotUtuh + PotPecah_0..5 (pot keramik/terakota trotoar)
3. KacaUtuh + KacaPecah_0..5 (panel kaca etalase berbingkai)

Setiap pecahan dipotong memakai bmesh.ops.bisect_plane dan ditutup permukaannya,
lalu titik pusat mesh digeser ke pusat massanya (offset disimpan di lokasi objek Blender).
"""

import math
import sys
import bpy
import bmesh
from mathutils import Matrix, Vector


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, rgba, roughness=0.7, metallic=0.1, alpha=1.0, emission=None, emission_str=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if alpha < 1.0:
        bsdf.inputs["Alpha"].default_value = alpha
        mat.blend_method = "BLEND"
    if emission is not None and emission_str > 0.0:
        bsdf.inputs["Emission Color"].default_value = emission
        bsdf.inputs["Emission Strength"].default_value = emission_str
    return mat


def add_box(bm, size, center, rot=(0, 0, 0), mat_idx=0):
    res = bmesh.ops.create_cube(bm, size=1.0)
    verts = res["verts"]
    mat = (
        Matrix.Translation(center)
        @ Matrix.Rotation(rot[2], 4, "Z")
        @ Matrix.Rotation(rot[1], 4, "Y")
        @ Matrix.Rotation(rot[0], 4, "X")
        @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
    )
    bmesh.ops.transform(bm, matrix=mat, verts=verts)
    for f in bm.faces:
        if any(v in verts for v in f.verts):
            f.material_index = mat_idx


def add_cone(bm, r1, r2, depth, center, segs=10, mat_idx=0):
    res = bmesh.ops.create_cone(
        bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth
    )
    verts = res["verts"]
    bmesh.ops.transform(bm, matrix=Matrix.Translation(center), verts=verts)
    for f in bm.faces:
        if any(v in verts for v in f.verts):
            f.material_index = mat_idx


def bisect_split(bm_src, plane_co, plane_no, cut_mat_idx):
    """Belah bmesh menjadi dua pecahan padat tertutup."""
    out = []
    for keep_inner in (True, False):
        bm = bm_src.copy()
        geom = list(bm.verts) + list(bm.edges) + list(bm.faces)
        ret = bmesh.ops.bisect_plane(
            bm,
            geom=geom,
            plane_co=plane_co,
            plane_no=plane_no.normalized(),
            clear_outer=keep_inner,
            clear_inner=not keep_inner,
        )
        cut_edges = [g for g in ret.get("geom_cut", []) if isinstance(g, bmesh.types.BMEdge) and g.is_valid]
        if cut_edges:
            try:
                fill = bmesh.ops.edgenet_fill(bm, edges=cut_edges)
                for f in fill.get("faces", []):
                    f.material_index = cut_mat_idx
            except RuntimeError:
                pass
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if len(bm.verts) >= 4 and len(bm.faces) >= 4:
            out.append(bm)
        else:
            bm.free()
    bm_src.free()
    return out


def fracture_to_6(bm_base, planes, cut_mat_idx):
    """Potong berurutan hingga menghasilkan 6 pecahan padat."""
    pieces = [bm_base.copy()]
    for plane_co, plane_no in planes:
        if len(pieces) >= 6:
            break
        # Pilih pecahan dengan volume/jumlah verteks terbanyak untuk dibelah
        pieces.sort(key=lambda b: len(b.verts), reverse=True)
        target = pieces.pop(0)
        pieces.extend(bisect_split(target, plane_co, plane_no, cut_mat_idx))
    return pieces[:6]


def create_obj_from_bm(name, bm, mats, recenter=False):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    loc = Vector((0.0, 0.0, 0.0))
    if recenter and len(bm.verts) > 0:
        loc = sum((v.co for v in bm.verts), Vector()) / float(len(bm.verts))
        bmesh.ops.transform(bm, matrix=Matrix.Translation(-loc), verts=bm.verts)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for m in mats:
        mesh.materials.append(m)
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    bpy.context.collection.objects.link(obj)
    return obj


def build_peti(mats):
    # Mat: 0=Kayu, 1=KayuGelap
    bm = bmesh.new()
    # Badan peti 0.84 x 0.84 x 0.78 (Z-up Blender: X=0.84, Y=0.84, Z=0.78)
    add_box(bm, (0.78, 0.78, 0.74), (0.0, 0.0, 0.39), mat_idx=0)
    # Rangka penguat luar
    for sx in (-0.39, 0.39):
        add_box(bm, (0.07, 0.84, 0.78), (sx, 0.0, 0.39), mat_idx=1)
    for sy in (-0.39, 0.39):
        add_box(bm, (0.84, 0.07, 0.78), (0.0, sy, 0.39), mat_idx=1)
    add_box(bm, (0.85, 0.85, 0.07), (0.0, 0.0, 0.76), mat_idx=1)
    add_box(bm, (0.85, 0.85, 0.07), (0.0, 0.0, 0.035), mat_idx=1)

    planes = [
        (Vector((0.02, 0.0, 0.39)), Vector((1.0, 0.22, 0.14))),
        (Vector((-0.05, 0.03, 0.42)), Vector((0.18, 1.0, -0.20))),
        (Vector((0.0, -0.02, 0.38)), Vector((-0.15, 0.25, 1.0))),
        (Vector((0.18, 0.12, 0.40)), Vector((0.85, -0.45, 0.28))),
        (Vector((-0.16, -0.10, 0.36)), Vector((0.75, 0.55, -0.32))),
    ]
    shards = fracture_to_6(bm, planes, cut_mat_idx=1)
    objs = [create_obj_from_bm("PetiUtuh", bm, mats, recenter=False)]
    for i, sh in enumerate(shards):
        objs.append(create_obj_from_bm(f"PetiPecah_{i}", sh, mats, recenter=True))
    return objs


def build_pot(mats):
    # Mat: 2=Terakota, 3=Tanah
    bm = bmesh.new()
    add_cone(bm, 0.25, 0.36, 0.56, (0.0, 0.0, 0.28), segs=10, mat_idx=2)
    add_cone(bm, 0.37, 0.38, 0.10, (0.0, 0.0, 0.58), segs=10, mat_idx=2)
    add_cone(bm, 0.31, 0.32, 0.08, (0.0, 0.0, 0.61), segs=10, mat_idx=3)

    planes = [
        (Vector((0.0, 0.0, 0.32)), Vector((1.0, 0.15, -0.10))),
        (Vector((0.0, 0.0, 0.34)), Vector((0.20, 1.0, 0.15))),
        (Vector((0.0, 0.0, 0.33)), Vector((-0.12, 0.18, 1.0))),
        (Vector((0.12, 0.05, 0.30)), Vector((0.65, -0.70, 0.20))),
        (Vector((-0.12, -0.05, 0.30)), Vector((0.70, 0.65, -0.18))),
    ]
    shards = fracture_to_6(bm, planes, cut_mat_idx=3)
    objs = [create_obj_from_bm("PotUtuh", bm, mats, recenter=False)]
    for i, sh in enumerate(shards):
        objs.append(create_obj_from_bm(f"PotPecah_{i}", sh, mats, recenter=True))
    return objs


def build_kaca(mats):
    # Mat: 4=Besi, 5=KacaNeon
    bm = bmesh.new()
    # Panel kaca etalase lebar 1.50 m x tinggi 1.85 m
    add_box(bm, (1.42, 0.04, 1.72), (0.0, 0.0, 0.94), mat_idx=5)
    # Tiang bingkai kiri & kanan + palang atas/bawah
    for sx in (-0.73, 0.73):
        add_box(bm, (0.07, 0.10, 1.86), (sx, 0.0, 0.93), mat_idx=4)
    add_box(bm, (1.52, 0.12, 0.08), (0.0, 0.0, 1.82), mat_idx=4)
    add_box(bm, (1.52, 0.14, 0.12), (0.0, 0.0, 0.06), mat_idx=4)

    planes = [
        (Vector((0.0, 0.0, 0.92)), Vector((0.95, 0.10, 0.32))),
        (Vector((0.0, 0.0, 0.96)), Vector((-0.45, 0.08, 0.88))),
        (Vector((0.36, 0.0, 0.85)), Vector((0.78, -0.10, -0.62))),
        (Vector((-0.34, 0.0, 1.05)), Vector((0.82, 0.12, 0.56))),
        (Vector((0.12, 0.0, 0.52)), Vector((-0.25, 0.05, 0.96))),
    ]
    shards = fracture_to_6(bm, planes, cut_mat_idx=5)
    objs = [create_obj_from_bm("KacaUtuh", bm, mats, recenter=False)]
    for i, sh in enumerate(shards):
        objs.append(create_obj_from_bm(f"KacaPecah_{i}", sh, mats, recenter=True))
    return objs


def build_bangku(mats):
    # Bangku trotoar Jalan Braga: dudukan kayu 0.42 x 1.60, sandaran 0.06 x 1.60, 2 kaki besi
    # Di Blender Z-up: X=0.42 (kedalaman), Y=1.60 (panjang sejajar Z Godot), Z=tinggi
    bm = bmesh.new()
    add_box(bm, (0.42, 1.60, 0.07), (0.0, 0.0, 0.42), mat_idx=0)
    add_box(bm, (0.06, 1.60, 0.50), (-0.20, 0.0, 0.70), mat_idx=0)
    for sy in (-0.70, 0.70):
        add_box(bm, (0.40, 0.06, 0.42), (0.0, sy, 0.21), mat_idx=4)

    planes = [
        (Vector((0.0, 0.0, 0.44)), Vector((0.12, 1.0, 0.10))),
        (Vector((0.0, 0.35, 0.46)), Vector((-0.15, 0.95, 0.22))),
        (Vector((0.0, -0.35, 0.46)), Vector((0.15, 0.95, -0.22))),
        (Vector((-0.05, 0.0, 0.52)), Vector((0.92, 0.15, 0.35))),
        (Vector((0.0, 0.10, 0.35)), Vector((0.10, -0.25, 0.96))),
    ]
    shards = fracture_to_6(bm, planes, cut_mat_idx=1)
    objs = [create_obj_from_bm("BangkuUtuh", bm, mats, recenter=False)]
    for i, sh in enumerate(shards):
        objs.append(create_obj_from_bm(f"BangkuPecah_{i}", sh, mats, recenter=True))
    return objs


def main():
    argv = sys.argv
    out_path = argv[argv.index("--") + 1] if "--" in argv else "assets/props/pecahan_props.glb"
    clear_scene()
    mats = [
        make_mat("Kayu", (0.58, 0.39, 0.22, 1.0), roughness=0.82, metallic=0.02),
        make_mat("KayuGelap", (0.34, 0.21, 0.11, 1.0), roughness=0.88, metallic=0.05),
        make_mat("Terakota", (0.68, 0.32, 0.21, 1.0), roughness=0.76, metallic=0.05),
        make_mat("Tanah", (0.20, 0.14, 0.10, 1.0), roughness=0.95, metallic=0.0),
        make_mat("Besi", (0.16, 0.19, 0.24, 1.0), roughness=0.42, metallic=0.72),
        make_mat(
            "KacaNeon", (0.45, 0.88, 0.96, 1.0), roughness=0.08, metallic=0.25,
            alpha=0.58, emission=(0.24, 0.85, 0.95, 1.0), emission_str=0.45
        ),
    ]
    objs = build_peti(mats) + build_pot(mats) + build_kaca(mats) + build_bangku(mats)
    total_tris = sum(sum(max(0, len(p.vertices) - 2) for p in o.data.polygons) for o in objs)
    print(f"PROP_FRACTURE_OK objects={len(objs)} total_tris={total_tris}")
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        export_yup=True,
        export_materials="EXPORT",
    )


if __name__ == "__main__":
    main()
