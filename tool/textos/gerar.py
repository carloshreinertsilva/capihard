"""Gera lib/l10n/textos/geral.dart a partir de tool/textos/geral.tsv
(português<TAB>inglês<TAB>espanhol). Uso: python tool/textos/gerar.py"""
import os
aqui = os.path.dirname(__file__)
linhas = [l.rstrip('\n').split('\t') for l in open(os.path.join(aqui, 'geral.tsv'), encoding='utf8') if l.strip()]
def q(s): return "'" + s.replace('\\', '\\\\').replace("'", "\\'").replace('$', '\\$') + "'"
out = ['// Gerado por tool/textos/gerar.py a partir de tool/textos/geral.tsv: edite lá.', '// ignore_for_file: lines_longer_than_80_chars', '']
for i, nome in [(1, 'enGeral'), (2, 'esGeral')]:
    out.append(f'const Map<String, String> {nome} = {{')
    for l in linhas:
        assert len(l) == 3, l
        out.append(f'  {q(l[0])}: {q(l[i])},')
    out.append('};\n')
open(os.path.join(aqui, '..', '..', 'lib', 'l10n', 'textos', 'geral.dart'), 'w', encoding='utf8').write('\n'.join(out))
print(len(linhas), 'textos')
