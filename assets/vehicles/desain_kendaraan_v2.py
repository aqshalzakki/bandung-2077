"""Geometri kendaraan orisinal Bandung 2077, dibangun melalui buat_kendaraan.py.

Depan = -Y, atas = Z. Dimensi, poros pintu, grip dan titik roda mengikuti rig
Godot yang ada. Referensi arah visual: coupe bersudut dan motor streetfighter.
"""
import math
import bmesh
from mathutils import Vector, Matrix


def prism(points, axis=0, depth=0.02):
    def build(bm):
        direction = Vector((depth if axis == 0 else 0,
                            depth if axis == 1 else 0,
                            depth if axis == 2 else 0))
        a = [bm.verts.new(Vector(p) - direction * 0.5) for p in points]
        b = [bm.verts.new(Vector(p) + direction * 0.5) for p in points]
        bm.faces.new(a[::-1])
        bm.faces.new(b)
        for i in range(len(a)):
            j = (i + 1) % len(a)
            bm.faces.new([a[i], a[j], b[j], b[i]])
    return build


def loft(sections):
    # y, half-width, bottom, shoulder, roof-width, top
    def build(bm):
        rings = []
        for y, w, low, shoulder, roof_w, top in sections:
            rings.append([bm.verts.new(p) for p in [
                (-w, y, low), (-w, y, shoulder), (-roof_w, y, top),
                (roof_w, y, top), (w, y, shoulder), (w, y, low)]])
        bm.faces.new(rings[0][::-1])
        bm.faces.new(rings[-1])
        for a, b in zip(rings, rings[1:]):
            for i in range(6):
                j = (i + 1) % 6
                bm.faces.new([a[i], a[j], b[j], b[i]])
    return build


def tube(a, b, radius=0.02, segments=10):
    def build(bm):
        vec = Vector(b) - Vector(a)
        vertices = bmesh.ops.create_cone(bm, cap_ends=True, segments=segments,
            radius1=radius, radius2=radius, depth=vec.length)["verts"]
        tf = Matrix.Translation((Vector(a) + Vector(b)) * 0.5) @ vec.to_track_quat('Z', 'Y').to_matrix().to_4x4()
        bmesh.ops.transform(bm, matrix=tf, verts=vertices)
    return build


def ring_x(radius, width, center=(0, 0, 0), thickness=0.025, start=0, end=2*math.pi, segments=28):
    def build(bm):
        rings = []
        for i in range(segments + 1):
            a = start + (end - start) * i / segments
            rings.append([bm.verts.new((center[0] + x, center[1] + r*math.cos(a),
                                       center[2] + r*math.sin(a)))
                          for x, r in [(-width/2, radius-thickness), (-width/2, radius),
                                       (width/2, radius), (width/2, radius-thickness)]])
        for a, b in zip(rings, rings[1:]):
            for j in range(4):
                k = (j+1) % 4
                bm.faces.new([a[j], a[k], b[k], b[j]])
        bm.faces.new(rings[0][::-1])
        bm.faces.new(rings[-1])
    return build


def offset(fn, delta):
    def build(bm):
        fn(bm)
        bmesh.ops.translate(bm, verts=list(bm.verts), vec=delta)
    return build


class DesainKendaraan:
    def __init__(self, make, box, cylinder, materials):
        self.make = make
        self.box = box
        self.cyl = cylinder
        self.mats = materials

    def finish(self, name, pieces):
        obj = self.make(name, pieces, self.mats)
        # Pisahkan normal pada sudut tajam; bevel tetap mendapat transisi halus.
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        for edge in bm.edges:
            if len(edge.link_faces) == 2:
                edge.smooth = edge.calc_face_angle() < math.radians(35)
        bm.to_mesh(obj.data)
        bm.free()
        import bpy
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        modifier = obj.modifiers.new("NormalPanel", 'WEIGHTED_NORMAL')
        modifier.keep_sharp = True
        modifier.weight = 50
        bpy.ops.object.modifier_apply(modifier=modifier.name)
        obj.select_set(False)
        return obj

    def mobil(self):
        box, cyl = self.box, self.cyl
        pieces = [
            # Struktur tengah menyisakan ruang nyata di belakang ban.
            (loft([(-1.68,.60,.32,.52,.55,.57),(-1.35,.66,.32,.72,.61,.76),
                   (-.65,.67,.32,.80,.61,.84)]),0),
            (loft([(.98,.66,.32,.78,.60,.82),(1.33,.66,.32,.74,.60,.79),
                   (1.68,.59,.34,.63,.55,.67)]),0),
            (box((1.32,2.96,.095),(0,0,.29),bevel=.025),1),
            # Kap dengan dua bidang lipat, bukan box bertumpuk.
            (loft([(-1.56,.57,.55,.61,.46,.64),(-.70,.61,.76,.80,.43,.855)]),0),
            # Atap tipis, kabin menyempit ke atas.
            (loft([(-.30,.55,1.16,1.19,.49,1.23),(.62,.55,1.19,1.22,.49,1.255),
                   (.79,.50,1.14,1.17,.46,1.19)]),0),
            (prism([(-.64,-.69,.83),(.64,-.69,.83),(.52,-.29,1.185),(-.52,-.29,1.185)],1,.014),2),
            (prism([(-.49,.79,1.16),(.49,.79,1.16),(.61,1.23,.81),(-.61,1.23,.81)],1,.014),2),
            (prism([(-.661,-.51,.84),(-.555,-.25,1.175),(-.555,.60,1.20),(-.663,.93,.84)],0,.013),2),
            (box((1.38,.11,.16),(0,-1.64,.40),bevel=.02),1),
            (box((1.29,.04,.065),(0,-1.71,.36),bevel=.009),8),
            (box((1.38,.12,.17),(0,1.64,.43),bevel=.025),1),
            (box((.49,.02,.11),(0,-1.712,.47),bevel=.006),7),
            (box((.31,.025,.068),(0,1.712,.50),bevel=.005),7),
            # Lampu berada di rumah gelap; aksen bercahaya dibatasi.
            (box((1.30,.045,.11),(0,-1.665,.625),bevel=.013),1),
            (box((.45,.018,.032),(-.42,-1.694,.645),bevel=.005),4),
            (box((.45,.018,.032),(.42,-1.694,.645),bevel=.005),4),
            (box((.14,.02,.022),(0,-1.697,.644),bevel=.003),3),
            (box((1.26,.035,.068),(0,1.677,.68),bevel=.01),1),
            (box((1.20,.018,.025),(0,1.698,.69),bevel=.004),5),
            (box((1.30,.21,.035),(0,1.40,.91),rot=(-.08,0,0),bevel=.008),1),
        ]
        # Fenders form arch cutouts around the existing suspension centers.
        for side in [-1,1]:
            x = side*.79
            profile = [(-1.66,.56),(-1.40,.77),(-.58,.86),(.62,.87),(1.48,.79),(1.66,.64),
                       (1.66,.36),(1.42,.36)]
            # Lower boundary walks over each wheel arch in reverse direction.
            for cy in [1.04,-1.04]:
                if cy < 0:
                    profile.extend([(.64,.36),(-.64,.36),(-.66,.44)])
                for i in range(13):
                    a = i*math.pi/12
                    profile.append((cy+.38*math.cos(a),.44+.38*math.sin(a)))
            profile.extend([(-1.43,.36),(-1.66,.36)])
            if side < 0:
                pieces.append((prism([(x,y,z) for y,z in profile],0,.105),0))
            else:
                # Bukaan pintu nyata: tidak ada dinding bodi di belakang panel.
                depan=[(-1.66,.56),(-1.40,.77),(-.58,.86),(-.58,.36),(-.66,.36)]
                depan += [(-1.04+.38*math.cos(i*math.pi/12),.44+.38*math.sin(i*math.pi/12)) for i in range(13)]
                depan += [(-1.43,.36),(-1.66,.36)]
                belakang=[(.70,.87),(1.48,.79),(1.66,.64),(1.66,.36),(1.42,.36)]
                belakang += [(1.04+.38*math.cos(i*math.pi/12),.44+.38*math.sin(i*math.pi/12)) for i in range(13)]
                belakang += [(.66,.36),(.70,.36)]
                pieces.extend([(prism([(x,y,z) for y,z in p],0,.105),0) for p in [depan,belakang]])
            for cy in [-1.04,1.04]:
                pieces.append((ring_x(.385,.018,(side*.852,cy,.44),.022,0,math.pi,20),1))
            pieces.extend([
                (box((.05,1.23,.09),(side*.805,.03,.35),bevel=.012),1),
                (box((.018,.48,.014),(side*.836,.25,.43),bevel=.003),3),
                (tube((side*.64,-.64,.83),(side*.53,-.29,1.20),.024),0),
                (tube((side*.55,.64,1.205),(side*.65,1.14,.83),.025),0),
                (tube((side*.66,.35,.85),(side*.55,.35,1.215),.019),1),
                (box((.19,.15,.07),(side*.88,-.49,.91),rot=(0,0,side*.12),bevel=.02),1),
                (box((.10,.013,.043),(side*.88,-.405,.91),bevel=.008),8),
            ])
            for i in range(5):
                pieces.append((box((.017,.033,.11),(side*.848,.72+i*.065,.68),rot=(.25,0,0),bevel=.002),1))
        # Right door seam/handle; left door is a separate articulated mesh.
        pieces.extend([
            (box((.012,.94,.012),(-.849,.02,.51),bevel=.002),1),
            (box((.02,.13,.026),(-.85,.40,.775),bevel=.005),8),
            (box((.018,.07,.02),(-.857,-1.34,.57),bevel=.003),11),
            (box((.018,.07,.02),(.857,-1.34,.57),bevel=.003),11),
        ])
        return self.finish("MobilBodi",pieces)

    def pintu(self):
        box = self.box
        pieces = [
            (prism([(.851,-.57,.43),(.851,-.57,.81),(.851,.69,.82),(.851,.69,.43)],0,.024),0),
            (prism([(.662,-.51,.84),(.555,-.25,1.175),(.555,.60,1.20),(.663,.93,.84)],0,.013),2),
            (tube((.66,-.51,.84),(.55,-.25,1.19),.018),0),
            (tube((.55,-.25,1.19),(.55,.60,1.21),.017),0),
            (tube((.55,.60,1.21),(.66,.93,.84),.019),0),
            (box((.025,.13,.026),(.87,.40,.775),bevel=.005),8),
            (box((.014,.99,.009),(.868,.03,.518),bevel=.001),1),
            # Panel dalam, sandaran lengan dan gagang ikut bergerak dengan pintu.
            (box((.042,1.14,.30),(.811,.04,.63),bevel=.015),9),
            (box((.09,.43,.05),(.755,.14,.70),bevel=.014),1),
            (box((.023,.13,.035),(.778,-.20,.75),bevel=.005),8),
            (box((.018,.08,.016),(.701,-.015,.73),bevel=.003),10),
            (box((.018,.38,.055),(.781,.20,.50),bevel=.005),1),
        ]
        pivot = Vector((-.78,.58,-.58))
        return self.finish("MobilPintuKiri",[(offset(fn,pivot),mat) for fn,mat in pieces])

    def interior(self):
        box=self.box
        pieces=[
            (box((1.32,1.69,.07),(0,.16,.365),bevel=.015),9),
            (box((.15,.92,.20),(0,.16,.47),bevel=.025),1),
            (loft([(-.69,.62,.59,.76,.60,.80),(-.38,.59,.62,.77,.53,.80)]),1),
            (box((.28,.13,.10),(.31,-.39,.83),rot=(-.18,0,0),bevel=.018),1),
            (box((.23,.01,.065),(.31,-.313,.845),rot=(-.18,0,0),bevel=.005),10),
            (box((.21,.018,.14),(0,-.305,.735),rot=(-.13,0,0),bevel=.008),1),
            (box((.17,.012,.10),(0,-.290,.745),rot=(-.13,0,0),bevel=.004),10),
            (box((.085,.12,.025),(0,-.07,.59),bevel=.008),8),
            (box((.05,.05,.025),(0,-.10,.615),bevel=.005),1),
            (box((1.30,.08,.39),(0,1.00,.61),bevel=.02),9),
            (box((1.26,.06,.07),(0,.96,.91),bevel=.014),1),
            (box((.025,1.18,.32),(-.67,.06,.62),bevel=.015),9),
            (box((.07,.42,.05),(-.62,.13,.70),bevel=.012),1),
            (box((.018,.13,.035),(-.625,-.20,.75),bevel=.005),8),
        ]
        for side in [-1,1]:
            x=side*.32
            # Jok coupe rendah dan maju agar kepala di bawah atap dan setir terjangkau.
            kursi=[
                (box((.47,.59,.12),(x,.35,.49),rot=(.06,0,0),bevel=.035),9),
                (box((.38,.43,.025),(x,.31,.56),rot=(.06,0,0),bevel=.015),1),
                (box((.46,.13,.44),(x,.65,.79),rot=(-.14,0,0),bevel=.03),9),
                (box((.31,.03,.30),(x,.568,.80),rot=(-.14,0,0),bevel=.015),1),
                (box((.25,.12,.16),(x,.70,1.065),rot=(-.14,0,0),bevel=.023),9),
                (tube((x-.07,.68,.96),(x-.07,.70,1.03),.012,8),8),
                (tube((x+.07,.68,.96),(x+.07,.70,1.03),.012,8),8),
            ]
            pieces.extend([(offset(fn,Vector((0,-.15,-.13))),mat) for fn,mat in kursi])
            pieces.extend([
                (box((.16,.015,.04),(side*.46,-.321,.745),bevel=.006),1),
            ])
            for i in range(4):
                pieces.append((box((.004,.018,.025),(side*.46-.045+i*.03,-.308,.745),bevel=.001),8))
        for i in range(7):
            pieces.append((box((.018,.008,.010+i*.003),(.22+i*.028,-.304,.84),bevel=.001),3))
        for x in [.225,.415]:
            pieces.append((box((.07,.04,.18),(x,-.52,.44),rot=(-.15,0,0),bevel=.006),7))
        return self.finish("MobilInterior",pieces)

    def setir(self):
        # Mesh berpusat pada poros lokal; runtime memasang dan memutarnya.
        rot=Matrix.Rotation(math.pi/2,4,'Z')
        def ring(bm):
            ring_x(.153,.027,thickness=.023,segments=28)(bm)
            bmesh.ops.transform(bm,verts=list(bm.verts),matrix=rot)
        pieces=[(ring,9),(self.box((.11,.05,.09),(0,0,0),bevel=.015),1),
                (self.cyl(.024,.32,(0,-.16,0),rot=(math.pi/2,0,0),segs=12,bevel=.003),1),
                (self.box((.035,.012,.012),(0,-.03,.01),bevel=.002),3)]
        for a in [0,math.pi,math.pi*1.5]:
            pieces.append((tube((0,0,0),(.135*math.cos(a),0,.135*math.sin(a)),.017,8),8))
        return self.finish("MobilSetir",pieces)

    def motor(self):
        box, cyl = self.box,self.cyl
        pieces = [
            (box((.26,.65,.29),(0,.03,.47),bevel=.035),1),
            (box((.25,.10,.28),(0,-.27,.48),rot=(.22,0,0),bevel=.015),8),
            # Bodi atas menyempit di dekat lutut pengendara.
            (loft([(-.41,.13,.58,.76,.10,.82),(-.22,.225,.55,.80,.16,.88),
                   (.05,.21,.53,.73,.12,.80),(.35,.14,.60,.72,.12,.76)]),0),
            (loft([(.18,.145,.70,.75,.12,.785),(.58,.125,.77,.81,.10,.83),
                   (.74,.09,.73,.77,.07,.80)]),0),
            (box((.26,.49,.075),(0,.26,.785),rot=(.09,0,0),bevel=.027),9),
            (box((.20,.16,.045),(0,.56,.84),rot=(.08,0,0),bevel=.015),9),
            (box((.16,.025,.024),(0,.742,.775),bevel=.005),5),
            (box((.13,.025,.085),(0,.76,.65),rot=(-.22,0,0),bevel=.005),7),
            (ring_x(.295,.18,(0,.58,.36),.033,.07,math.pi-.07,20),1),
            (cyl(.083,.29,(0,.15,.41),rot=(0,math.pi/2,0),segs=16,bevel=.005),8),
            (box((.17,.23,.038),(0,-.09,.32),bevel=.012),1),
        ]
        for side in [-1,1]:
            pieces.extend([
                (prism([(side*.20,-.35,.58),(side*.24,-.23,.77),(side*.24,.08,.70),
                        (side*.18,.24,.49),(side*.18,-.16,.40)],0,.018),0),
                (tube((side*.13,-.38,.73),(side*.14,.20,.42),.021),8),
                (tube((side*.14,.20,.42),(side*.13,.51,.73),.021),8),
                (tube((side*.13,.51,.73),(side*.13,-.38,.73),.016),1),
                (tube((side*.115,.10,.39),(side*.11,.58,.36),.037),1),
                (tube((side*.13,.21,.67),(side*.11,.55,.39),.025),12),
                (tube((side*.17,.07,.37),(side*.28,.07,.36),.023),8),
                (box((.015,.19,.018),(side*.249,-.12,.685),rot=(.18,0,0),bevel=.003),3),
            ])
            for i in range(5):
                pieces.append((box((.015,.028,.12),(side*.245,-.20+i*.045,.56),rot=(.22,0,0),bevel=.002),1))
            for y,z in [(-.26,.71),(.02,.48),(.46,.73)]:
                pieces.append((cyl(.012,.014,(side*.257,y,z),rot=(0,math.pi/2,0),segs=8,bevel=0),8))
        return self.finish("MotorBodi",pieces)

    def stang(self):
        box,cyl = self.box,self.cyl
        pieces = [
            (box((.14,.14,.11),(0,0,-.01),bevel=.016),1),
            (tube((-.22,.10,.09),(.22,.10,.09),.021,12),8),
            (box((.15,.07,.025),(0,.025,.11),rot=(-.35,0,0),bevel=.007),10),
            # Nose follows an angular cowl, screen stays below mirror line.
            (loft([(-.23,.11,-.11,-.015,.09,.01),(-.12,.15,-.12,.04,.10,.08),
                   (.015,.10,-.10,.06,.08,.10)]),0),
            (prism([(-.12,-.145,.03),(.12,-.145,.03),(.085,-.055,.20),(-.085,-.055,.20)],1,.012),2),
            (box((.205,.025,.060),(0,-.24,-.04),bevel=.011),1),
            (box((.074,.012,.022),(-.053,-.257,-.035),bevel=.004),4),
            (box((.074,.012,.022),(.053,-.257,-.035),bevel=.004),4),
            (ring_x(.30,.18,(0,-.15,-.53),.032,.10,math.pi-.10,20),0),
        ]
        for side in [-1,1]:
            pieces.extend([
                (cyl(.030,.13,(side*.26,.10,.09),rot=(0,math.pi/2,0),segs=12,bevel=.005),9),
                (cyl(.025,.018,(side*.33,.10,.09),rot=(0,math.pi/2,0),segs=12,bevel=.003),8),
                (tube((side*.19,.075,.10),(side*.29,.02,.27),.009,8),1),
                (box((.105,.037,.055),(side*.29,.015,.275),rot=(0,0,side*.15),bevel=.012),1),
                (box((.08,.008,.035),(side*.29,.037,.275),bevel=.006),8),
                (tube((side*.12,-.10,-.06),(side*.12,-.19,-.46),.027,12),12),
                (tube((side*.12,-.17,-.34),(side*.12,-.21,-.60),.021,12),8),
                (tube((side*.23,.14,.06),(side*.31,.17,.06),.008,8),8),
            ])
        return self.finish("MotorStang",pieces)

    def roda(self,name,radius,width):
        # Rounded tyre profile, dark sidewalls, non-emissive turbine spokes.
        def tyre(bm):
            rings=[]
            profile=[(-.50,.81),(-.55,.89),(-.43,.98),(-.25,1.0),
                     (.25,1.0),(.43,.98),(.55,.89),(.50,.81)]
            for x,scale in profile:
                rings.append([bm.verts.new((x*width,radius*scale*math.cos(a*2*math.pi/32),
                                           radius*scale*math.sin(a*2*math.pi/32))) for a in range(32)])
            for i in range(len(rings)):
                a,b=rings[i],rings[(i+1)%len(rings)]
                for j in range(32):
                    k=(j+1)%32
                    bm.faces.new([a[j],a[k],b[k],b[j]])
        pieces=[(tyre,7),(self.cyl(radius*.23,width*1.18,(0,0,0),rot=(0,math.pi/2,0),segs=16,bevel=.004),8)]
        for side in [-1,1]:
            x=side*width*.53
            pieces.extend([
                (ring_x(radius*.77,.014,(x,0,0),radius*.06,segments=32),8),
                (ring_x(radius*.59,.008,(x-side*.018,0,0),radius*.018,segments=24),8),
                (self.cyl(radius*.13,.01,(x+side*.015,0,0),rot=(0,math.pi/2,0),segs=16,bevel=.002),1),
            ])
            for i in range(7):
                a=i*2*math.pi/7
                r=radius
                pts=[(x,r*.20*math.cos(a),r*.20*math.sin(a)),
                     (x,r*.70*math.cos(a+.15),r*.70*math.sin(a+.15)),
                     (x,r*.70*math.cos(a+.36),r*.70*math.sin(a+.36)),
                     (x,r*.22*math.cos(a+.43),r*.22*math.sin(a+.43))]
                pieces.append((prism(pts,0,.012),8))
            # One subtle identification mark, not a glowing wheel cover.
            pieces.append((self.box((.008,radius*.17,.015),(x+side*.014,0,radius*.73),bevel=.002),11))
        return self.finish(name,pieces)
