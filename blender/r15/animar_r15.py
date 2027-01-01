"""R15: andar e correr.

blender -b --factory-startup -P animar_r15.py -- stills|video PASTA_SAIDA
blender -b --factory-startup -P animar_r15.py -- blend ARQUIVO.blend Andar|Correr
blender -b --factory-startup -P animar_r15.py -- rbxmx ARQUIVO.rbxmx Andar|Correr
Unidade = 1 stud. O personagem olha para -Y; o lado esquerdo dele e +X.
"Correr antes" existe so para comparar com a primeira versao.
"""
import math
import sys

import bpy
from mathutils import Matrix, Vector

MODE, OUT, *ONLY = sys.argv[sys.argv.index("--") + 1:]
FPS, TOTAL = 60, 360
CYCLE = {"Andar": 60, "Correr": 30, "Correr antes": 36}  # quadros a 60 fps
# Parte do ciclo em que cada pe fica no chao. Menor = corrida mais rapida, com as mesmas poses.
STANCE = {"Andar": 0.375, "Correr": 0.255, "Correr antes": 0.375}

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = FPS
scene.frame_start, scene.frame_end = 1, TOTAL


def material(name, rgb):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb, 1)
    return m


MAT = {
    "body": material("Corpo", (0.55, 0.58, 0.65)),
    "head": material("Cabeca", (0.95, 0.78, 0.55)),
    "L": material("Esquerda", (0.95, 0.36, 0.10)),
    "R": material("Direita", (0.08, 0.36, 0.85)),
    "floor": material("Chao", (0.10, 0.11, 0.14)),
    "line": material("Faixa", (0.30, 0.33, 0.40)),
    "text": material("Texto", (0.95, 0.95, 0.95)),
    "dark": material("Rosto", (0.03, 0.03, 0.04)),
}


def box(name, center, size, mat, bevel=0.06):
    x, y, z = (s / 2 for s in size)
    v = [(i * x, j * y, k * z) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)]
    f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    me = bpy.data.meshes.new(name)
    me.from_pydata(v, [], f)
    me.materials.append(MAT[mat])
    ob = bpy.data.objects.new(name, me)
    ob.location = center
    scene.collection.objects.link(ob)
    if bevel:
        mod = ob.modifiers.new("Bevel", "BEVEL")
        mod.width, mod.segments = bevel, 2
    return ob


# osso: (pai, pivo, centro da caixa, tamanho, material)
def r15_parts():
    p = {
        "LowerTorso": (None, (0, 0, 2), (0, 0, 2.2), (1.98, 0.98, 0.5), "body"),
        "UpperTorso": ("LowerTorso", (0, 0, 2.4), (0, 0, 3.2), (2, 1, 1.6), "body"),
        "Head": ("UpperTorso", (0, 0, 4), (0, 0, 4.6), (1.2, 1.2, 1.2), "head"),
    }
    for s, n in ((1, "Left"), (-1, "Right")):
        c = n[0]
        x = s * 1.5
        p[n + "UpperArm"] = ("UpperTorso", (s * 1.0, 0, 3.6), (x, 0, 3.45), (0.98, 0.98, 1.1), c)
        p[n + "LowerArm"] = (n + "UpperArm", (x, 0, 3.0), (x, 0, 2.72), (0.9, 0.9, 1.0), c)
        p[n + "Hand"] = (n + "LowerArm", (x, 0, 2.3), (x, 0, 2.14), (0.94, 0.94, 0.3), "head")
        x = s * 0.5
        p[n + "UpperLeg"] = ("LowerTorso", (x, 0, 2), (x, 0, 1.55), (0.97, 0.97, 1.1), c)
        p[n + "LowerLeg"] = (n + "UpperLeg", (x, 0, 1.178), (x, 0, 0.75), (0.9, 0.9, 1.05), c)
        p[n + "Foot"] = (n + "LowerLeg", (x, 0, 0.252), (x, 0, 0.15), (0.96, 1.0, 0.3), "dark")
    return p


def build(name, parts):
    arm = bpy.data.armatures.new(name)
    rig = bpy.data.objects.new(name, arm)
    scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for b, (parent, piv, *_rest) in parts.items():
        eb = arm.edit_bones.new(b)
        eb.head, eb.tail = piv, Vector(piv) + Vector((0, 0, 0.4))
        eb.roll = 0
        if parent:
            eb.parent = arm.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    for b, (_p, _piv, center, size, mat) in parts.items():
        ob = box(f"{name}_{b}", center, size, mat)
        ob.parent, ob.parent_type, ob.parent_bone = rig, "BONE", b
        tail = arm.bones[b].matrix_local @ Matrix.Translation((0, arm.bones[b].length, 0))
        ob.matrix_parent_inverse = tail.inverted()
        if b == "Head":
            for sx in (-0.25, 0.25):
                eye = box(f"{name}_Eye", (sx, -0.6, 4.7), (0.14, 0.06, 0.3), "dark", 0)
                eye.parent, eye.parent_type, eye.parent_bone = rig, "BONE", b
                eye.matrix_parent_inverse = tail.inverted()
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
    return rig


def curve(keys, p):
    """Catmull-Rom periodica sobre chaves igualmente espacadas."""
    n = len(keys)
    t = (p % 1) * n
    i = int(t)
    t -= i
    a, b, c, d = (keys[(i + k) % n] for k in (-1, 0, 1, 2))
    return 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)


# Fase 0 = calcanhar toca o chao a frente. Graus; quadril positivo = perna a frente.
LEG = {
    "Andar": {
        "hip": (28, 20, 5, -11, -25, -14, 13, 29),
        "knee": (5, 14, 8, 8, 24, 62, 66, 22),
        "foot": (14, 0, 0, 0, -18, -26, -2, 12),

    },
    "Correr": {
        "hip": (27, 9, -17, -38, -34, 4, 46, 46),
        "knee": (20, 32, 18, 10, 56, 104, 94, 50),
        "foot": (2, 0, -3, -42, -74, -82, -32, -2),
    },
}


def turn(pb, pitch=0.0, yaw=0.0, side=0.0):
    """pitch: eixo X; yaw: vertical; side: abre para os lados. Graus."""
    r = math.radians
    m = Matrix.Rotation(r(side), 4, "Z") @ Matrix.Rotation(r(yaw), 4, "Y") @ Matrix.Rotation(r(pitch), 4, "X")
    pb.rotation_quaternion = m.to_quaternion()


LEG["Correr antes"] = LEG["Correr"]


def leg_phase(clip, ph):
    """Encurta ou alonga o apoio sem mudar as poses."""
    ph, st = ph % 1, STANCE[clip]
    return ph * 0.375 / st if ph < st else 0.375 + (ph - st) * 0.625 / (1 - st)


# Graus: quadril (pel), peito (chest), inclinacao da bacia (lean) e da cintura (waist),
# quanto a cabeca compensa a inclinacao (head) e balanco do braco (arm).
BODY = {
    "Andar": dict(pel=6, chest=13, lean=1, waist=3, head=0.75, arm=28, arm_fwd=3),
    "Correr": dict(pel=9, chest=24, lean=12, waist=20, head=0.72, arm=58, arm_fwd=14),
}
BODY["Correr antes"] = BODY["Correr"]


def pose(rig, clip, p):
    B, run, k = rig.pose.bones, clip != "Andar", BODY[clip]
    c = math.cos(2 * math.pi * p)
    legs, lean = LEG[clip], k["lean"]
    for s, n, ph in ((1, "Left", p), (-1, "Right", p + 0.5)):
        cp = math.cos(2 * math.pi * (ph - 0.03))
        late = math.cos(2 * math.pi * (ph - 0.09))
        lp = leg_phase(clip, ph)
        hip, knee = curve(legs["hip"], lp), curve(legs["knee"], lp)
        turn(B[n + "UpperLeg"], pitch=-(hip + lean))
        turn(B[n + "LowerLeg"], pitch=knee)
        turn(B[n + "Foot"], pitch=-(curve(legs["foot"], lp) - hip + knee))
        turn(B[n + "UpperArm"], pitch=-(-k["arm"] * cp + k["arm_fwd"]), side=s * (11 if run else 5))
        turn(B[n + "LowerArm"], pitch=-((88 - 14 * late) if run else (24 - 14 * late)))
        turn(B[n + "Hand"], pitch=-(6 * math.cos(2 * math.pi * (ph - 0.16))))
    bounce = math.cos(4 * math.pi * (p - 0.12))
    turn(B["LowerTorso"], pitch=lean, yaw=-k["pel"] * c, side=(3 if run else 2.5) * math.sin(2 * math.pi * p))
    turn(B["UpperTorso"], pitch=k["waist"] + (3 if run else 1) * bounce, yaw=k["chest"] * c)
    turn(B["Head"], pitch=-(lean + k["waist"]) * k["head"] - bounce, yaw=-(k["chest"] - k["pel"]) * 0.85 * c)


FEET = ("LeftFoot", "RightFoot")

def foot_points(rig, parts, bone):
    _p, _piv, c, s, _m = parts[bone]
    m = rig.pose.bones[bone].matrix @ rig.data.bones[bone].matrix_local.inverted()
    zb = c[2] - s[2] / 2
    return [m @ Vector((c[0], c[1] + sy * s[1] / 2, zb)) for sy in (-1, 1)]


# coxa, canela, tornozelo ao chao, ponta e calcanhar a partir do tornozelo (studs)
RIGS = {
    "classico": (0.822, 0.926, 0.252, 0.5, 0.5),
    "novo": (0.959, 0.568, 0.471, 0.805, 0.437),  # medido no Studio em 2027-01
}


def soles(rig, spec):
    """Ponta e calcanhar de cada pe nas proporcoes de um avatar R15."""
    thigh, shin, ankle, toe, heel = spec
    out = {}
    for n in ("Left", "Right"):
        rot = [(rig.pose.bones[n + b].matrix @ rig.data.bones[n + b].matrix_local.inverted()).to_3x3()
               for b in ("UpperLeg", "LowerLeg", "Foot")]
        q = rig.pose.bones[n + "UpperLeg"].head + rot[0] @ Vector((0, 0, -thigh)) + rot[1] @ Vector((0, 0, -shin))
        out[n + "Foot"] = [q + rot[2] @ Vector((0, y, -ankle)) for y in (-toe, heel)]
    return out


def animate(rig, parts, clip):
    n = CYCLE[clip]
    root = rig.pose.bones["LowerTorso"]
    bases, track, tilt = [], [], []
    lows = {k: [] for k in RIGS}
    for i in range(n):
        p = i / n
        root.location = (0, 0, 0)
        pose(rig, clip, p)
        bpy.context.view_layer.update()
        pts = {b: foot_points(rig, parts, b) for b in FEET}
        spine = rig.pose.bones["Head"].head - root.head
        tilt.append(math.degrees(math.atan2(-spine.y, spine.z)))
        for k, spec in RIGS.items():
            lows[k].append(min(q.z for v in soles(rig, spec).values() for q in v))
        bases.append(-min(lows[k][-1] for k in RIGS))
        pts = soles(rig, RIGS["novo"])
        track.append({b: (min(q.z for q in v), sum(q.y for q in v) / 2) for b, v in pts.items()})
    # suaviza a altura e acrescenta a fase no ar da corrida
    k = 2
    smooth = [max(bases[i], sum(bases[(i + j) % n] for j in range(-k, k + 1)) / (2 * k + 1)) for i in range(n)]
    air = [0.28 * max(0, math.cos(4 * math.pi * (i / n - (STANCE[clip] + 0.5) / 2))) ** 1.5 if clip != "Andar" else 0 for i in range(n)]
    heights = [a + b for a, b in zip(smooth, air)]
    act = bpy.data.actions.new(f"R15_{clip}")
    act.use_fake_user = True
    rig.animation_data_create().action = act
    prev = {}
    for i in range(n + 1):
        j = i % n
        pose(rig, clip, j / n)
        root.location = (0, heights[j], 0)
        root.keyframe_insert("location", frame=i + 1)
        for pb in rig.pose.bones:
            if pb.name in prev and prev[pb.name].dot(pb.rotation_quaternion) < 0:
                pb.rotation_quaternion.negate()
            prev[pb.name] = pb.rotation_quaternion.copy()
            pb.keyframe_insert("rotation_quaternion", frame=i + 1)
    curves = [fc for l in act.layers for st in l.strips for cb in st.channelbags for fc in cb.fcurves]
    seam = max(abs(fc.evaluate(1) - fc.evaluate(n + 1)) for fc in curves)
    for fc in curves:
        fc.modifiers.new("CYCLES")
    # velocidade da esteira = velocidade media do pe de apoio
    sp, clear = [], []
    for i in range(n):
        a, b = track[i], track[(i + 1) % n]
        clear.append(min(v[0] for v in a.values()) + heights[i])
        left = FEET[0]
        if 0.13 <= i / n / STANCE[clip] <= 0.88:  # apoio da perna esquerda
            sp.append((b[left][1] - a[left][1]) * FPS)
    speed = sum(sp) / len(sp)
    for k in RIGS:
        gap = [lows[k][i] + heights[i] for i in range(n) if air[i] < 0.02]
        print(f"CHECK {act.name} {k}: folga do pe de apoio {min(gap):.3f} a {max(gap):.3f}")
    print(f"CHECK {act.name}: emenda={seam:.5f} pe_min={min(clear):.3f} pe_max={max(clear):.3f} "
          f"velocidade={speed:.1f} studs/s altura={max(heights) - min(heights):.2f} tronco={min(tilt):.0f} a {max(tilt):.0f} graus")
    return speed


def label(txt, y, z, size):
    cu = bpy.data.curves.new(txt, "FONT")
    cu.body, cu.size, cu.align_x = txt, size, "CENTER"
    cu.materials.append(MAT["text"])
    ob = bpy.data.objects.new(txt, cu)
    ob.location, ob.rotation_euler = (-4, y, z), (math.radians(90), 0, math.radians(-90))
    scene.collection.objects.link(ob)


SPACING, LENGTH = 7.0, 5.6
CLIPS = ONLY or ["Andar", "Correr antes", "Correr"]
for idx, clip in enumerate(CLIPS):
    parts = r15_parts()
    y0 = ((len(CLIPS) - 1) / 2 - idx) * SPACING
    hub = bpy.data.objects.new(f"Base_{clip}", None)
    hub.location = (0, y0, 0)
    scene.collection.objects.link(hub)
    rig = build("R15" if ONLY else f"R15_{clip}", parts)
    speed = animate(rig, parts, clip)
    rig.parent = hub
    floor = box("Chao", (0, 0, -0.1), (3.6, LENGTH, 0.2), "floor", 0)
    floor.parent = hub
    dist = speed * 3.0  # metade do video
    gap = LENGTH / 4
    dist = gap * max(1, round(dist / gap))
    for q in range(4):
        ln = box("Faixa", (0, 0, 0.005), (3.6, 0.1, 0.02), "line", 0)
        ln.parent = hub
        for f in range(1, TOTAL + 1):
            ln.location.y = (q * gap + dist * (f - 1) / 180) % LENGTH - LENGTH / 2
            ln.keyframe_insert("location", index=1, frame=f)
    # primeira metade: de lado; segunda metade: tres quartos
    for f, a in ((1, 0), (180, 0), (181, -50), (TOTAL, -50)):
        hub.rotation_euler.z = math.radians(a)
        hub.keyframe_insert("rotation_euler", index=2, frame=f)
    label("Correr agora" if clip == "Correr" and not ONLY else clip, y0, 6.1, 0.75)

cam = bpy.data.cameras.new("Camera")
cam.type, cam.ortho_scale = "ORTHO", max(2, len(CLIPS)) * SPACING
cob = bpy.data.objects.new("Camera", cam)
tilt = math.radians(10)
target = Vector((0, 0, 2.9))
cob.location = target + 40 * Vector((-math.cos(tilt), 0, math.sin(tilt)))
cob.rotation_euler = (target - cob.location).to_track_quat("-Z", "Y").to_euler()
scene.collection.objects.link(cob)
scene.camera = cob

r = scene.render
r.engine = "BLENDER_WORKBENCH"
r.resolution_x, r.resolution_y, r.resolution_percentage = 1680, 800, 100
sh = scene.display.shading
sh.light, sh.color_type = "STUDIO", "MATERIAL"
sh.show_cavity = sh.show_shadows = True
scene.display.render_aa = "8"
scene.view_settings.view_transform = "Standard"
scene.view_settings.exposure = 0.8
scene.world = bpy.data.worlds.new("Mundo")
scene.world.color = (0.035, 0.04, 0.055)

if MODE == "stills":
    r.image_settings.file_format = "JPEG"
    for f in (1, 10, 19, 28, 37, 46, 190, 199, 208, 217):
        scene.frame_set(f)
        r.filepath = f"{OUT}/s{f:03d}.jpg"
        bpy.ops.render.render(write_still=True)
elif MODE == "rbxmx":
    exec(compile(open(__file__.replace("animar_r15.py", "exportar_rbxmx.py"), encoding="utf-8").read(), "exportar_rbxmx.py", "exec"))
elif MODE == "blend":
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=OUT)
else:
    r.image_settings.media_type = "VIDEO"
    r.image_settings.file_format = "FFMPEG"
    r.ffmpeg.format, r.ffmpeg.codec = "MPEG4", "H264"
    r.ffmpeg.constant_rate_factor = "HIGH"
    r.filepath = f"{OUT}/r15_correr_16studs.mp4"
    bpy.ops.render.render(animation=True)
print("OK", MODE)
