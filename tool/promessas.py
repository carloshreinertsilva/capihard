"""Gera docs/loja/promessas.md (a tabela ficha ↔ tela ↔ teste) a partir de
docs/loja/promessas.json. Rode depois de mudar a ficha das lojas."""
import json, pathlib

raiz = pathlib.Path(__file__).resolve().parent.parent
P = json.loads((raiz / 'docs/loja/promessas.json').read_text(encoding='utf8'))
linhas = [
    '# O que a ficha promete, onde está e qual teste prova',
    '',
    'Gerado por `python tool/promessas.py` a partir de `promessas.json`.',
    'O teste `test/ficha_test.dart` falha se a ficha prometer algo fora desta lista',
    'ou se um teste citado não existir.',
    '',
    '| Promessa (pt) | Tela | Testes |',
    '|---|---|---|',
]
for p in P:
    testes = '<br>'.join(f'`{t}`' for t in p['testes'])
    linhas.append(f"| {p['pt']} | {p['tela']} | {testes} |")
(raiz / 'docs/loja/promessas.md').write_text('\n'.join(linhas) + '\n', encoding='utf8')
print(len(P), 'promessas')
