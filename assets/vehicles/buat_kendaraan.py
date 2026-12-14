"""Bangun model 3D Mobil Listrik & Motor Listrik Cyberpunk halus (low-poly)
dengan Blender 5.3 headless untuk Bandung 2077.

Koordinat Blender Z-up -> glTF export Y-up (+X tetap +X, +Z Blender -> +Y Godot, -Y Blender -> +Z Godot).
Jadi depan kendaraan di Blender mengarah ke -Y supaya di Godot mengarah ke +Z!
"""

import sys
import math
import bpy
import bmesh
from mathutils import Matrix


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, rgba, roughness=0.35, metallic=0.4, emission_rgba=None, emission_str=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emission_rgba is not None and emission_str > 0.0:
        bsdf.inputs["Emission Color"].default_value = emission_rgba
        bsdf.inputs["Emission Strength"].default_value = emission_str
    return mat


def add_bevel_box(bm, size, center, rot=(0, 0, 0), bevel=0.04, segs=2, mat_idx=0):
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
    faces = list({f for v in verts for f in v.link_faces})
    edges = list({e for f in faces for e in f.edges})
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=edges, offset=bevel, segments=segs, affect="EDGES", clamp_overlap=True)
    # Assign material index & smooth to all newly created faces
    for f in bm.faces:
        if f.material_index == 0 and mat_idx != 0 and any(v in verts for v in f.verts):
            f.material_index = mat_idx


def make_obj_from_pieces(name, pieces, mats):
    """pieces: list of (builder_fn, mat_index)"""
    bm_all = bmesh.new()
    for builder, mat_idx in pieces:
        bm_sub = bmesh.new()
        builder(bm_sub)
        bmesh.ops.recalc_face_normals(bm_sub, faces=bm_sub.faces)
        vmap = {}
        for v in bm_sub.verts:
            vmap[v.index] = bm_all.verts.new(v.co)
        bm_all.verts.ensure_lookup_table()
        for f in bm_sub.faces:
            try:
                nf = bm_all.faces.new([vmap[v.index] for v in f.verts])
                nf.smooth = True
                nf.material_index = mat_idx
            except ValueError:
                pass
        bm_sub.free()
    bmesh.ops.recalc_face_normals(bm_all, faces=bm_all.faces)
    mesh = bpy.data.meshes.new(name)
    bm_all.to_mesh(mesh)
    bm_all.free()
    for m in mats:
        mesh.materials.append(m)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def box_fn(size, center, rot=(0, 0, 0), bevel=0.04, segs=2):
    def fn(bm):
        add_bevel_box(bm, size, center, rot, bevel, segs)
    return fn


def cyl_fn(radius, depth, center, rot=(0, 0, 0), segs=18, bevel=0.02):
    def fn(bm):
        res = bmesh.ops.create_cone(
            bm, cap_ends=True, cap_tris=False, segments=segs,
            radius1=radius, radius2=radius, depth=depth
        )
        mat = (
            Matrix.Translation(center)
            @ Matrix.Rotation(rot[2], 4, "Z")
            @ Matrix.Rotation(rot[1], 4, "Y")
            @ Matrix.Rotation(rot[0], 4, "X")
        )
        bmesh.ops.transform(bm, matrix=mat, verts=res["verts"])
        if bevel > 0.0:
            cap_edges = [e for e in bm.edges if len(e.link_faces) == 2 and abs(e.link_faces[0].normal.dot(e.link_faces[1].normal)) < 0.5]
            bmesh.ops.bevel(bm, geom=cap_edges, offset=bevel, segments=2, affect="EDGES", clamp_overlap=True)
    return fn


def build_mobil(mats):
    # Mat indices: 0=Bodi, 1=Gelap, 2=Kaca, 3=Aksen, 4=Depan, 5=Rem
    # Depan = -Y Blender (+Z Godot)
    pieces = [
        # Sasis bawah & diffuser
        (box_fn((1.50, 3.16, 0.16), (0.0, 0.0, 0.34), bevel=0.04), 1),
        # Bodi utama aerodinamis (sedikit melandai ke depan)
        (box_fn((1.62, 3.30, 0.44), (0.0, 0.0, 0.58), bevel=0.09, segs=3), 0),
        # Kap depan melandai
        (box_fn((1.48, 1.08, 0.24), (0.0, -1.04, 0.72), rot=(0.14, 0, 0), bevel=0.07, segs=2), 0),
        # Kabin / atap sleek
        (box_fn((1.34, 1.56, 0.46), (0.0, 0.20, 1.04), bevel=0.10, segs=3), 0),
        # Kaca depan miring (windshield)
        (box_fn((1.24, 0.80, 0.08), (0.0, -0.62, 0.99), rot=(0.72, 0, 0), bevel=0.02), 2),
        # Kaca belakang fastback
        (box_fn((1.20, 0.68, 0.08), (0.0, 1.06, 1.00), rot=(-0.62, 0, 0), bevel=0.02), 2),
        # Kaca samping
        (box_fn((1.37, 1.32, 0.32), (0.0, 0.18, 1.03), bevel=0.03), 2),
        # Spoiler belakang sporty
        (box_fn((1.32, 0.18, 0.05), (0.0, 1.48, 0.96), rot=(-0.15, 0, 0), bevel=0.015), 1),
        # Spion kanan (spion kiri ikut pintu kiri!)
        (box_fn((0.18, 0.10, 0.08), (-0.84, -0.46, 0.90), bevel=0.02), 1),
        # Bumper depan & grill gelap
        (box_fn((1.56, 0.18, 0.24), (0.0, -1.62, 0.42), bevel=0.04), 1),
        (box_fn((1.56, 0.18, 0.24), (0.0, 1.62, 0.42), bevel=0.04), 1),
        # Strip neon aksen depan & sisi kanan (sisi kiri di pintu)
        (box_fn((1.44, 0.04, 0.035), (0.0, -1.66, 0.65), bevel=0.008), 3),
        (box_fn((0.03, 2.35, 0.04), (-0.82, 0.0, 0.48), bevel=0.008), 3),
        # Lampu depan LED ramping
        (box_fn((0.36, 0.06, 0.07), (-0.54, -1.65, 0.64), bevel=0.015), 4),
        (box_fn((0.36, 0.06, 0.07), (0.54, -1.65, 0.64), bevel=0.015), 4),
        # Lampu belakang LED bar penuh
        (box_fn((1.36, 0.05, 0.075), (0.0, 1.65, 0.68), bevel=0.015), 5),
    ]
    return make_obj_from_pieces("MobilBodi", pieces, mats)


def build_mobil_pintu(mats):
    # Pivot engsel depan pintu kiri di (0, 0, 0); bodi pintu memanjang ke +Y Blender (-Z Godot)
    pieces = [
        (box_fn((0.07, 1.18, 0.46), (0.02, 0.59, 0.0), bevel=0.02), 0),
        (box_fn((0.05, 1.02, 0.34), (0.01, 0.59, 0.40), bevel=0.015), 2),
        (box_fn((0.025, 1.08, 0.04), (0.055, 0.59, -0.08), bevel=0.005), 3),
        (box_fn((0.18, 0.10, 0.08), (0.10, 0.14, 0.34), bevel=0.02), 1),  # spion kiri
    ]
    return make_obj_from_pieces("MobilPintuKiri", pieces, mats)


def build_motor(mats):
    # Motor listrik cyberpunk ramping, depan = -Y Blender (+Z Godot)
    # Bagian depan yang berbelok (stang, spion, windshield, lampu, garpu depan) dipisah ke MotorStang
    pieces = [
        # Dek bawah & baterai
        (box_fn((0.34, 1.16, 0.20), (0.0, 0.04, 0.38), bevel=0.05, segs=2), 1),
        # Fairing bodi samping melengkung
        (box_fn((0.40, 1.24, 0.28), (0.0, 0.06, 0.54), bevel=0.07, segs=3), 0),
        # Jok empuk bertingkat
        (box_fn((0.32, 0.72, 0.12), (0.0, 0.20, 0.72), bevel=0.045, segs=2), 1),
        # Leher & bodi depan bawah (tetap pada rangka)
        (box_fn((0.34, 0.26, 0.42), (0.0, -0.48, 0.72), rot=(0.24, 0, 0), bevel=0.06, segs=3), 0),
        # Spakbor belakang
        (box_fn((0.20, 0.32, 0.06), (0.0, 0.64, 0.62), rot=(-0.30, 0, 0), bevel=0.015), 1),
        # Strip neon samping
        (box_fn((0.025, 0.88, 0.038), (-0.21, 0.04, 0.52), bevel=0.006), 3),
        (box_fn((0.025, 0.88, 0.038), (0.21, 0.04, 0.52), bevel=0.006), 3),
        # Lampu belakang LED
        (box_fn((0.22, 0.05, 0.07), (0.0, 0.70, 0.68), bevel=0.012), 5),
    ]
    return make_obj_from_pieces("MotorBodi", pieces, mats)


def build_motor_stang(mats):
    # Poros komstir di Godot (0.0, 0.94, 0.46) -> Blender (0.0, -0.46, 0.94)
    # Semua bagian berbelok terhadap poros stang lokal (0, 0, 0), depan = -Y Blender (+Z Godot)
    pieces = [
        # Clamp komstir tengah
        (box_fn((0.12, 0.14, 0.16), (0.0, 0.0, 0.0), bevel=0.025, segs=2), 1),
        # Leher stang miring mundur ke pengendara (+Y Blender = -Z Godot)
        (box_fn((0.10, 0.14, 0.08), (0.0, 0.05, 0.05), rot=(0.45, 0, 0), bevel=0.02), 1),
        # Batang stang tersapu mundur & grip kiri/kanan + ujung bar-end neon
        (cyl_fn(0.022, 0.24, (-0.11, 0.10, 0.09), rot=(0, math.pi * 0.5, 0.22), segs=12, bevel=0.005), 1),
        (cyl_fn(0.022, 0.24, (0.11, 0.10, 0.09), rot=(0, math.pi * 0.5, -0.22), segs=12, bevel=0.005), 1),
        (cyl_fn(0.030, 0.13, (-0.26, 0.10, 0.09), rot=(0, math.pi * 0.5, 0), segs=12, bevel=0.005), 1),
        (cyl_fn(0.030, 0.13, (0.26, 0.10, 0.09), rot=(0, math.pi * 0.5, 0), segs=12, bevel=0.005), 1),
        (cyl_fn(0.024, 0.025, (-0.335, 0.10, 0.09), rot=(0, math.pi * 0.5, 0), segs=10, bevel=0.004), 3),
        (cyl_fn(0.024, 0.025, (0.335, 0.10, 0.09), rot=(0, math.pi * 0.5, 0), segs=10, bevel=0.004), 3),
        # Spion kiri & kanan
        (box_fn((0.02, 0.02, 0.15), (-0.21, 0.06, 0.16), rot=(0.0, 0.35, 0.0), bevel=0.005), 1),
        (box_fn((0.02, 0.02, 0.15), (0.21, 0.06, 0.16), rot=(0.0, -0.35, 0.0), bevel=0.005), 1),
        (box_fn((0.11, 0.04, 0.06), (-0.26, 0.04, 0.23), bevel=0.012), 1),
        (box_fn((0.11, 0.04, 0.06), (0.26, 0.04, 0.23), bevel=0.012), 1),
        # Speedometer digital menyala
        (box_fn((0.16, 0.06, 0.035), (0.0, -0.05, 0.12), rot=(-0.45, 0, 0), bevel=0.008), 3),
        # Windshield kecil gelap
        (box_fn((0.28, 0.05, 0.24), (0.0, -0.11, 0.15), rot=(0.35, 0, 0), bevel=0.015), 2),
        # Batok lampu depan & LED
        (box_fn((0.26, 0.14, 0.14), (0.0, -0.12, -0.04), bevel=0.03, segs=2), 0),
        (box_fn((0.22, 0.04, 0.08), (0.0, -0.19, -0.04), bevel=0.012), 4),
        # Dua tabung garpu suspensi depan + spakbor depan
        (cyl_fn(0.024, 0.56, (-0.11, -0.10, -0.32), rot=(0.22, 0, 0), segs=10, bevel=0.004), 1),
        (cyl_fn(0.024, 0.56, (0.11, -0.10, -0.32), rot=(0.22, 0, 0), segs=10, bevel=0.004), 1),
        (box_fn((0.17, 0.34, 0.05), (0.0, -0.15, -0.36), rot=(0.12, 0, 0), bevel=0.015), 0),
    ]
    return make_obj_from_pieces("MotorStang", pieces, mats)


def build_angkot(mats):
    # Angkot Listrik Bandung 2077 aerodinamis halus, depan = -Y Blender (+Z Godot)
    pieces = [
        # Sasis & bumper bawah
        (box_fn((1.62, 3.40, 0.18), (0.0, 0.0, 0.36), bevel=0.04), 1),
        # Bodi utama bawah ber-bevel halus
        (box_fn((1.66, 3.44, 0.62), (0.0, 0.0, 0.70), bevel=0.08, segs=3), 0),
        # Bagian kabin kaca panoramik sedikit menyempit ke atas
        (box_fn((1.56, 3.10, 0.72), (0.0, 0.06, 1.32), bevel=0.06, segs=2), 2),
        # Atap melengkung krem/perak modern
        (box_fn((1.58, 3.06, 0.22), (0.0, 0.08, 1.76), bevel=0.08, segs=3), 6),
        # Moncong depan melandai aerodinamis
        (box_fn((1.58, 0.48, 0.42), (0.0, -1.52, 0.88), rot=(0.24, 0, 0), bevel=0.07, segs=2), 0),
        # Kaca depan miring
        (box_fn((1.46, 0.64, 0.08), (0.0, -1.54, 1.34), rot=(0.40, 0, 0), bevel=0.02), 2),
        # Pilar kabin samping (kiri & kanan)
        (box_fn((1.60, 0.12, 0.66), (0.0, -1.32, 1.34), bevel=0.02), 6),
        (box_fn((1.60, 0.12, 0.66), (0.0, -0.35, 1.34), bevel=0.02), 6),
        (box_fn((1.60, 0.12, 0.66), (0.0, 0.62, 1.34), bevel=0.02), 6),
        (box_fn((1.60, 0.14, 0.66), (0.0, 1.52, 1.34), bevel=0.02), 6),
        # Spion kanan & kiri
        (box_fn((0.18, 0.10, 0.14), (-0.90, -1.36, 1.24), bevel=0.02), 1),
        (box_fn((0.18, 0.10, 0.14), (0.90, -1.36, 1.24), bevel=0.02), 1),
        # Panel papan trayek LED atas kaca depan
        (box_fn((0.86, 0.08, 0.20), (0.0, -1.56, 1.62), bevel=0.02), 1),
        # Strip neon aksen samping
        (box_fn((0.03, 2.75, 0.04), (-0.84, 0.0, 0.96), bevel=0.008), 3),
        (box_fn((0.03, 2.75, 0.04), (0.84, 0.0, 0.96), bevel=0.008), 3),
        # Lampu depan LED kembar + lampu belakang merah bar
        (box_fn((0.36, 0.06, 0.10), (-0.54, -1.73, 0.72), bevel=0.015), 4),
        (box_fn((0.36, 0.06, 0.10), (0.54, -1.73, 0.72), bevel=0.015), 4),
        (box_fn((1.42, 0.06, 0.09), (0.0, 1.73, 0.72), bevel=0.015), 5),
    ]
    return make_obj_from_pieces("AngkotBodi", pieces, mats)


def build_roda(name, radius, width, mats):
    # Sumbu roda sepanjang X supaya langsung cocok untuk VehicleWheel3D di Godot
    pieces = [
        (cyl_fn(radius, width, (0, 0, 0), rot=(0, math.pi * 0.5, 0), segs=20, bevel=0.035), 1),
        (cyl_fn(radius * 0.62, width + 0.012, (0, 0, 0), rot=(0, math.pi * 0.5, 0), segs=16, bevel=0.01), 3),
        (cyl_fn(radius * 0.25, width + 0.024, (0, 0, 0), rot=(0, math.pi * 0.5, 0), segs=12, bevel=0.005), 1),
    ]
    return make_obj_from_pieces(name, pieces, mats)


def main():
    argv = sys.argv
    out_path = argv[argv.index("--") + 1] if "--" in argv else "assets/vehicles/kendaraan_cyber.glb"
    clear_scene()
    mats = [
        make_mat("Bodi", (0.17, 0.42, 0.52, 1.0), roughness=0.22, metallic=0.55),
        make_mat("Gelap", (0.10, 0.12, 0.16, 1.0), roughness=0.65, metallic=0.20),
        make_mat("Kaca", (0.12, 0.20, 0.30, 1.0), roughness=0.08, metallic=0.80),
        make_mat("Aksen", (0.26, 1.0, 0.94, 1.0), roughness=0.20, metallic=0.30, emission_rgba=(0.26, 1.0, 0.94, 1.0), emission_str=2.2),
        make_mat("Depan", (1.0, 0.95, 0.83, 1.0), roughness=0.10, metallic=0.0, emission_rgba=(1.0, 0.95, 0.83, 1.0), emission_str=3.0),
        make_mat("Rem", (1.0, 0.16, 0.27, 1.0), roughness=0.20, metallic=0.0, emission_rgba=(1.0, 0.16, 0.27, 1.0), emission_str=1.4),
        make_mat("Atap", (0.84, 0.83, 0.76, 1.0), roughness=0.35, metallic=0.25),
    ]
    objs = [
        build_mobil(mats),
        build_mobil_pintu(mats),
        build_motor(mats),
        build_motor_stang(mats),
        build_angkot(mats),
        build_roda("RodaMobil", 0.32, 0.22, mats),
        build_roda("RodaMotor", 0.27, 0.15, mats),
    ]
    total_tris = sum(sum(max(0, len(p.vertices) - 2) for p in o.data.polygons) for o in objs)
    print(f"VEHICLE_MESH_OK parts={len(objs)} total_tris={total_tris}")
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        export_yup=True,
        export_materials="EXPORT",
    )


if __name__ == "__main__":
    main()
