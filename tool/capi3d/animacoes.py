"""Animações da Capi do CapiHard (o jogo visto de cima), sobre a Capi 3D
do CapiBlocks.

Uso:
  blender -b ../Capiblocks/art/capi/3d/capi_animado.blend -P tool/capi3d/animacoes.py -- <saída.blend>

Usa as mesmas poses do CapiBlocks (tool/capi3d/animacoes.py de lá), com as
pernas a mais, e grava uma CÓPIA: o arquivo do CapiBlocks não muda.
"""

import math
import sys

import bpy
import mathutils as mu

SAIDA = sys.argv[sys.argv.index("--") + 1]
arm = bpy.data.objects['Armature']
P = 'mixamorig:'
sc = bpy.context.scene
sc.render.fps = 30

# --- 2. poses -------------------------------------------------------------
ossos = {b.name: b for b in arm.data.bones}
rest = {n: (arm.matrix_world @ b.matrix_local).to_quaternion()
        for n, b in ossos.items()}
X, Y, Z = mu.Vector((1, 0, 0)), mu.Vector((0, 1, 0)), mu.Vector((0, 0, 1))


def rq(eixo, graus):
    return mu.Quaternion(eixo, math.radians(graus))


def local(nome_osso, R):
    B = rest[nome_osso]
    return B.inverted() @ R @ B


def pose(bracoE=(55, 12), bracoD=(55, 12), anteE=8, anteD=8,
         cabeca=(0, 0, 0), tronco=(0, 0), pulo=0.0, achata=1.0, gira=0.0,
         coxaE=0, coxaD=0, joelhoE=0, joelhoD=0):
    """Converte a pose em rotações locais de cada osso."""
    r = {}
    # braço esquerdo (+x): descer = +Y; frente = -Z
    r['LeftArm'] = rq(Z, -bracoE[1]) @ rq(Y, bracoE[0])
    r['RightArm'] = rq(Z, bracoD[1]) @ rq(Y, -bracoD[0])
    r['LeftForeArm'] = rq(Y, anteE)
    r['RightForeArm'] = rq(Y, -anteD)
    inc, acena, gir = cabeca
    r['Head'] = rq(Z, gir) @ rq(X, acena) @ rq(Y, inc)
    r['Neck'] = rq(X, acena * 0.3)
    r['Spine1'] = rq(X, tronco[1] * 0.5) @ rq(Y, tronco[0] * 0.5)
    r['Spine2'] = rq(X, tronco[1] * 0.5) @ rq(Y, tronco[0] * 0.5)
    r['Hips'] = rq(Z, gira)
    r['LeftUpLeg'] = rq(X, coxaE)
    r['RightUpLeg'] = rq(X, coxaD)
    r['LeftLeg'] = rq(X, joelhoE)
    r['RightLeg'] = rq(X, joelhoD)
    out = {P + k: local(P + k, R) for k, R in r.items()}
    # pulo + achatar/esticar no quadril, com os pés no chão ao achatar
    pe_z, quadril_z = 0.014, 0.158
    dz = pulo + (pe_z - quadril_z) * (1 - achata)
    lado = 1 / math.sqrt(achata)
    return out, mu.Vector((0, 0, dz)), (lado, achata, lado)


def grava(nome_acao, chaves, n_quadros):
    """chaves: lista de (quadro, kwargs de pose). O último deve repetir o
    primeiro para a animação fechar em loop."""
    act = bpy.data.actions.get(nome_acao)
    if act:
        bpy.data.actions.remove(act)
    act = bpy.data.actions.new(nome_acao)
    act.use_fake_user = True  # mantém a ação no .blend mesmo sem uso
    arm.animation_data_create()
    arm.animation_data.action = act
    todos = [b for b in arm.pose.bones]
    hips = arm.pose.bones[P + 'Hips']
    Bh = rest[P + 'Hips']
    for f, kw in chaves:
        rot, loc, esc = pose(**kw)
        for pb in todos:
            pb.rotation_mode = 'QUATERNION'
            pb.rotation_quaternion = rot.get(pb.name, mu.Quaternion())
            pb.location = (0, 0, 0)
            pb.scale = (1, 1, 1)
        hips.location = Bh.inverted() @ loc
        hips.scale = esc
        for pb in todos:
            if any(k in pb.name for k in ('Index', 'Middle', 'Ring',
                                          'Pinky', 'Thumb', 'Toe')):
                continue
            pb.keyframe_insert('rotation_quaternion', frame=f)
        hips.keyframe_insert('location', frame=f)
        hips.keyframe_insert('scale', frame=f)
    act.frame_range = (0, n_quadros - 1)
    act.use_frame_range = True
    print('ACAO', nome_acao, n_quadros, 'quadros')



BASE = dict(bracoE=(50, 14), bracoD=(50, 14))


def com(**kw):
    d = dict(BASE)
    d.update(kw)
    return d


# Corrida: trote curto de perninhas, 12 quadros (0,4 s) por ciclo. Braços
# opostos às pernas, corpo inclinado para a frente, pulinho no meio de cada
# passo e achatada ao pisar. Frente = ângulo negativo.
A, J = 50, 42          # coxa e joelho
PASSO_E = com(coxaE=-A, coxaD=A, joelhoD=J, bracoE=(48, -20), bracoD=(48, 34),
              tronco=(5, 10), cabeca=(-4, -4, 0), gira=10, achata=0.94)
PASSO_D = com(coxaE=A, coxaD=-A, joelhoE=J, bracoE=(48, 34), bracoD=(48, -20),
              tronco=(-5, 10), cabeca=(4, -4, 0), gira=-10, achata=0.94)
NO_AR = dict(tronco=(0, 9), cabeca=(0, -6, 0), pulo=0.045, achata=1.06,
             joelhoE=J * 0.6, joelhoD=J * 0.6)
grava('capi_corre', [
    (0, PASSO_E),
    (3, com(**NO_AR)),
    (6, PASSO_D),
    (9, com(**NO_AR)),
    (12, PASSO_E),
], 12)

bpy.ops.wm.save_as_mainfile(filepath=SAIDA, copy=True)
print('SALVO', SAIDA)
