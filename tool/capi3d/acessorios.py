"""Põe os acessórios dos visuais do CapiHard na Capi 3D.

Uso:
  blender -b art/capi3d/capi_hard.blend -P tool/capi3d/acessorios.py -- [pasta do CapiBlocks]

- óculos: o modelo do Tripo do CapiBlocks (art/capi/3d/acessorios/oculos_sol.glb),
  com o mesmo encaixe de lá;
- chapéu de palha e coroa: modelados aqui mesmo, simples (no jogo a Capi
  tem ~44 px).
Cada um fica na coleção "acc_<visual>", presa ao osso da cabeça; o
renderizar.py liga só a do visual que está desenhando. Salva no mesmo .blend.
"""

import math
import os
import sys

import bpy
import mathutils as mu
import numpy as np

a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CB = a[0] if a else os.path.join(os.path.dirname(RAIZ), 'Capiblocks')
OSSO = 'mixamorig:Head'

sc = bpy.context.scene
arm = [o for o in sc.objects if o.type == 'ARMATURE'][0]
arm.data.pose_position = 'REST'
bpy.context.view_layer.update()


def colecao(nome):
    col = bpy.data.collections.get(nome)
    if col:
        for o in list(col.objects):
            bpy.data.objects.remove(o)
    else:
        col = bpy.data.collections.new(nome)
        sc.collection.children.link(col)
    return col


def material(nome, cor, metal=0.0, aspereza=0.6):
    m = bpy.data.materials.get(nome) or bpy.data.materials.new(nome)
    m.use_nodes = True
    b = [n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'][0]
    b.inputs['Base Color'].default_value = (*cor, 1)
    b.inputs['Metallic'].default_value = metal
    b.inputs['Roughness'].default_value = aspereza
    return m


def prende(objs, col):
    for o in objs:
        for x in list(o.users_collection):
            x.objects.unlink(o)
        col.objects.link(o)
        mw = o.matrix_world.copy()
        o.parent = arm
        o.parent_type = 'BONE'
        o.parent_bone = OSSO
        bpy.context.view_layer.update()
        o.matrix_world = mw
        o.visible_shadow = False
        for p in o.data.polygons:
            p.use_smooth = True


# Alto da cabeça (sem orelhas) em z 0,84; as orelhas vão até ~0,9.
TOPO = mu.Vector((0.0, 0.03, 0.84))
INCLINA = mu.Matrix.Rotation(math.radians(-6), 4, 'X')


def no_topo(o, dz=0.0):
    o.matrix_world = (mu.Matrix.Translation(TOPO) @ INCLINA
                      @ mu.Matrix.Translation((0, 0, dz)) @ o.matrix_world)


# --- chapéu de palha ---------------------------------------------------------
col = colecao('acc_chapeu')
palha = material('palha', (0.50, 0.33, 0.11), aspereza=0.9)
fita = material('fita', (0.45, 0.06, 0.05), aspereza=0.6)
bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=0.31, depth=0.025, location=(0, 0, 0))
aba = bpy.context.object
bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=20, radius=0.19, location=(0, 0, 0))
copa = bpy.context.object
copa.scale = (1, 1, 0.95)
bpy.ops.object.transform_apply(scale=True)
bpy.ops.mesh.primitive_torus_add(major_radius=0.188, minor_radius=0.016, location=(0, 0, 0.03))
faixa = bpy.context.object
for o, m in ((aba, palha), (copa, palha), (faixa, fita)):
    o.data.materials.append(m)
# a aba fica acima das orelhas
for o in (aba, copa, faixa):
    no_topo(o, 0.10)
aba.name, copa.name, faixa.name = 'chapeu_aba', 'chapeu_copa', 'chapeu_fita'
prende([aba, copa, faixa], col)

# --- coroa -------------------------------------------------------------------
col = colecao('acc_coroa')
ouro = material('ouro', (1.0, 0.74, 0.18), metal=0.9, aspereza=0.28)
rubi = material('rubi', (0.80, 0.05, 0.12), aspereza=0.2)
pecas = []
bpy.ops.mesh.primitive_cylinder_add(vertices=40, radius=0.15, depth=0.11,
                                    end_fill_type='NOTHING', location=(0, 0, 0.055))
aro = bpy.context.object
aro.modifiers.new('casca', 'SOLIDIFY').thickness = 0.035
aro.data.materials.append(ouro)
pecas.append(aro)
for i in range(5):
    ang = i * 2 * math.pi / 5
    x, y = 0.15 * math.sin(ang), -0.15 * math.cos(ang)
    bpy.ops.mesh.primitive_cone_add(vertices=12, radius1=0.06, radius2=0.0, depth=0.12,
                                    location=(x, y, 0.165))
    pon = bpy.context.object
    pon.data.materials.append(ouro)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.016,
                                         location=(x, y, 0.23))
    bola = bpy.context.object
    bola.data.materials.append(ouro)
    pecas += [pon, bola]
bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=0.03,
                                     location=(0, -0.168, 0.055))
pedra = bpy.context.object
pedra.data.materials.append(rubi)
pecas.append(pedra)
for o in pecas:
    no_topo(o, 0.07)
prende(pecas, col)

# --- óculos (Tripo, do CapiBlocks) -------------------------------------------
col = colecao('acc_oculos')
antes = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=os.path.join(CB, 'art', 'capi', '3d', 'acessorios', 'oculos_sol.glb'))
novos = [o for o in bpy.data.objects if o not in antes]
malhas = [o for o in novos if o.type == 'MESH']
for o in malhas:
    mw = o.matrix_world.copy()
    o.parent = None
    o.matrix_world = mw
for o in novos:
    if o.type != 'MESH':
        bpy.data.objects.remove(o)
bpy.ops.object.select_all(action='DESELECT')
for o in malhas:
    o.select_set(True)
bpy.context.view_layer.objects.active = malhas[0]
if len(malhas) > 1:
    bpy.ops.object.join()
o = bpy.context.view_layer.objects.active
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
o.name = 'acc_oculos'
v = np.array([x.co[:] for x in o.data.vertices])
lo, hi = v.min(0), v.max(0)
c = (lo + hi) / 2
s = 0.44 / (hi[0] - lo[0])
# a frente das lentes (y mínimo) encosta no rosto, na altura dos olhos
o.matrix_world = (mu.Matrix.Translation((0.0, -0.30, 0.825))
                  @ mu.Matrix.Rotation(math.radians(-4), 4, 'X')
                  @ mu.Matrix.Diagonal((s, s, s, 1))
                  @ mu.Matrix.Translation(-mu.Vector((c[0], lo[1], c[2]))))
o.data.materials.clear()
o.data.materials.append(material('oculos_preto', (0.02, 0.02, 0.025), metal=0.3, aspereza=0.15))
prende([o], col)

arm.data.pose_position = 'POSE'
bpy.ops.wm.save_mainfile()
print('ACESSORIOS PRONTOS')
