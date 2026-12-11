"""Monta o ícone do CapiHard: a Capi 3D correndo, no fundo do brejo, com os
espinhos vermelhos do jogo voando em volta.

Uso:
  python tool/loja/icone.py <capi.png> [pasta]

<capi.png> é a Capi recortada (art/loja/fontes/capi_foge.webp, pintada no
Gemini e recortada por tool/recortar_fundo.py do CapiBlocks). Grava em [pasta] (padrão art/loja):
icone_1024.png (o ícone inteiro, sem transparência), icone_fundo.png (só o
brejo) e icone_frente.png (Capi e espinhos, transparente), que formam o
ícone adaptativo do Android. Depois, tool/loja/espalhar_icone.py.
"""

import math
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

N = 1024
SS = 2  # desenha em 2x e reduz (bordas lisas)
M = N * SS

FUNDO = (15, 59, 58)
ESCURO = (9, 32, 31)
AGUA = (111, 207, 196)
ESPINHO = (232, 54, 93)
CONTORNO = (42, 13, 26)


def fundo():
    im = Image.new('RGB', (M, M), ESCURO)
    px = im.load()
    cx, cy = M * .5, M * .58
    r = M * .75
    for y in range(M):
        for x in range(0, M):
            t = min(1.0, math.hypot(x - cx, y - cy) / r)
            t = t * t
            px[x, y] = tuple(int(FUNDO[i] * (1 - t) + ESCURO[i] * t + 18 * (1 - t))
                             for i in range(3))
    return im


def estrela(cx, cy, ro, ri, ang, k=8):
    return [(cx + math.cos(ang + i * math.pi / k) * (ro if i % 2 == 0 else ri),
             cy + math.sin(ang + i * math.pi / k) * (ro if i % 2 == 0 else ri))
            for i in range(k * 2)]


def espinho(d, cx, cy, esc, ang):
    b = 1.6 * esc  # contorno escuro, como no jogo
    d.polygon(estrela(cx, cy, 11.5 * esc + b, 7.5 * esc + b * .6, ang), fill=CONTORNO)
    d.polygon(estrela(cx, cy, 11.5 * esc, 7.5 * esc, ang), fill=ESPINHO)
    rb = 2.2 * esc
    bx, by = cx - 2.5 * esc, cy - 2.5 * esc
    d.ellipse((bx - rb, by - rb, bx + rb, by + rb), fill=(250, 185, 200))


def rastro(d, cx, cy, esc, dx, dy):
    """Risquinhos de movimento atrás do espinho."""
    nx, ny = -dy, dx
    for off, comp, a in ((0, 30, 150), (-6, 20, 100), (6, 20, 100)):
        x0 = cx - dx * 13 * esc + nx * off * esc
        y0 = cy - dy * 13 * esc + ny * off * esc
        d.line((x0, y0, x0 - dx * comp * esc, y0 - dy * comp * esc),
               fill=(232, 54, 93, a), width=max(2, int(1.6 * esc)))


def main(CAPI, PASTA):
    base = fundo().convert('RGBA')
    im = Image.new('RGBA', (M, M))

    # Água salva no chão: uma poça clara sob a Capi.
    camada = Image.new('RGBA', (M, M))
    d = ImageDraw.Draw(camada)
    d.ellipse((M * .18, M * .76, M * .82, M * .93), fill=AGUA + (70,))
    camada = camada.filter(ImageFilter.GaussianBlur(M * .02))
    im.alpha_composite(camada)

    # Espinhos ao fundo (atrás da Capi).
    d = ImageDraw.Draw(im, 'RGBA')
    FUNDOS = [(.13, .20, 6.5, .3, (1, .25)), (.84, .14, 7.5, .9, (-1, .3)),
              (.10, .60, 5.5, 1.4, (1, -.1))]
    for fx, fy, esc, ang, (dx, dy) in FUNDOS:
        n = math.hypot(dx, dy)
        rastro(d, fx * M, fy * M, esc * SS, dx / n, dy / n)
        espinho(d, fx * M, fy * M, esc * SS, ang)

    # A Capi: recorta o que tem cor e encaixa grande, um pouco abaixo do centro.
    capi = Image.open(CAPI).convert('RGBA')
    capi = capi.crop(capi.getbbox())
    alt = int(M * .64)
    capi = capi.resize((int(capi.width * alt / capi.height), alt), Image.LANCZOS)
    x = (M - capi.width) // 2
    y = int(M * .87) - alt
    sombra = Image.new('RGBA', (M, M))
    ds = ImageDraw.Draw(sombra)
    ds.ellipse((M * .32, M * .835, M * .68, M * .895), fill=(0, 0, 0, 110))
    sombra = sombra.filter(ImageFilter.GaussianBlur(M * .012))
    im.alpha_composite(sombra)
    im.alpha_composite(capi, (x, y))

    # Um espinho na frente, passando raspando.
    d = ImageDraw.Draw(im, 'RGBA')
    rastro(d, M * .87, M * .50, 8 * SS, -1, .12)
    espinho(d, M * .87, M * .50, 8 * SS, .5)

    frente = im.resize((N, N), Image.LANCZOS)
    fundo_ = base.resize((N, N), Image.LANCZOS).convert('RGB')
    inteiro = fundo_.convert('RGBA')
    inteiro.alpha_composite(frente)
    os.makedirs(PASTA, exist_ok=True)
    inteiro.convert('RGB').save(os.path.join(PASTA, 'icone_1024.png'))
    fundo_.save(os.path.join(PASTA, 'icone_fundo.png'))
    frente.save(os.path.join(PASTA, 'icone_frente.png'))
    print('ok', PASTA)


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'art/loja')
