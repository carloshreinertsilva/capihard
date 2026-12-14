import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A ficha das lojas só promete o que existe: cada item da descrição está
/// em docs/loja/promessas.json, com a tela onde aparece e os testes que
/// provam que funciona (lição das rejeições da Apple no CapiBlocks).
void main() {
  final promessas = (jsonDecode(
    File('docs/loja/promessas.json').readAsStringSync(),
  ) as List).cast<Map<String, dynamic>>();

  for (final l in ['pt', 'en', 'es']) {
    test(
      'ficha $l: cada item é uma promessa com teste, e nenhuma fica de fora',
      () {
        final ficha = File('distribution/ficha/$l.txt').readAsStringSync();
        final itens = [
          for (final linha in LineSplitter.split(ficha))
            if (linha.startsWith('• ')) linha.substring(2),
        ];
        final textos = {for (final p in promessas) p[l] as String};
        expect(
          [
            for (final i in itens)
              if (!textos.contains(i)) i,
          ],
          isEmpty,
          reason: 'item da ficha sem promessa',
        );
        expect(
          [
            for (final t in textos)
              if (!itens.contains(t)) t,
          ],
          isEmpty,
          reason: 'promessa fora da ficha',
        );
        expect(ficha.toLowerCase(), isNot(contains('hardest')));
        expect(ficha.toLowerCase(), isNot(contains('mais difícil do mundo')));
        expect(ficha.toLowerCase(), isNot(contains('más difícil del mundo')));
      },
    );
  }

  test('nenhum texto do jogo cita outra plataforma (regra 2.3.10)', () {
    for (final f in [
      'tool/textos/geral.tsv',
      'lib/l10n/textos/fases.dart',
      'web/privacidade/index.html',
      'distribution/ficha/pt.txt',
      'distribution/ficha/en.txt',
      'distribution/ficha/es.txt',
    ]) {
      final texto = File(f).readAsStringSync().toLowerCase();
      expect(texto, isNot(contains('android')), reason: f);
      expect(texto, isNot(contains('google play')), reason: f);
    }
  });

  test('cada promessa aponta para testes que existem', () {
    final faltam = <String>[];
    for (final p in promessas) {
      expect((p['testes'] as List), isNotEmpty, reason: p['id'] as String);
      for (final t in (p['testes'] as List).cast<String>()) {
        final i = t.indexOf(': ');
        final arquivo = File(t.substring(0, i)), nome = t.substring(i + 2);
        if (!arquivo.existsSync() ||
            !arquivo.readAsStringSync().contains(nome.replaceAll(r'\"', '"'))) {
          faltam.add(t);
        }
      }
    }
    expect(faltam, isEmpty);
  });
}
