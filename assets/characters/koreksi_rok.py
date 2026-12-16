"""Corrective morph rok offline; runtime hanya mencampur dua shape lewat tekukan paha."""
import bpy
import math
import numpy as np
from mathutils import Vector, Matrix


def nilai_koreksi(rig, sisi):
    p = rig.matrix_world @ rig.pose.bones['mixamorig:' + sisi + 'UpLeg'].head
    q = rig.matrix_world @ rig.pose.bones['mixamorig:' + sisi + 'Leg'].head
    sudut = math.degrees((q - p).normalized().angle(Vector((0, 0, -1))))
    t = max(0.0, min(1.0, (sudut - 25.0) / 60.0))
    return t * t * (3.0 - 2.0 * t)


def dekat(p, a, b):
    v = b - a
    t = max(0.0, min(1.0, (p - a).dot(v) / max(1e-9, v.length_squared)))
    return a + v * t, t


def bangun_koreksi(mesh, rig, actions, pakai, roi, tetangga):
    me = mesh.data
    mw = mesh.matrix_world
    rw = rig.matrix_world
    ids = sorted(roi)
    co = {i: mw @ me.vertices[i].co for i in ids}
    nama = {g.index: g.name for g in mesh.vertex_groups}
    bobot = {i: [(nama[g.group], g.weight) for g in me.vertices[i].groups if g.weight > 0.00001] for i in ids}
    rest = {s: (rw @ rig.data.bones['mixamorig:' + s + 'UpLeg'].head_local,
                rw @ rig.data.bones['mixamorig:' + s + 'Leg'].head_local) for s in ['Left', 'Right']}
    sampel = [('crouch_idle', 11), ('crouch_idle', 30), ('crouch_walk', 6),
              ('crouch_walk', 14), ('crouch_walk', 23), ('crouch_walk', 32)]
    xs, ys = [], []
    for klip, f in sampel:
        pakai(actions[klip])
        bpy.context.scene.frame_set(f)
        bpy.context.view_layer.update()
        xs.append([nilai_koreksi(rig, s) for s in ['Left', 'Right']])
        mat = {b.name: rw @ rig.pose.bones[b.name].matrix @ b.matrix_local.inverted() @ rw.inverted() for b in rig.data.bones}
        kaki = {s: (rw @ rig.pose.bones['mixamorig:' + s + 'UpLeg'].head,
                    rw @ rig.pose.bones['mixamorig:' + s + 'Leg'].head) for s in ['Left', 'Right']}
        offsets = []
        for i in ids:
            p = co[i]
            skin = Matrix(((0, 0, 0, 0),) * 4)
            total = sum(w for _, w in bobot[i])
            for n, w in bobot[i]:
                skin += mat[n] * (w / total)
            posisi = skin @ p
            delta = Vector((0, 0, 0))
            # Koreksi hanya kain depan, bukan kulit atau kain belakang yang menggantung.
            depan = max(0.0, min(1.0, (0.02 - p.y) / 0.08))
            for sisi in ['Left', 'Right']:
                if (sisi == 'Left') != (p.x > 0):
                    continue
                c, t = dekat(posisi, *kaki[sisi])
                radial = posisi - c
                radius = (0.105 * (1 - t) + 0.065 * t) + 0.012
                cr, _ = dekat(p, *rest[sisi])
                arah_rest = p - cr
                if arah_rest.length < 1e-6 or radial.length >= radius:
                    continue
                arah = mat['mixamorig:' + sisi + 'UpLeg'].to_3x3() @ arah_rest.normalized()
                target = c + arah.normalized() * radius
                delta = (target - posisi) * depan
                if delta.length > 0.10:
                    delta = delta.normalized() * 0.10
            d_rest = skin.to_3x3().inverted_safe() @ delta
            offsets.append(tuple(d_rest))
        ys.append(offsets)
    x = np.array(xs)
    y = np.array(ys)  # sampel, vertex, xyz
    fit = np.linalg.solve(x.T @ x + np.eye(2) * 0.08, x.T)
    koreksi = np.einsum('ks,svi->vki', fit, y)
    lut = {i: j for j, i in enumerate(ids)}
    for _ in range(5):
        baru = koreksi.copy()
        for i, j in lut.items():
            # Tetangga di luar rok bernilai nol: corrective memudar di batas.
            ns = list(tetangga[i])
            if ns:
                mean = sum((koreksi[lut[n]] for n in ns if n in lut), np.zeros((2, 3))) / len(ns)
                baru[j] = koreksi[j] * 0.55 + mean * 0.45
        koreksi = baru
    mesh.shape_key_add(name='Basis')
    inv = mw.inverted().to_3x3()
    for k, name in enumerate(['RokLututL', 'RokLututR']):
        key = mesh.shape_key_add(name=name)
        for i, j in lut.items():
            d = Vector(koreksi[j, k])
            if d.length > 0.10:
                d = d.normalized() * 0.10
            key.data[i].co += inv @ d
        key.value = 0.0
    print('ROK_CORRECTIVE', {'vertex': len(ids), 'max_offset_m': float(np.linalg.norm(koreksi, axis=2).max()), 'shape': 2})
