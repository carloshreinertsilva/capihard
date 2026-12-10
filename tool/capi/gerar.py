"""Gera assets/capi/: o busto da Capi para o CapiHard, a partir das pinturas
do CapiBlocks (poses e acessórios em ../Capiblocks/assets/capi).

Cada imagem é um quadrado em volta da cabeça, com o acessório do visual já
encaixado (pelas mesmas medidas do CapiBlocks: posição em distâncias entre
os olhos) e a base esmaecida, para a Capi aparecer de cima no brejo.

    python tool/capi/gerar.py [pasta do CapiBlocks]
"""
import pathlib
import sys

from PIL import Image, ImageDraw, ImageFilter

RAIZ = pathlib.Path(__file__).resolve().parents[2]
CB = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else RAIZ.parent / 'Capiblocks') / 'assets/capi'
SAIDA = RAIZ / 'assets/capi'
LADO = 160  # px da imagem final (desenhada a ~34 px lógicos: 4x de folga)

# Pose: (olhos x, olhos y, distância entre os olhos, largura e altura da
# pintura original) — de PoseArte em lib/ui/capi_arte.dart do CapiBlocks.
POSES = {
    'jogo': ('preocupado', 547.5, 395.5, 609, 1098, 1649),
    'morte': ('triste', 279.5, 186, 299.5, 560, 812),
    'vitoria': ('comemora', 450, 172.5, 289, 895, 936),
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
# O quadrado: 2,8 distâncias entre os olhos, do topo do chapéu ao queixo.
TOPO, BASE, MEIA = 1.75, 1.05, 1.4


def busto(humor, visual):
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
    # Recorte quadrado (fora da pintura fica transparente).
    caixa = (ex - MEIA * d, ey - TOPO * d, ex + MEIA * d, ey + BASE * d)
    lado = MEIA * 2 * d
    rec = Image.new('RGBA', (round(lado), round(lado)), (0, 0, 0, 0))
    rec.alpha_composite(tela.crop(tuple(round(v) for v in caixa)))
    rec = rec.resize((LADO, LADO), Image.LANCZOS)
    # Base esmaecida: o corpo some em direção à borda de baixo.
    mascara = Image.new('L', (LADO, LADO), 0)
    ImageDraw.Draw(mascara).ellipse((LADO * .04, -LADO * .6, LADO * .96, LADO * .97), fill=255)
    mascara = mascara.filter(ImageFilter.GaussianBlur(LADO * .04))
    alfa = Image.composite(rec.split()[3], Image.new('L', rec.size, 0), mascara)
    rec.putalpha(alfa)
    return rec


def main():
    SAIDA.mkdir(parents=True, exist_ok=True)
    total = 0
    for humor in POSES:
        for visual in VISUAIS:
            busto(humor, visual).save(SAIDA / f'{humor}_{visual}.webp', quality=88, method=6)
            total += 1
    print(total, 'imagens em', SAIDA)


if __name__ == '__main__':
    main()
