"""Monta as capturas das lojas: legenda no alto e a tela do jogo embaixo.

Uso:
  cd e2e && npx playwright test -c playwright.loja.config.ts
  python tool/loja/capturas.py

Lê build/loja/<projeto>/<idioma>/*.png e grava em art/loja/capturas/:
  play/<idioma>/N.jpg     1080x1920 (Google Play, celular)
  iphone/<idioma>/N.jpg   1320x2868 (App Store, iPhone 6,9")
  ipad/<idioma>/N.jpg     2048x2732 (App Store, iPad 13")

As legendas só prometem o que o jogo tem (veja docs/loja/promessas.md).
Nenhuma cita Android ou Google Play, porque as mesmas vão para a Apple.
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

RAIZ = Path(__file__).resolve().parent.parent.parent
ENTRADA = RAIZ / 'build' / 'loja'
SAIDA = RAIZ / 'art' / 'loja' / 'capturas'
FONTE = str(RAIZ / 'assets' / 'fonts' / 'Fredoka-Variable.ttf')

FUNDO_ALTO = (20, 74, 72)
FUNDO_BAIXO = (9, 32, 31)
TINTA = (253, 246, 227)
LARANJA = (255, 154, 31)

LEGENDAS = {
    '1_final': {
        'pt': ('Desvie de tudo.', 'Morrer faz parte.'),
        'en': ('Dodge everything.', 'Dying is part of it.'),
        'es': ('Esquiva todo.', 'Morir es parte del juego.'),
    },
    '2_jacare': {
        'pt': ('Cuidado com o jacaré', 'Ele te persegue'),
        'en': ('Watch out for the gator', 'He chases you'),
        'es': ('Cuidado con el yacaré', 'Te persigue'),
    },
    '3_correnteza': {
        'pt': ('Cada mundo, um jeito', 'novo de te pegar'),
        'en': ('Every world finds', 'a new way to get you'),
        'es': ('Cada mundo, una forma', 'nueva de atraparte'),
    },
    '4_fantasma': {
        'pt': ('Empacou?', 'A Capi-fantasma mostra o caminho'),
        'en': ('Stuck?', 'The ghost Capi shows the way'),
        'es': ('¿Atascado?', 'La Capi fantasma muestra el camino'),
    },
    '5_mundos': {
        'pt': ('200 fases, 10 mundos', 'e um chefe em cada um'),
        'en': ('200 levels, 10 worlds', 'and a boss in each one'),
        'es': ('200 niveles, 10 mundos', 'y un jefe en cada uno'),
    },
    '6_vitoria': {
        'pt': ('Passe sem morrer', 'e ganhe a laranja dourada'),
        'en': ('Clear it without dying', 'and earn the golden orange'),
        'es': ('Pásalo sin morir', 'y gana la naranja dorada'),
    },
    '7_visuais': {
        'pt': ('Junte laranjas e', 'troque o visual da Capi'),
        'en': ('Collect oranges and', "change Capi's look"),
        'es': ('Junta naranjas y', 'cambia el aspecto de la Capi'),
    },
}


# No iPad os menus ocupam só o meio da tela: aproxima (x, y, fração).
RECORTE_IPAD = {
    '5_mundos': (.18, 0, .64),
    '6_vitoria': (.18, .18, .64),
    '7_visuais': (.2, 0, .6),
}


def fonte(px, peso):
    f = ImageFont.truetype(FONTE, px)
    try:
        f.set_variation_by_axes([peso])
    except Exception:
        pass
    return f


def gradiente(w, h):
    g = Image.new('RGB', (1, 256))
    for y in range(256):
        t = y / 255
        g.putpixel((0, y), tuple(int(FUNDO_ALTO[i] * (1 - t) + FUNDO_BAIXO[i] * t) for i in range(3)))
    return g.resize((w, h))


def caber(d, texto, px, peso, largura):
    while px > 10:
        f = fonte(px, peso)
        if d.textlength(texto, font=f) <= largura:
            return f
        px -= 2
    return fonte(px, peso)


def montar(tela, linhas):
    W, H = tela.size
    img = gradiente(W, H)
    d = ImageDraw.Draw(img)
    topo = int(H * .20)
    m = int(W * .07)
    f1 = caber(d, linhas[0], int(W * .085), 700, W - 2 * m)
    f2 = caber(d, linhas[1], int(W * .062), 500, W - 2 * m)
    y = int(topo * .30)
    d.text((W / 2, y), linhas[0], font=f1, fill=LARANJA, anchor='mt')
    y += int(f1.size * 1.2)
    d.text((W / 2, y), linhas[1], font=f2, fill=TINTA, anchor='mt')

    # A tela do jogo, em cartão de cantos arredondados, com sombra.
    disponivel_h = H - topo - int(H * .03)
    esc = min((W - 2 * m) / W, disponivel_h / H)
    tw, th = int(W * esc), int(H * esc)
    jogo = tela.convert('RGB').resize((tw, th), Image.LANCZOS)
    r = int(W * .045)
    mascara = Image.new('L', (tw, th), 0)
    ImageDraw.Draw(mascara).rounded_rectangle((0, 0, tw - 1, th - 1), r, fill=255)
    x0, y0 = (W - tw) // 2, topo
    sombra = Image.new('L', (W, H), 0)
    ImageDraw.Draw(sombra).rounded_rectangle((x0, y0 + r // 3, x0 + tw, y0 + th + r // 3), r, fill=150)
    sombra = sombra.filter(ImageFilter.GaussianBlur(r * .6))
    img.paste((0, 0, 0), (0, 0), sombra)
    img.paste(jogo, (x0, y0), mascara)
    borda = ImageDraw.Draw(img)
    borda.rounded_rectangle((x0, y0, x0 + tw - 1, y0 + th - 1), r, outline=(111, 207, 196), width=max(2, W // 360))
    return img


def main():
    feitos = 0
    for projeto in sorted(p for p in ENTRADA.iterdir() if p.is_dir()):
        for lingua in sorted(p for p in projeto.iterdir() if p.is_dir()):
            destino = SAIDA / projeto.name / lingua.name
            destino.mkdir(parents=True, exist_ok=True)
            for i, png in enumerate(sorted(p for p in lingua.glob('*.png') if p.stem in LEGENDAS), 1):
                linhas = LEGENDAS[png.stem][lingua.name]
                tela = Image.open(png)
                if projeto.name == 'ipad' and png.stem in RECORTE_IPAD:
                    w, h = tela.size
                    x, y, parte = RECORTE_IPAD[png.stem]
                    tela = tela.crop((int(w * x), int(h * y), int(w * (x + parte)), int(h * (y + parte))))
                    tela = tela.resize((w, h), Image.LANCZOS)
                montar(tela, linhas).save(destino / f'{i}.jpg', quality=90)
                feitos += 1
    print(feitos, 'capturas em', SAIDA.relative_to(RAIZ).as_posix())


if __name__ == '__main__':
    main()
