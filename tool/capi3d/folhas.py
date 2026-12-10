"""Monta as folhas de sprites da Capi 3D para o jogo.

Uso:
  python tool/capi3d/folhas.py <pasta dos renders>

Lê <pasta>/<visual>/<animação>_<vista>/NNNN.png (do renderizar.py), recorta
todos pela mesma caixa (a Capi não "pula" de lugar entre animações) e grava
assets/capi3d/<visual>/<animação>_<vista>.webp, uma tira horizontal de
quadros quadrados, e assets/capi3d/capi3d.json com o tamanho do quadro, o
número de quadros e onde fica o meio do corpo.
"""
import json
import pathlib
import sys

from PIL import Image

RAIZ = pathlib.Path(__file__).resolve().parents[2]
ORIGEM = pathlib.Path(sys.argv[1])
SAIDA = RAIZ / 'assets/capi3d'
CEL = 96
FPS = {'corre': 30, 'parado': 7.5, 'triste': 5, 'comemora': 15}

quadros = {}
for pasta in sorted(ORIGEM.glob('*/*_*')):
    quadros[(pasta.parent.name, pasta.name)] = [
        Image.open(f).convert('RGBA') for f in sorted(pasta.glob('*.png'))]
caixa = None
for fs in quadros.values():
    for f in fs:
        b = f.getbbox()
        caixa = b if caixa is None else (min(caixa[0], b[0]), min(caixa[1], b[1]),
                                         max(caixa[2], b[2]), max(caixa[3], b[3]))
w, h = caixa[2] - caixa[0], caixa[3] - caixa[1]
lado = max(w, h)
ox, oy = (lado - w) // 2, lado - h
# Meio do corpo: centro da Capi parada de frente, no visual clássico.
b = quadros[('classica', 'parado_baixo')][0].getbbox()
centro = ((b[0] + b[2]) / 2 - caixa[0] + ox) / lado, ((b[1] + b[3]) / 2 - caixa[1] + oy) / lado
info = {'cel': CEL, 'centro': [round(centro[0], 4), round(centro[1], 4)],
        'corpo': round(max(b[2] - b[0], b[3] - b[1]) / lado, 4), 'anims': {}}
total = 0
for (visual, nome), fs in quadros.items():
    tira = Image.new('RGBA', (CEL * len(fs), CEL), (0, 0, 0, 0))
    for i, f in enumerate(fs):
        q = Image.new('RGBA', (lado, lado), (0, 0, 0, 0))
        q.alpha_composite(f.crop(caixa), (ox, oy))
        tira.alpha_composite(q.resize((CEL, CEL), Image.LANCZOS), (i * CEL, 0))
    destino = SAIDA / visual / f'{nome}.webp'
    destino.parent.mkdir(parents=True, exist_ok=True)
    tira.save(destino, quality=86, method=6)
    total += destino.stat().st_size
    info['anims'][nome] = {'n': len(fs), 'fps': FPS[nome.split('_')[0]]}
(SAIDA / 'capi3d.json').write_text(json.dumps(info, indent=1), encoding='utf8')
print(len(quadros), 'folhas,', total // 1024, 'KB; centro', info['centro'], 'corpo', info['corpo'])
