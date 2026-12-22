import 'dart:io';

import 'package:capihard/core/mais_jogos.dart';
import 'package:capihard/core/progresso.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Progresso jogador({int vencidas = 5}) {
    final p = Progresso()..primeiroDia = '2026-12-13';
    for (var k = 0; k < vencidas; k++) {
      p.melhor[k] = 1;
    }
    return p;
  }

  JogoCapi? em(Progresso p, String hoje, {bool iphone = false}) =>
      RegrasConvite.escolher(p, hoje, iphone: iphone);

  test('só a partir do segundo dia e de 5 fases vencidas', () {
    expect(em(jogador(), '2026-12-13'), isNull);
    expect(em(jogador(vencidas: 4), '2026-12-14'), isNull);
    expect(em(jogador(), '2026-12-14'), JogoCapi.capiblocks);
    expect(em(jogador()..primeiroDia = '', '2026-12-14'), isNull);
  });

  test('uma vez por dia, em rodízio', () {
    final p = jogador()
      ..conviteDia = '2026-12-14'
      ..conviteUltimo = 'capiblocks';
    expect(em(p, '2026-12-14'), isNull);
    expect(em(p, '2026-12-15'), JogoCapi.capifind);
    p.conviteUltimo = 'capiwisp';
    expect(em(p, '2026-12-15'), JogoCapi.capiblocks);
  });

  test('"Agora não" descansa 7 dias, também na virada do ano', () {
    final p = jogador()..conviteNao = '2026-12-28';
    expect(em(p, '2027-01-03'), isNull);
    expect(em(p, '2027-01-04'), isNotNull);
  });

  test('o jogo já tocado sai do rodízio', () {
    final p = jogador()..jogosTocados.add('capiblocks');
    expect(em(p, '2026-12-14'), JogoCapi.capifind);
    p.jogosTocados.addAll(['capifind', 'capiwisp']);
    expect(em(p, '2026-12-14'), isNull);
  });

  test('quem pagou para tirar os anúncios não vê o convite', () {
    for (final c in [IdsCompra.semAnuncios, IdsCompra.pro]) {
      expect(em(jogador()..compras.add(c), '2026-12-14'), isNull);
    }
  });

  test('no iPhone nenhum jogo leva à Play Store', () {
    expect(
      JogoCapi.naLoja(iphone: true).map((j) => '${j.link(iphone: true)}'),
      [
        'https://apps.apple.com/app/id6845125037',
        'https://apps.apple.com/app/id6844103334',
      ],
    );
    expect(em(jogador(), '2026-12-14', iphone: true), JogoCapi.capifind);
  });

  test('o link da Play leva o pacote e a origem', () {
    expect(
      '${JogoCapi.capifind.link(iphone: false)}',
      'https://play.google.com/store/apps/details?id=com.capifind.app'
          '&referrer=utm_source%3Dcapihard%26utm_medium%3Dapp'
          '%26utm_campaign%3Dmais_jogos',
    );
  });

  test('o estado do convite fica salvo e os ícones existem', () {
    final p = jogador()
      ..conviteDia = 'a'
      ..conviteNao = 'b'
      ..conviteUltimo = 'c'
      ..jogosTocados.add('capifind');
    final q = Progresso.ler(p.codificar());
    expect(
      [q.primeiroDia, q.conviteDia, q.conviteNao, q.conviteUltimo],
      ['2026-12-13', 'a', 'b', 'c'],
    );
    expect(q.jogosTocados, {'capifind'});
    for (final j in JogoCapi.values) {
      expect(File(j.icone).existsSync(), isTrue, reason: j.name);
    }
  });
}
