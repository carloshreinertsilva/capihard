"""Banner da Google Play (1024x500): a Capi 3D, o nome e uma frase.

Uso: python tool/loja/banner.py <capi.png>   (sai de tool/capi3d/icone.py)
Grava art/loja/banner_<idioma>.png.
"""

import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).parent))
from capturas import LARANJA, TINTA, fonte, gradiente  # noqa: E402
from icone import espinho, rastro  # noqa: E402

RAIZ = Path(__file__).resolve().parent.parent.parent
FRASES = {'pt': 'Desvie. Morra. Tente de novo.',
          'en': 'Dodge. Die. Try again.',
          'es': 'Esquiva. Muere. Inténtalo otra vez.'}

capi = Image.open(sys.argv[1]).convert('RGBA')
capi = capi.crop(capi.getbbox())
capi = capi.resize((int(capi.width * 420 / capi.height), 420), Image.LANCZOS)

for lingua, frase in FRASES.items():
    img = gradiente(1024, 500).convert('RGBA')
    d = ImageDraw.Draw(img, 'RGBA')
    for x, y, e, a, dx, dy in ((60, 90, 3.2, .3, 1, .2), (560, 410, 2.6, 1.1, -1, -.1),
                               (960, 70, 3.0, .7, -1, .3), (930, 430, 2.4, .2, -1, -.2)):
        n = (dx * dx + dy * dy) ** .5
        rastro(d, x, y, e, dx / n, dy / n)
        espinho(d, x, y, e, a)
    img.alpha_composite(capi, (60, 500 - 420 - 30))
    f1 = fonte(118, 700)
    f2 = fonte(40, 500)
    cx = 690
    d.text((cx, 205), 'CapiHard', font=f1, fill=LARANJA, anchor='ms')
    while d.textlength(frase, font=f2) > 560:
        f2 = fonte(f2.size - 2, 500)
    d.text((cx, 270), frase, font=f2, fill=TINTA, anchor='ms')
    img.convert('RGB').save(RAIZ / 'art' / 'loja' / f'banner_{lingua}.png')
print('ok')
