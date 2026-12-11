"""Renderiza a Capi do ícone do CapiHard: correndo na direção de quem olha,
preocupada, em perspectiva e um pouco de baixo.

Uso:
  blender -b art/capi3d/capi_hard.blend -P tool/capi3d/icone.py -- <saida.png> [quadro] [giro]

Grava um PNG 1024x1024 com fundo transparente; tool/loja/icone.py monta o
ícone com o fundo do brejo e os espinhos.
"""

import math
import os
import runpy
import sys

import bpy
import mathutils as mu

a = sys.argv[sys.argv.index("--") + 1:]
SAIDA = a[0]
QUADRO = int(a[1]) if len(a) > 1 else 3
GIRO = math.radians(float(a[2]) if len(a) > 2 else -22)

# Prepara a cena como as folhas do jogo (visual clássico).
sys.argv = [sys.argv[0], '--', 'classica', os.path.dirname(SAIDA) or '.']
g = runpy.run_path(os.path.join(os.path.dirname(__file__), 'renderizar.py'),
                   run_name='preparo')
sc, arm, cam, alvo = g['sc'], g['arm'], g['cam'], g['alvo']

sc.render.engine = 'CYCLES'
sc.cycles.samples = 96
sc.cycles.use_denoising = True
sc.render.resolution_x = sc.render.resolution_y = 1024

arm.animation_data.action = bpy.data.actions['capi_corre']
g['expressao']('preocupado')
sc.frame_set(QUADRO)

cam.data.type = 'PERSP'
cam.data.lens = 70
foco = mu.Vector((0, 0, 0.55))
d = 4.3
cam.location = foco + mu.Vector((d * math.sin(GIRO) * math.cos(0.12),
                                 -d * math.cos(GIRO) * math.cos(0.12),
                                 d * math.sin(0.12)))
cam.rotation_euler = (foco - cam.location).to_track_quat('-Z', 'Y').to_euler()

sc.render.filepath = SAIDA
bpy.ops.render.render(write_still=True)
print('FEITO', SAIDA)
