"""Espalha o ícone (art/loja/icone_*.png, de tool/loja/icone.py) por todos os
tamanhos: lojas, iPhone, Android (antigo e adaptativo) e web.

Uso: python tool/loja/espalhar_icone.py
"""

import json
from pathlib import Path

from PIL import Image

RAIZ = Path(__file__).resolve().parent.parent.parent
ART = RAIZ / 'art' / 'loja'
inteiro = Image.open(ART / 'icone_1024.png').convert('RGB')
fundo = Image.open(ART / 'icone_fundo.png').convert('RGB')
frente = Image.open(ART / 'icone_frente.png').convert('RGBA')


def lado(img, n):
    return img.resize((n, n), Image.LANCZOS)


def salvar(img, caminho):
    caminho = RAIZ / caminho
    caminho.parent.mkdir(parents=True, exist_ok=True)
    img.save(caminho, optimize=True)
    print('  ', caminho.relative_to(RAIZ).as_posix(), img.size[0])


# Lojas: 512 para a Play, 1024 para a App Store (fica no AppIcon).
salvar(lado(inteiro, 512), 'art/loja/icone_512.png')

# iPhone: cada tamanho pedido no Contents.json (sem transparência).
pasta = 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
for img in json.load(open(RAIZ / pasta / 'Contents.json'))['images']:
    pts = float(img['size'].split('x')[0])
    escala = int(img['scale'][0])
    salvar(lado(inteiro, round(pts * escala)), f"{pasta}/{img['filename']}")

# Android. Adaptativo: 108 dp, o celular mostra até os 72 dp do meio. O
# fundo ocupa tudo; a frente (Capi e espinhos) cabe em 80 dp, para nenhum
# formato de recorte cortar as orelhas.
for nome, d in (('mdpi', 1), ('hdpi', 1.5), ('xhdpi', 2), ('xxhdpi', 3), ('xxxhdpi', 4)):
    res = f'android/app/src/main/res/mipmap-{nome}'
    salvar(lado(inteiro, round(48 * d)), f'{res}/ic_launcher.png')
    n = round(108 * d)
    salvar(lado(fundo, n), f'{res}/ic_launcher_fundo.png')
    tela = Image.new('RGBA', (n, n))
    m = round(n * 80 / 108)
    tela.paste(lado(frente, m), ((n - m) // 2, (n - m) // 2))
    salvar(tela, f'{res}/ic_launcher_frente.png')

# Web.
salvar(lado(inteiro, 32), 'web/favicon.png')
for n in (192, 512):
    salvar(lado(inteiro, n), f'web/icons/Icon-{n}.png')
    salvar(lado(inteiro, n), f'web/icons/Icon-maskable-{n}.png')
