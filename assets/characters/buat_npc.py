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


def loft_profile(bm, rings, closed_caps=True, segs=20):
    """Bangun mesh organik halus dari daftar cincin:
    tiap cincin = (z, rx, ry, cx, cy)
    """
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


def add_uv_sphere(bm, radius, center, scale=(1, 1, 1), segs=16, rings=10):
    res = bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=radius)
    mat = Matrix.Translation(center) @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
    bmesh.ops.transform(bm, matrix=mat, verts=res["verts"])


def add_box(bm, size, center, rot_euler=(0, 0, 0), bevel=0.008):
    res = bmesh.ops.create_cube(bm, size=1.0)
    mat = (
        Matrix.Translation(center)
        @ Matrix.Rotation(rot_euler[2], 4, "Z")
        @ Matrix.Rotation(rot_euler[1], 4, "Y")
        @ Matrix.Rotation(rot_euler[0], 4, "X")
        @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
    )
    bmesh.ops.transform(bm, matrix=mat, verts=res["verts"])
    if bevel > 0.0:
        edges = list({e for v in res["verts"] for e in v.link_edges})
        bmesh.ops.bevel(bm, geom=edges, offset=min(bevel, min(size) * 0.28), segments=2, affect="EDGES")


def build_badan(mat):
    """Torso jaket cyberpunk organik (koordinat Blender Z-up -> Godot Y-up saat export glTF).
    Di glTF, +Y Blender -> -Z Godot, jadi depan karakter menghadap -Y Blender (supaya di Godot menghadap +Z!).
    """
    # Torso jaket dari pinggul (0.83) ke bahu/kerah (1.44), depan ke -Y Blender (+Z Godot)
    def jacket(bm):
        rings = [
            (0.86, 0.162, 0.112, 0.0, 0.005),   # pinggul bawah
            (0.95, 0.154, 0.104, 0.0, 0.004),   # pinggang
            (1.04, 0.164, 0.110, 0.0, 0.002),   # pinggang atas
            (1.14, 0.184, 0.120, 0.0, -0.002),  # tulang rusuk
            (1.26, 0.215, 0.128, 0.0, -0.005),  # dada
            (1.34, 0.222, 0.120, 0.0, -0.002),  # bahu bawah
            (1.39, 0.200, 0.106, 0.0, 0.001),   # bahu atas
            (1.43, 0.115, 0.088, 0.0, 0.005),   # pangkal leher
        ]
        loft_profile(bm, rings)

    def hem_band(bm):
        rings = [
            (0.825, 0.166, 0.116, 0.0, 0.005),
            (0.865, 0.165, 0.114, 0.0, 0.005),
        ]
        loft_profile(bm, rings)

    def collar(bm):
        rings = [
            (1.39, 0.114, 0.096, 0.0, 0.006),
            (1.44, 0.110, 0.093, 0.0, 0.008),
            (1.49, 0.096, 0.085, 0.0, 0.010),
        ]
        loft_profile(bm, rings)

    def shirt_front(bm):
        add_box(bm, (0.085, 0.024, 0.38), (0.0, -0.116, 1.15), bevel=0.008)

    def zipper(bm):
        add_box(bm, (0.014, 0.020, 0.44), (0.0, -0.128, 1.14), bevel=0.003)

    def backpack(bm):
        # Ransel urban ber-bevel + saku depan di punggung (+Y Blender = -Z Godot)
        add_box(bm, (0.24, 0.13, 0.34), (0.0, 0.165, 1.16), rot_euler=(-0.06, 0.0, 0.0), bevel=0.032)
        add_box(bm, (0.19, 0.05, 0.16), (0.0, 0.228, 1.09), rot_euler=(-0.06, 0.0, 0.0), bevel=0.015)

    def straps(bm):
        for sx in (-0.098, 0.098):
            add_box(bm, (0.028, 0.016, 0.28), (sx, -0.136, 1.23), rot_euler=(0.06, 0.0, 0.0), bevel=0.004)

    def neck(bm):
        rings = [
            (1.42, 0.062, 0.062, 0.0, 0.002),
            (1.50, 0.055, 0.055, 0.0, 0.0),
        ]
        loft_profile(bm, rings)

    return build_part_from_pieces("Badan", [
        (jacket, (1.0, 1.0, 1.0, 1.0)),            # diwarnai instance_color
        (hem_band, (0.20, 0.22, 0.26, 1.0)),       # karet kelim bawah jaket
        (collar, (0.82, 0.80, 0.78, 1.0)),         # kerah sedikit gelap
        (shirt_front, (0.88, 0.85, 0.80, 1.0)),    # kaos dalam
        (zipper, (0.30, 0.33, 0.38, 1.0)),         # ritsleting
        (backpack, (0.24, 0.27, 0.33, 1.0)),       # ransel gelap
        (straps, (0.18, 0.20, 0.25, 1.0)),         # tali ransel
        (neck, (0.78, 0.65, 0.57, 1.0)),           # leher
    ], mat)


def build_kepala(mat):
    """Kepala proporsional halus dengan rambut berlapis, telinga, hidung, alis, dan mata."""
    def cranium(bm):
        rings = [
            (1.485, 0.035, 0.042, 0.0, -0.022),  # dagu
            (1.515, 0.064, 0.074, 0.0, -0.017),  # rahang bawah
            (1.545, 0.078, 0.088, 0.0, -0.012),  # rahang atas
            (1.580, 0.085, 0.095, 0.0, -0.008),  # pipi
            (1.615, 0.088, 0.098, 0.0, -0.004),  # pelipis
            (1.645, 0.085, 0.095, 0.0, 0.0),     # dahi atas
            (1.678, 0.070, 0.080, 0.0, 0.004),   # ubun-ubun
            (1.702, 0.032, 0.036, 0.0, 0.006),   # puncak
        ]
        loft_profile(bm, rings)

    def ears(bm):
        add_uv_sphere(bm, 0.021, (-0.085, 0.002, 1.585), scale=(0.50, 0.82, 1.25), segs=10, rings=6)
        add_uv_sphere(bm, 0.021, (0.085, 0.002, 1.585), scale=(0.50, 0.82, 1.25), segs=10, rings=6)

    def nose(bm):
        add_uv_sphere(bm, 0.013, (0.0, -0.097, 1.574), scale=(0.78, 1.15, 1.22), segs=10, rings=6)

    def hair(bm):
        # Lapisan rambut rapi mengikuti kontur kepala (bukan bola menumpuk kasar)
        rings = [
            (1.555, 0.084, 0.076, 0.0, 0.018),
            (1.605, 0.092, 0.096, 0.0, 0.010),
            (1.648, 0.093, 0.102, 0.0, 0.004),
            (1.686, 0.079, 0.088, 0.0, 0.006),
            (1.712, 0.042, 0.048, 0.0, 0.006),
        ]
        loft_profile(bm, rings)
        # Poni depan ber-bevel tipis
        add_box(bm, (0.145, 0.045, 0.032), (0.0, -0.072, 1.652), rot_euler=(0.35, 0.0, 0.0), bevel=0.012)

    def brows(bm):
        for sx in (-0.031, 0.031):
            add_box(bm, (0.026, 0.008, 0.006), (sx, -0.092, 1.611), rot_euler=(0.0, 0.0, -0.08 if sx < 0 else 0.08), bevel=0.002)

    def eyes(bm):
        add_uv_sphere(bm, 0.010, (-0.031, -0.090, 1.595), scale=(1.15, 0.55, 0.82), segs=10, rings=6)
        add_uv_sphere(bm, 0.010, (0.031, -0.090, 1.595), scale=(1.15, 0.55, 0.82), segs=10, rings=6)

    return build_part_from_pieces("Kepala", [
        (cranium, (1.0, 1.0, 1.0, 1.0)),           # diwarnai warna kulit
        (ears, (0.94, 0.90, 0.88, 1.0)),
        (nose, (0.96, 0.92, 0.90, 1.0)),
        (hair, (0.16, 0.14, 0.13, 1.0)),           # rambut gelap
        (brows, (0.14, 0.12, 0.11, 1.0)),
        (eyes, (0.12, 0.10, 0.10, 1.0)),
    ], mat)


def build_lengan(mat):
    """Lengan jaket + lengan bawah + telapak tangan, pivot bahu di (0, 0, 0)."""
    def sleeve(bm):
        rings = [
            (-0.34, 0.040, 0.040, 0.0, -0.008),  # pergelangan jaket
            (-0.26, 0.045, 0.045, 0.0, -0.006),  # lengan bawah
            (-0.19, 0.049, 0.049, 0.0, -0.004),  # siku
            (-0.10, 0.054, 0.054, 0.0, -0.001),  # bisep
            (-0.02, 0.056, 0.056, 0.0, 0.0),     # lengan atas
            (0.025, 0.050, 0.050, 0.0, 0.0),     # bahu bulat
        ]
        loft_profile(bm, rings)

    def cuff(bm):
        rings = [
            (-0.37, 0.038, 0.038, 0.0, -0.010),
            (-0.33, 0.042, 0.042, 0.0, -0.008),
        ]
        loft_profile(bm, rings)

    def hand(bm):
        add_uv_sphere(bm, 0.036, (0.0, -0.015, -0.415), scale=(0.82, 0.95, 1.38), segs=12, rings=8)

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
            (-0.67, 0.053, 0.057, 0.0, -0.004),  # betis bawah
            (-0.54, 0.058, 0.062, 0.0, -0.002),  # betis atas
            (-0.40, 0.064, 0.066, 0.0, -0.005),  # lutut
            (-0.22, 0.075, 0.079, 0.0, 0.0),     # paha tengah
            (-0.08, 0.080, 0.082, 0.0, 0.0),     # paha atas
            (0.02, 0.080, 0.082, 0.0, 0.0),      # pangkal pinggul
        ]
        loft_profile(bm, rings)

    def shoe_upper(bm):
        add_uv_sphere(bm, 0.062, (0.0, -0.045, -0.820), scale=(0.95, 1.65, 0.72), segs=12, rings=8)

    def shoe_sole(bm):
        add_box(bm, (0.120, 0.215, 0.028), (0.0, -0.048, -0.858), bevel=0.007)

    return build_part_from_pieces("Kaki", [
        (pants, (1.0, 1.0, 1.0, 1.0)),             # ikut warna celana
        (shoe_upper, (0.22, 0.23, 0.27, 1.0)),
        (shoe_sole, (0.78, 0.76, 0.72, 1.0)),
    ], mat)


def build_payung(mat):
    """Payung melengkung 16 sisi + gagang ber-bevel, pivot tangan di (0, 0, 0)."""
    def canopy(bm):
        segs = 16
        rings = [
            (0.45, 0.55, 0.55, 0.0, 0.0),
            (0.51, 0.50, 0.50, 0.0, 0.0),
            (0.58, 0.40, 0.40, 0.0, 0.0),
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
            (0.76, 0.010, 0.010, 0.0, 0.0),
        ]
        loft_profile(bm, rings, segs=12)

    def handle(bm):
        add_box(bm, (0.028, 0.028, 0.11), (0.0, 0.0, -0.05), bevel=0.008)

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
