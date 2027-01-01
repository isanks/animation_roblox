"""Chamado por animar_r15.py (modo rbxmx): grava a animacao como KeyframeSequence.

Eixos: Blender (-X direita, +Z cima, -Y frente) -> Roblox (+X direita, +Y cima, -Z frente).
"""
AXES = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))
clip, STEP = CLIPS[0], 2
n = CYCLE[clip]
ids = iter(range(1, 10 ** 6))


def cframe(pb):
    rest = pb.bone.matrix_local.to_3x3()
    rot = AXES @ rest @ pb.matrix_basis.to_3x3() @ rest.inverted() @ AXES.inverted()
    pos = AXES @ rest @ pb.location
    tags = "".join(f"<{a}>{v:.6f}</{a}>" for a, v in zip("XYZ", pos))
    return tags + "".join(f"<R{i}{j}>{rot[i][j]:.6f}</R{i}{j}>" for i in range(3) for j in range(3))


IDENT = "<X>0</X><Y>0</Y><Z>0</Z>" + "".join(f"<R{i}{j}>{int(i == j)}</R{i}{j}>" for i in range(3) for j in range(3))


def pose_xml(name, cf, weight, children):
    return (f'<Item class="Pose" referent="RBX{next(ids)}"><Properties><string name="Name">{name}</string>'
            f'<CoordinateFrame name="CFrame">{cf}</CoordinateFrame><float name="Weight">{weight}</float>'
            f'<token name="EasingStyle">0</token><token name="EasingDirection">0</token></Properties>{children}</Item>')


def bone_xml(pb):
    return pose_xml(pb.name, cframe(pb), 1, "".join(bone_xml(c) for c in pb.children))


keys = []
for i in range(0, n + 1, STEP):
    scene.frame_set(i + 1)
    body = pose_xml("HumanoidRootPart", IDENT, 0, bone_xml(rig.pose.bones["LowerTorso"]))
    keys.append(f'<Item class="Keyframe" referent="RBX{next(ids)}"><Properties><string name="Name">Keyframe</string>'
                f'<float name="Time">{i / FPS:.6f}</float></Properties>{body}</Item>')
xml = (f'<roblox version="4"><Item class="KeyframeSequence" referent="RBX0"><Properties>'
       f'<string name="Name">{clip}</string><bool name="Loop">true</bool><token name="Priority">1</token>'
       f'<float name="AuthoredHipHeight">2</float></Properties>{"".join(keys)}</Item></roblox>\n')
with open(OUT, "w", encoding="utf-8", newline="\n") as fh:
    fh.write(xml)
