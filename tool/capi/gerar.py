"""Gera assets/capi/: a Capi feliz de corpo inteiro para os menus do
CapiHard, a partir das pinturas do CapiBlocks (poses e acessórios em
../Capiblocks/assets/capi).

Cada imagem tem o acessório do visual já encaixado (pelas mesmas medidas do
CapiBlocks: posição em distâncias entre os olhos) e a mesma moldura em
todos os visuais, com folga em cima para o chapéu e a coroa. Dentro da fase
a Capi é a 3D (tool/capi3d/).

    python tool/capi/gerar.py [pasta do CapiBlocks]
"""
import pathlib
import sys

from PIL import Image

RAIZ = pathlib.Path(__file__).resolve().parents[2]
CB = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else RAIZ.parent / 'Capiblocks') / 'assets/capi'
SAIDA = RAIZ / 'assets/capi'
ALTURA = 256  # px da imagem final (desenhada a ~52 px lógicos)

# Pose: (olhos x, olhos y, distância entre os olhos, largura e altura da
# pintura original) — de PoseArte em lib/ui/capi_arte.dart do CapiBlocks.
POSES = {
    'menu': ('feliz', 699.5, 379.5, 609, 1400, 1640),
}
# Acessório: (arquivo, largura, dx, dy, fx, fy) em distâncias entre os olhos.
ITENS = {
    'chapeu': ('straw', 2.15, 0, -0.14, 0.5, 1),
    'oculos': ('oculos_sol', 1.72, 0, 0.0, 0.5, 0.5),
    'coroa': ('crown', 1.15, 0, -0.44, 0.5, 1),
}
# Visual do CapiHard: (pelagem, acessório).
VISUAIS = {
    'classica': ('caramelo', None),
    'chapeu': ('caramelo', 'chapeu'),
    'oculos': ('caramelo', 'oculos'),
    'coroa': ('caramelo', 'coroa'),
    'noturna': ('galaxia', None),
    'dourada': ('dourado', None),
}
# Folga acima dos olhos (chapéu e coroa), em distâncias entre os olhos.
TOPO = 1.75


def retrato(humor, visual):
    nome, ex, ey, d, w, _ = POSES[humor]
    pelagem, item = VISUAIS[visual]
    corpo = Image.open(CB / f'poses/{nome}_{pelagem}.webp').convert('RGBA')
    k = corpo.width / w
    ex, ey, d = ex * k, ey * k, d * k
    # Margem em volta: o chapéu passa da borda de cima da pintura.
    m = round(2 * d)
    tela = Image.new('RGBA', (corpo.width + 2 * m, corpo.height + 2 * m), (0, 0, 0, 0))
    tela.alpha_composite(corpo, (m, m))
    ex, ey = ex + m, ey + m
    if item:
        arq, larg, dx, dy, fx, fy = ITENS[item]
        im = Image.open(CB / f'itens/{arq}.webp').convert('RGBA')
        lw = larg * d
        im = im.resize((round(lw), round(lw * im.height / im.width)), Image.LANCZOS)
        x = ex + dx * d - fx * im.width
        y = ey + dy * d - fy * im.height
        maior = Image.new('RGBA', tela.size, (0, 0, 0, 0))
        maior.alpha_composite(im, (round(x), round(y)))
        tela = Image.alpha_composite(tela, maior)
    # Moldura: dos olhos até as bordas da pintura, e TOPO acima dos olhos.
    _, _, _, _, w, h = POSES[humor]
    k2 = corpo.width / w
    meia = max(ex - m, m + w * k2 - ex)
    caixa = (ex - meia, ey - TOPO * d, ex + meia, m + h * k2)
    rec = tela.crop(tuple(round(v) for v in caixa))
    rec = rec.resize((round(ALTURA * rec.width / rec.height), ALTURA), Image.LANCZOS)
    return rec


def main():
    SAIDA.mkdir(parents=True, exist_ok=True)
    total = 0
    for humor in POSES:
        for visual in VISUAIS:
            retrato(humor, visual).save(SAIDA / f'{humor}_{visual}.webp', quality=88, method=6)
            total += 1
    print(total, 'imagens em', SAIDA)


if __name__ == '__main__':
    main()
