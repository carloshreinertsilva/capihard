"""Renderiza as folhas da Capi 3D do CapiHard (vista de cima) para um visual.

Uso:
  blender -b art/capi3d/capi_hard.blend -P tool/capi3d/renderizar.py -- <visual> <pasta>

Grava <pasta>/<visual>/<animação>_<vista>/NNNN.png (fundo transparente). Câmera
ortográfica a 50 graus de altura, as mesmas luzes e o mesmo material do
CapiBlocks (tool/capi3d/renderizar.py de lá), com a pelagem e o acessório do
visual. Depois, tool/capi3d/folhas.py monta as folhas do jogo.
"""

import math
import os
import sys

import bpy
import mathutils as mu

a = sys.argv[sys.argv.index("--") + 1:]
VISUAL, SAIDA = a[0], a[1]
PX = 256
ELEV = math.radians(50)

# Pelagem: matiz/saturação/valor da textura e cor da barriga.
PELAGENS = {
    'caramelo': dict(matiz=0.515, sat=0.95, val=1.14, barriga=(0.64, 0.43, 0.25)),
    'noturna': dict(matiz=0.155, sat=1.45, val=0.95, barriga=(0.55, 0.45, 0.95)),
    'dourada': dict(matiz=0.565, sat=0.95, val=1.75, barriga=(1.0, 0.92, 0.62), metal=0.15),
}
VISUAIS = {'classica': ('caramelo', None), 'chapeu': ('caramelo', 'chapeu'),
           'oculos': ('caramelo', 'oculos'), 'coroa': ('caramelo', 'coroa'),
           'noturna': ('noturna', None), 'dourada': ('dourada', None)}
PELAGEM, ACC = VISUAIS[VISUAL]
PEL = PELAGENS[PELAGEM]

# Animações: (ação, expressão, quadros (início, fim, passo), vistas).
# Vistas: ângulo da câmera em volta da Capi (0 = de frente).
VISTAS = {'baixo': 0, 'cima': 180, 'lado': 90}
ANIMS = {
    'corre': ('capi_corre', 'preocupado', (0, 11, 1), ('baixo', 'cima', 'lado')),
    'parado': ('capi_preocupado', 'preocupado', (0, 56, 4), ('baixo', 'cima', 'lado')),
    'triste': ('capi_triste', 'triste', (0, 84, 6), ('baixo', 'cima', 'lado')),
    'comemora': ('capi_comemora', 'feliz', (0, 46, 2), ('baixo',)),
}

sc = bpy.context.scene
arm = [o for o in sc.objects if o.type == 'ARMATURE'][0]

sc.render.engine = 'BLENDER_EEVEE'
sc.render.film_transparent = True
sc.view_settings.view_transform = 'Standard'
sc.render.resolution_x = sc.render.resolution_y = PX
sc.render.image_settings.file_format = 'PNG'
sc.render.image_settings.color_mode = 'RGBA'

# Altura de referência: o Capi em pé (sem animação) mede ~1.0
H = 1.0
alvo = mu.Vector((0, 0, 0.5))
cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
sc.collection.objects.link(cam)
sc.camera = cam
cam.data.type = 'ORTHO'
cam.data.ortho_scale = H * 1.5
d = 6.0
cam.data.clip_end = 50

# Visual "suave": luz grande e clara vinda da frente, quase sem sombra dura,
# como nas poses 2D do jogo (render de estúdio, toque de pelúcia).
E = lambda k, d: float(os.environ.get(k, d))
LUZES = [('chave', (-2.5, -4.0, 3.5), E('CAPI_CHAVE', 280), 6.0),
         ('preenche', (3.5, -3.5, 1.0), E('CAPI_PREENCHE', 140), 6.0),
         ('contorno', (1.0, 4.0, 3.5), E('CAPI_CONTORNO', 170), 3.0),
         ('baixo', (0.0, -3.0, -2.0), E('CAPI_BAIXO', 50), 6.0)]
for nome, loc, en, tam in LUZES:
    L = bpy.data.objects.new(nome, bpy.data.lights.new(nome, 'AREA'))
    L.data.energy = en
    L.data.size = tam
    L.location = alvo + mu.Vector(loc)
    L.rotation_euler = (alvo - L.location).to_track_quat('-Z', 'Y').to_euler()
    sc.collection.objects.link(L)
w = bpy.data.worlds.new('w')
sc.world = w
w.use_nodes = True
bg = w.node_tree.nodes['Background']
bg.inputs[0].default_value = (1.0, 0.97, 0.93, 1)
bg.inputs[1].default_value = E('CAPI_MUNDO', 0.85)

MOTOR = os.environ.get('CAPI_MOTOR', 'BLENDER_EEVEE')
if MOTOR == 'CYCLES':
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = int(E('CAPI_AMOSTRAS', 64))
    sc.cycles.use_denoising = True
    sc.cycles.device = os.environ.get('CAPI_DISPOSITIVO', 'CPU')
    sc.cycles.max_bounces = 6
sc.view_settings.view_transform = os.environ.get('CAPI_TOM', 'Standard')
if sc.view_settings.view_transform == 'AgX':
    sc.view_settings.look = os.environ.get('CAPI_LOOK', 'AgX - Medium Low Contrast')

# Acerta a cor com as poses 2D do jogo (caramelo menos saturado e mais claro).
capi = [o for o in sc.objects if o.type == 'MESH'
        and any(md.type == 'ARMATURE' for md in o.modifiers)]
for m in {s.material for o in capi for s in o.material_slots if s.material}:
    if not m.node_tree:
        continue
    nt = m.node_tree
    bs = [n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED']
    if not bs or not bs[0].inputs['Base Color'].links:
        continue
    origem = bs[0].inputs['Base Color'].links[0].from_socket
    hsv = nt.nodes.new('ShaderNodeHueSaturation')
    hsv.inputs['Hue'].default_value = PEL['matiz']
    hsv.inputs['Saturation'].default_value = PEL['sat']
    hsv.inputs['Value'].default_value = PEL['val']
    # contraste: destaca a barriga creme do resto do corpo, como no 2D
    bc = nt.nodes.new('ShaderNodeBrightContrast')
    bc.inputs['Contrast'].default_value = E('CAPI_CONTRASTE', 0.0)
    nt.links.new(origem, bc.inputs['Color'])
    origem = bc.outputs['Color']
    nt.links.new(origem, hsv.inputs['Color'])
    nt.links.new(hsv.outputs['Color'], bs[0].inputs['Base Color'])
    # barriga creme (atributo "barriga", feito pelo barriga.py)
    at = nt.nodes.new('ShaderNodeAttribute')
    at.attribute_name = 'barriga'
    mx = nt.nodes.new('ShaderNodeMix')
    mx.data_type = 'RGBA'
    mx.blend_type = 'MIX'
    nt.links.new(at.outputs['Fac'], mx.inputs['Factor'])
    nt.links.new(hsv.outputs['Color'], mx.inputs[6])
    mx.inputs[7].default_value = (*PEL['barriga'], 1)   # creme do 2D
    nt.links.new(mx.outputs[2], bs[0].inputs['Base Color'])
    b = bs[0]
    # pelúcia: um pouco de luz por dentro (subsurface) e brilho de veludo
    b.inputs['Roughness'].default_value = E('CAPI_ASPEREZA', 0.62)
    b.inputs['Subsurface Weight'].default_value = E('CAPI_SSS', 0.25)
    b.inputs['Subsurface Radius'].default_value = (1.0, 0.45, 0.25)
    b.inputs['Subsurface Scale'].default_value = 0.04
    b.inputs['Sheen Weight'].default_value = E('CAPI_VELUDO', 0.35)
    b.inputs['Metallic'].default_value = PEL.get('metal', 0.0)
    b.inputs['Sheen Roughness'].default_value = 0.5



def expressao(EXPR):
    for o in capi:
        nova = bpy.data.images.get('capi_rosto_' + EXPR) or bpy.data.images['capi_base_limpa']
        for s_ in o.material_slots:
            for n in s_.material.node_tree.nodes:
                if n.type == 'TEX_IMAGE' and n.image and (
                        n.image.name == 'capi_base_limpa' or n.image.name.startswith('capi_rosto_')):
                    n.image = nova
        ks = o.data.shape_keys
        if ks and 'olhos_fechados' in ks.key_blocks:
            ks.key_blocks['olhos_fechados'].value = 1.0 if EXPR == 'feliz' else 0.0



for col in bpy.data.collections:
    if col.name.startswith('acc_'):
        col.hide_render = col.name != 'acc_' + str(ACC)

sc.render.fps = 30
# O icone.py reaproveita o preparo acima (luzes, pelagem, acessório) e pula
# as folhas.
for nome, (acao, expr, (f0, f1, passo), vistas) in (
        {} if __name__ != '__main__' else ANIMS).items():
    arm.animation_data.action = bpy.data.actions[acao]
    expressao(expr)
    for v in vistas:
        ang = math.radians(VISTAS[v])
        cam.location = alvo + mu.Vector((d * math.cos(ELEV) * math.sin(ang),
                                         -d * math.cos(ELEV) * math.cos(ang),
                                         d * math.sin(ELEV)))
        cam.rotation_euler = (alvo - cam.location).to_track_quat('-Z', 'Y').to_euler()
        pasta = os.path.join(SAIDA, VISUAL, nome + '_' + v)
        os.makedirs(pasta, exist_ok=True)
        for i, f in enumerate(range(f0, f1 + 1, passo)):
            sc.frame_set(f)
            sc.render.filepath = os.path.join(pasta, '%04d.png' % i)
            bpy.ops.render.render(write_still=True)
        print('FEITO', VISUAL, nome, v)
