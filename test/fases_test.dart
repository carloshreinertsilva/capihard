import 'dart:io';
import 'dart:math' as math;

import 'package:capihard/core/fases.dart';
import 'package:capihard/core/motor.dart';
import 'package:flutter_test/flutter_test.dart';

/// Segue a Capi-fantasma com o joystick, como um jogador obediente faria.
/// Devolve a partida no fim (vencida ou não).
Partida seguirFantasma(Fase f) {
  final p = Partida(f)..ligarFantasma();
  const dt = 1 / 60;
  final limite = f.fantasma.length * Partida.passoFantasma + 15;
  while (!p.vencida && p.t < limite && p.mortes == 0) {
    final g = p.posFantasma!;
    final dx = g.$1 - p.x, dy = g.$2 - p.y, d = math.sqrt(dx * dx + dy * dy);
    final passo = kVelocidade * dt;
    final m = d < passo ? d / passo : 1.0;
    p.passo(dt, jx: d > .01 ? dx / d * m : 0, jy: d > .01 ? dy / d * m : 0);
  }
  return p;
}

void main() {
  final fases = Fases.deJson(File('assets/fases.json').readAsStringSync());

  test('200 fases: 10 mundos de 20, a 20ª é o chefe', () {
    expect(fases.total, 200);
    expect(fases.mundos, hasLength(10));
    expect(fases.porMundo, 20);
    for (final f in fases.fases) {
      expect(f.chefe, f.numero == 19, reason: f.nome);
      expect(f.mapa, hasLength(kLinhas));
      expect(f.mapa.every((r) => r.length == kColunas), isTrue);
      expect(f.mapa.join().contains('S'), isTrue);
      expect(f.mapa.join().contains('E'), isTrue);
      expect(f.nome, isNotEmpty);
      expect(f.dica, isNotEmpty);
    }
  });

  test('toda fase tem o caminho da Capi-fantasma', () {
    for (final f in fases.fases) {
      expect(f.fantasma, isNotEmpty, reason: '${f.mundo + 1}-${f.numero + 1}');
    }
  });

  test('seguindo a Capi-fantasma, toda fase é vencida sem morrer', () {
    final falhas = <String>[];
    for (final f in fases.fases) {
      final p = seguirFantasma(f);
      if (!p.vencida || p.mortes > 0) {
        falhas.add(
          '${f.mundo + 1}-${f.numero + 1} ${f.nome}: ${p.mortes} mortes, t=${p.t.toStringAsFixed(1)}',
        );
      }
    }
    expect(falhas, isEmpty);
  });

  test('nenhum espinho encosta na água (começo, fim e pontos salvos)', () {
    final ruins = <String>[];
    for (final f in fases.fases) {
      for (final h in f.perigos.where((h) => h is! Jacare)) {
        for (var t = 0.0; t < 40; t += .05) {
          final (x, y) = h.pos(t);
          for (var r = 0; r < kLinhas; r++) {
            for (var c = 0; c < kColunas; c++) {
              if (!'SEC'.contains(f.mapa[r][c])) continue;
              final qx = x.clamp(c * kCasa, c * kCasa + kCasa),
                  qy = y.clamp(r * kCasa, r * kCasa + kCasa);
              if ((x - qx) * (x - qx) + (y - qy) * (y - qy) <
                  (h.raio + 2) * (h.raio + 2)) {
                ruins.add('${f.mundo + 1}-${f.numero + 1}');
              }
            }
          }
        }
      }
      for (final s in f.brotos) {
        if ('SEC'.contains(f.mapa[s.r][s.c])) {
          ruins.add('${f.mundo + 1}-${f.numero + 1} broto');
        }
      }
    }
    expect(ruins.toSet(), isEmpty);
  });

  test('a boia fica num lugar onde nenhum espinho passa', () {
    var comBoia = 0;
    for (final f in fases.fases) {
      final b = f.boia;
      if (b == null) continue;
      comBoia++;
      expect('.o'.contains(f.em(b.$1, b.$2)), isTrue, reason: f.nome);
      for (final h in f.perigos.where((h) => h is! Jacare)) {
        for (var t = 0.0; t < 60; t += .05) {
          final (x, y) = h.pos(t);
          final d = math.sqrt(math.pow(x - b.$1, 2) + math.pow(y - b.$2, 2));
          expect(d, greaterThan(h.raio + 7), reason: '${f.nome} t=$t');
        }
      }
    }
    expect(comBoia, greaterThanOrEqualTo(170));
  });

  group('partida', () {
    test('morrer volta ao ponto salvo e devolve as laranjas não guardadas', () {
      final f = fases.fases.firstWhere(
        (f) => f.mapa.join().contains('C') && f.mapa.join().contains('o'),
      );
      final p = Partida(f);
      final (ax, ay) = p.pontosAgua.first;
      p.x = ax;
      p.y = ay;
      p.passo(.01);
      expect(p.salvo, 0);
      p.laranjas.first.pega = true;
      p.morrer();
      expect(p.mortes, 1);
      for (var i = 0; i < 30; i++) {
        p.passo(1 / 60);
      }
      expect((p.x, p.y), (ax, ay));
      expect(p.laranjas.first.pega, isFalse);
    });

    test('a Capi-fantasma dura 3 mortes e volta tudo ao começo', () {
      final p = Partida(fases.fases[30]);
      p.x += 0;
      p.ligarFantasma();
      expect(p.ajudada, isTrue);
      expect(p.t, 0);
      p.morrer();
      p.morrer();
      expect(p.fantasma, 1);
      expect(p.morrer(), contains(Acontecimento.fantasmaFoiEmbora));
    });

    test('a lentidão deixa o tempo dos espinhos a 75%', () {
      final p = Partida(fases.fases[40])..ligarLentidao();
      p.passo(.1);
      expect(p.t, closeTo(.075, 1e-9));
    });

    test('a boia salva o ponto', () {
      final f = fases.fases.firstWhere((f) => f.boia != null);
      final p = Partida(f)..ligarBoia();
      p.x = f.boia!.$1;
      p.y = f.boia!.$2;
      expect(p.passo(.01), contains(Acontecimento.salvouNaBoia));
      expect(p.pontoSalvo, f.boia);
    });

    test('só vence no fim com todas as laranjas', () {
      final f = fases.fases.firstWhere((f) => f.mapa.join().contains('o'));
      final p = Partida(f);
      final e = f.mapa.indexWhere((r) => r.contains('E'));
      p.x = centro(f.mapa[e].indexOf('E'));
      p.y = centro(e);
      p.passo(.01);
      expect(p.vencida, isFalse);
      for (final l in p.laranjas) {
        l.pega = true;
      }
      expect(p.passo(.01), contains(Acontecimento.venceu));
    });
  });
}
