import 'dart:io';

import 'package:capihard/core/fases.dart';
import 'package:capihard/core/motor.dart';
import 'package:capihard/core/progresso.dart';
import 'package:capihard/core/regras.dart';
import 'package:capihard/core/visuais.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final fases = Fases.deJson(File('assets/fases.json').readAsStringSync());
  const r = RegrasAnuncio();

  bool pode({
    bool semAnuncios = false,
    int desde = 3,
    int vencidas = 10,
    int minutos = 20,
    int segundosDesdeAnuncio = 9999,
    int mortes = 2,
  }) => r.podeIntervalo(
    semAnuncios: semAnuncios,
    vencidasDesdeAnuncio: desde,
    fasesVencidas: vencidas,
    tempoDeJogo: Duration(minutes: minutos),
    desdeUltimoAnuncio: Duration(seconds: segundosDesdeAnuncio),
    mortesNaFase: mortes,
  );

  group('intervalo', () {
    test('a cada 3 fases vencidas', () {
      expect(pode(desde: 2), isFalse);
      expect(pode(desde: 3), isTrue);
    });
    test('carência: 5 fases e 10 minutos', () {
      expect(pode(vencidas: 4), isFalse);
      expect(pode(minutos: 9), isFalse);
      expect(pode(vencidas: 5, minutos: 10), isTrue);
    });
    test('no mínimo 150 s entre anúncios', () {
      expect(pode(segundosDesdeAnuncio: 149), isFalse);
      expect(pode(segundosDesdeAnuncio: 150), isTrue);
    });
    test('depois de fase sofrida (30+ mortes) fica para depois', () {
      expect(pode(mortes: 29), isTrue);
      expect(pode(mortes: 30), isFalse);
    });
    test(
      'quem comprou "Sem anúncios" não vê',
      () => expect(pode(semAnuncios: true), isFalse),
    );
    test('o recompensado zera a contagem', () {
      final p = Progresso()..desdeAnuncio = 5;
      p.anuncioVisto(DateTime(2026, 12, 10, 12));
      expect(p.desdeAnuncio, 0);
      expect(
        p.ultimoAnuncio,
        DateTime(2026, 12, 10, 12).millisecondsSinceEpoch,
      );
    });
  });

  group('escada de ajuda', () {
    final f = fases.fases.firstWhere((f) => f.boia != null && !f.chefe);
    test('liberada por 8, 15, 25 e 40 mortes', () {
      final p = Partida(f);
      expect(mostrarBotaoAjuda(p), isFalse);
      final liberadas = <int, Ajuda>{};
      for (var i = 1; i <= 40; i++) {
        p.morrer();
        final a = ajudaLiberadaAgora(p);
        if (a != null) liberadas[i] = a;
      }
      expect(liberadas, {
        8: Ajuda.fantasma,
        15: Ajuda.boia,
        25: Ajuda.lentidao,
        40: Ajuda.pular,
      });
      expect(mostrarBotaoAjuda(p), isTrue);
    });
    test('o chefe não pode ser pulado', () {
      final p = Partida(fases.fases[19]);
      for (var i = 0; i < 40; i++) {
        p.morrer();
      }
      expect(estadoAjuda(Ajuda.pular, p), EstadoAjuda.chefe);
    });
    test('fase sem boia mostra a boia como indisponível', () {
      final sem = fases.fases.firstWhere((f) => f.boia == null);
      expect(estadoAjuda(Ajuda.boia, Partida(sem)), EstadoAjuda.indisponivel);
    });
    test('ajuda ligada aparece como ativa', () {
      final p = Partida(f);
      for (var i = 0; i < 15; i++) {
        p.morrer();
      }
      p.ligarBoia();
      expect(estadoAjuda(Ajuda.boia, p), EstadoAjuda.ativa);
    });
  });

  group('progresso', () {
    test('vencer com ajuda não dá melhor marca nem laranja dourada', () {
      final p = Progresso()
        ..venceu(0, mortesNaFase: 0, comAjuda: true, laranjasPegas: 2);
      expect(p.vencida(0), isTrue);
      expect(p.melhor.containsKey(0), isFalse);
      expect(p.totalDouradas, 0);
      expect(p.laranjas, 2);
      expect(p.desdeAnuncio, 1);
      p.venceu(0, mortesNaFase: 0, comAjuda: false, laranjasPegas: 2);
      expect(p.melhor[0], 0);
      expect(p.ajudadas, isEmpty);
    });
    test('a fase seguinte abre ao vencer ou pular', () {
      final p = Progresso();
      expect(p.aberta(1), isFalse);
      p.puladas.add(0);
      expect(p.aberta(1), isTrue);
      expect(p.proxima(200), 1);
    });
    test('"Sem anúncios" tem 3 ajudas grátis por dia', () {
      final p = Progresso();
      expect(p.gratisRestantes('2026-12-10', 3), 0);
      p.compras.add(IdsCompra.semAnuncios);
      expect(p.gratisRestantes('2026-12-10', 3), 3);
      p.gratisUsadas = 3;
      expect(p.gratisRestantes('2026-12-10', 3), 0);
      expect(p.gratisRestantes('2026-12-11', 3), 3);
    });
    test('visuais: com laranjas ou do Pro', () {
      final p = Progresso()..laranjas = 120;
      expect(p.comprarVisual(Visual.oculos), isFalse);
      expect(p.comprarVisual(Visual.chapeu), isTrue);
      expect(p.laranjas, 20);
      expect(p.temVisual(Visual.dourada), isFalse);
      p.compras.add(IdsCompra.pro);
      expect(p.temVisual(Visual.dourada), isTrue);
      expect(p.semAnuncios, isTrue);
    });
    test('salvar e ler devolve o mesmo progresso', () {
      final p = Progresso()
        ..melhor[3] = 2
        ..ajudadas.add(4)
        ..puladas.add(5)
        ..laranjas = 77
        ..compras.add(IdsCompra.pro)
        ..controle = Controle.arrasto
        ..idioma = 'es'
        ..introVista = true;
      final q = Progresso.ler(p.codificar());
      expect(q.toJson(), p.toJson());
      expect(Progresso.ler('{estragado').toJson(), Progresso().toJson());
    });
    test('apagar o jogo mantém as compras', () {
      final p = Progresso()
        ..melhor[0] = 1
        ..laranjas = 9
        ..compras.add(IdsCompra.semAnuncios);
      p.apagarJogo();
      expect(p.melhor, isEmpty);
      expect(p.laranjas, 0);
      expect(p.semAnuncios, isTrue);
    });
  });
}
