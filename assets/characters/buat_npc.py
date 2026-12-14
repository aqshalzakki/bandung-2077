"""Bangun aset NPC warga organik low-poly (5 bagian untuk MultiMesh Godot)
menggunakan Blender 5.3 headless.

Jalankan:
  blender -b --factory-startup --python assets/characters/buat_npc.py -- assets/characters/npc_warga.glb
"""

import sys
import math
import bpy
import bmesh
from mathutils import Vector, Matrix


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def set_vertex_color(mesh, color_rgba):
    if not mesh.color_attributes:
        mesh.color_attributes.new(name="Color", type="BYTE_COLOR", domain="CORNER")
    col_layer = mesh.color_attributes.active_color
    for poly in mesh.polygons:
        for li in poly.loop_indices:
            col_layer.data[li].color = color_rgba


def make_material(name="NpcMat", roughness=0.78):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = 0.04
    vcol = mat.node_tree.nodes.new("ShaderNodeVertexColor")
    vcol.layer_name = "Color"
    mat.node_tree.links.new(vcol.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


def loft_profile(bm, rings, closed_caps=True):
    """Bangun mesh organik halus dari daftar cincin:
    tiap cincin = (z, rx, ry, cx, cy, segs_override_optional)
    Semua cincin memakai jumlah segmen yang sama (12).
    """
    segs = 12
    ring_verts = []
    for z, rx, ry, cx, cy in rings:
        verts = []
        for i in range(segs):
            ang = 2.0 * math.pi * i / segs
            x = cx + rx * math.cos(ang)
            y = cy + ry * math.sin(ang)
            verts.append(bm.verts.new((x, y, z)))
        ring_verts.append(verts)
    bm.verts.ensure_lookup_table()
    for r in range(len(ring_verts) - 1):
        a = ring_verts[r]
        b = ring_verts[r + 1]
        for i in range(segs):
            ni = (i + 1) % segs
            bm.faces.new((a[i], a[ni], b[ni], b[i]))
    if closed_caps:
        bm.faces.new(list(reversed(ring_verts[0])))
        bm.faces.new(ring_verts[-1])
    return ring_verts


def build_part_from_pieces(name, pieces, mat):
    """pieces: list of (bmesh_builder_fn, color_rgba)"""
    bm_all = bmesh.new()
    color_layer = bm_all.loops.layers.color.new("Color")

    for builder, rgba in pieces:
        bm_sub = bmesh.new()
        builder(bm_sub)
        bmesh.ops.recalc_face_normals(bm_sub, faces=bm_sub.faces)
        # Copy into bm_all with vertex colors
        vert_map = {}
        for v in bm_sub.verts:
            vert_map[v.index] = bm_all.verts.new(v.co)
        bm_all.verts.ensure_lookup_table()
        for f in bm_sub.faces:
            try:
                nf = bm_all.faces.new([vert_map[v.index] for v in f.verts])
                nf.smooth = True
                for loop in nf.loops:
                    loop[color_layer] = rgba
            except ValueError:
                pass
        bm_sub.free()

    bmesh.ops.recalc_face_normals(bm_all, faces=bm_all.faces)
    mesh = bpy.data.meshes.new(name)
    bm_all.to_mesh(mesh)
    bm_all.free()
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def add_uv_sphere(bm, radius, center, scale=(1, 1, 1), segs=14, rings=8):
    res = bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=radius)
    mat = Matrix.Translation(center) @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
    bmesh.ops.transform(bm, matrix=mat, verts=res["verts"])


def add_box(bm, size, center, rot_euler=(0, 0, 0)):
    res = bmesh.ops.create_cube(bm, size=1.0)
    mat = (
        Matrix.Translation(center)
        @ Matrix.Rotation(rot_euler[2], 4, "Z")
        @ Matrix.Rotation(rot_euler[1], 4, "Y")
        @ Matrix.Rotation(rot_euler[0], 4, "X")
        @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
    )
    bmesh.ops.transform(bm, matrix=mat, verts=res["verts"])


def build_badan(mat):
    """Torso jaket cyberpunk organik (koordinat Blender Z-up -> Godot Y-up saat export glTF).
    Di glTF, +Y Blender -> -Z Godot, jadi depan karakter menghadap -Y Blender (supaya di Godot menghadap +Z!).
    """
    # Torso jaket dari pinggul (0.86) ke bahu/kerah (1.44), depan ke -Y Blender (+Z Godot)
    def jacket(bm):
        rings = [
            (0.84, 0.165, 0.115, 0.0, 0.005),   # kelim bawah jaket
            (0.95, 0.155, 0.105, 0.0, 0.004),   # pinggang
            (1.10, 0.175, 0.118, 0.0, 0.0),     # perut atas
            (1.25, 0.215, 0.128, 0.0, -0.005),  # dada
            (1.37, 0.220, 0.115, 0.0, 0.0),     # bahu
            (1.43, 0.115, 0.088, 0.0, 0.005),   # pangkal leher
        ]
        loft_profile(bm, rings)

    def collar(bm):
        rings = [
            (1.39, 0.112, 0.095, 0.0, 0.006),
            (1.45, 0.108, 0.092, 0.0, 0.008),
            (1.49, 0.095, 0.084, 0.0, 0.010),
        ]
        loft_profile(bm, rings)

    def shirt_front(bm):
        add_box(bm, (0.095, 0.04, 0.44), (0.0, -0.106, 1.15))

    def zipper(bm):
        add_box(bm, (0.018, 0.025, 0.50), (0.0, -0.118, 1.14))

    def backpack(bm):
        # Tas selempang/ransel kecil di punggung (+Y Blender = -Z Godot)
        add_uv_sphere(bm, 0.12, (0.0, 0.145, 1.16), scale=(1.15, 0.62, 1.55), segs=10, rings=6)

    def neck(bm):
        rings = [
            (1.42, 0.062, 0.062, 0.0, 0.002),
            (1.50, 0.055, 0.055, 0.0, 0.0),
        ]
        loft_profile(bm, rings)

    return build_part_from_pieces("Badan", [
        (jacket, (1.0, 1.0, 1.0, 1.0)),            # diwarnai instance_color
        (collar, (0.82, 0.80, 0.78, 1.0)),         # kerah sedikit gelap
        (shirt_front, (0.88, 0.85, 0.80, 1.0)),    # kaos dalam
        (zipper, (0.30, 0.33, 0.38, 1.0)),         # ritsleting
        (backpack, (0.24, 0.27, 0.33, 1.0)),       # ransel gelap
        (neck, (0.78, 0.65, 0.57, 1.0)),           # leher
    ], mat)


def build_kepala(mat):
    """Kepala proporsional halus dengan rambut, telinga, hidung, dan mata."""
    def cranium(bm):
        # Bentuk kepala oval manusia dengan dagu meruncing halus
        rings = [
            (1.485, 0.036, 0.042, 0.0, -0.020),  # dagu
            (1.520, 0.068, 0.078, 0.0, -0.015),  # rahang
            (1.575, 0.084, 0.094, 0.0, -0.008),  # pipi
            (1.630, 0.088, 0.098, 0.0, -0.002),  # dahi
            (1.678, 0.072, 0.082, 0.0, 0.004),   # ubun-ubun
            (1.702, 0.032, 0.036, 0.0, 0.006),   # puncak
        ]
        loft_profile(bm, rings)

    def ears(bm):
        add_uv_sphere(bm, 0.022, (-0.086, 0.002, 1.585), scale=(0.55, 0.85, 1.25), segs=8, rings=5)
        add_uv_sphere(bm, 0.022, (0.086, 0.002, 1.585), scale=(0.55, 0.85, 1.25), segs=8, rings=5)

    def nose(bm):
        add_uv_sphere(bm, 0.015, (0.0, -0.098, 1.575), scale=(0.8, 1.1, 1.2), segs=8, rings=5)

    def hair(bm):
        # Volume rambut modern bagian atas & belakang
        add_uv_sphere(bm, 0.098, (0.0, 0.016, 1.638), scale=(0.98, 1.04, 0.84), segs=12, rings=7)
        # Poni samping tipis
        add_uv_sphere(bm, 0.055, (0.0, -0.045, 1.662), scale=(1.55, 0.72, 0.48), segs=10, rings=5)
        # Rambut tengkuk belakang
        add_uv_sphere(bm, 0.078, (0.0, 0.052, 1.575), scale=(1.05, 0.65, 0.92), segs=10, rings=5)

    def eyes(bm):
        add_uv_sphere(bm, 0.010, (-0.031, -0.090, 1.596), scale=(1.2, 0.6, 0.85), segs=8, rings=4)
        add_uv_sphere(bm, 0.010, (0.031, -0.090, 1.596), scale=(1.2, 0.6, 0.85), segs=8, rings=4)

    return build_part_from_pieces("Kepala", [
        (cranium, (1.0, 1.0, 1.0, 1.0)),           # diwarnai warna kulit
        (ears, (0.94, 0.90, 0.88, 1.0)),
        (nose, (0.96, 0.92, 0.90, 1.0)),
        (hair, (0.16, 0.14, 0.13, 1.0)),           # rambut gelap
        (eyes, (0.12, 0.10, 0.10, 1.0)),
    ], mat)


def build_lengan(mat):
    """Lengan jaket + lengan bawah + telapak tangan, pivot bahu di (0, 0, 0)."""
    def sleeve(bm):
        rings = [
            (-0.34, 0.040, 0.040, 0.0, -0.008),  # pergelangan jaket
            (-0.20, 0.048, 0.048, 0.0, -0.004),  # siku
            (-0.06, 0.056, 0.056, 0.0, 0.0),     # lengan atas
            (0.02, 0.052, 0.052, 0.0, 0.0),      # bahu bulat
        ]
        loft_profile(bm, rings)

    def cuff(bm):
        rings = [
            (-0.37, 0.038, 0.038, 0.0, -0.010),
            (-0.33, 0.042, 0.042, 0.0, -0.008),
        ]
        loft_profile(bm, rings)

    def hand(bm):
        add_uv_sphere(bm, 0.036, (0.0, -0.015, -0.415), scale=(0.82, 0.95, 1.38), segs=10, rings=6)

    return build_part_from_pieces("Lengan", [
        (sleeve, (1.0, 1.0, 1.0, 1.0)),            # ikut warna jaket
        (cuff, (0.76, 0.74, 0.72, 1.0)),
        (hand, (0.85, 0.72, 0.63, 1.0)),
    ], mat)


def build_kaki(mat):
    """Celana panjang organik + sepatu sneaker, pivot pinggul di (0, 0, 0)."""
    def pants(bm):
        rings = [
            (-0.77, 0.048, 0.052, 0.0, -0.006),  # pergelangan kaki
            (-0.56, 0.056, 0.060, 0.0, -0.002),  # betis
            (-0.40, 0.064, 0.066, 0.0, -0.005),  # lutut
            (-0.18, 0.076, 0.080, 0.0, 0.0),     # paha
            (0.02, 0.080, 0.082, 0.0, 0.0),      # pangkal pinggul
        ]
        loft_profile(bm, rings)

    def shoe_upper(bm):
        add_uv_sphere(bm, 0.062, (0.0, -0.045, -0.820), scale=(0.95, 1.65, 0.72), segs=10, rings=6)

    def shoe_sole(bm):
        add_box(bm, (0.120, 0.215, 0.028), (0.0, -0.048, -0.858))

    return build_part_from_pieces("Kaki", [
        (pants, (1.0, 1.0, 1.0, 1.0)),             # ikut warna celana
        (shoe_upper, (0.22, 0.23, 0.27, 1.0)),
        (shoe_sole, (0.78, 0.76, 0.72, 1.0)),
    ], mat)


def build_payung(mat):
    """Payung melengkung 8 sisi + gagang, pivot tangan di (0, 0, 0)."""
    def canopy(bm):
        segs = 10
        rings = [
            (0.46, 0.54, 0.54, 0.0, 0.0),
            (0.56, 0.44, 0.44, 0.0, 0.0),
            (0.65, 0.25, 0.25, 0.0, 0.0),
            (0.70, 0.04, 0.04, 0.0, 0.0),
        ]
        # Bangun kubah payung melengkung
        ring_verts = []
        for z, rx, ry, cx, cy in rings:
            verts = []
            for i in range(segs):
                ang = 2.0 * math.pi * i / segs
                verts.append(bm.verts.new((cx + rx * math.cos(ang), cy + ry * math.sin(ang), z)))
            ring_verts.append(verts)
        for r in range(len(ring_verts) - 1):
            a, b = ring_verts[r], ring_verts[r + 1]
            for i in range(segs):
                ni = (i + 1) % segs
                bm.faces.new((a[i], a[ni], b[ni], b[i]))
        bm.faces.new(ring_verts[-1])
        # Beri ketebalan tipis supaya tidak bolong dilihat dari bawah
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.012)

    def shaft(bm):
        rings = [
            (-0.04, 0.012, 0.012, 0.0, 0.0),
            (0.75, 0.010, 0.010, 0.0, 0.0),
        ]
        loft_profile(bm, rings)

    def handle(bm):
        add_box(bm, (0.028, 0.028, 0.11), (0.0, 0.0, -0.05))

    return build_part_from_pieces("Payung", [
        (canopy, (1.0, 1.0, 1.0, 1.0)),            # ikut warna payung
        (shaft, (0.28, 0.30, 0.34, 1.0)),
        (handle, (0.18, 0.15, 0.13, 1.0)),
    ], mat)


def main():
    argv = sys.argv
    out_path = argv[argv.index("--") + 1] if "--" in argv else "assets/characters/npc_warga.glb"
    clear_scene()
    mat = make_material()
    objs = [
        build_badan(mat),
        build_kepala(mat),
        build_lengan(mat),
        build_kaki(mat),
        build_payung(mat),
    ]
    total_tris = sum(sum(max(0, len(p.vertices) - 2) for p in o.data.polygons) for o in objs)
    print(f"NPC_MESH_OK parts={len(objs)} total_tris={total_tris}")
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        export_yup=True,
        export_materials="EXPORT",
        export_attributes=True,
    )


if __name__ == "__main__":
    main()
