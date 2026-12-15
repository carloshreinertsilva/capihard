import 'dart:io';

import 'package:capihard/core/fases.dart';
import 'package:capihard/core/progresso.dart';
import 'package:capihard/jogo/jogo.dart';
import 'package:capihard/servicos/anuncios.dart';
import 'package:capihard/servicos/armazem.dart';
import 'package:capihard/servicos/loja.dart';
import 'package:capihard/servicos/musica/musica.dart';
import 'package:capihard/servicos/musica/tocador.dart';
import 'package:capihard/telas/tela_partida.dart';
import 'package:capihard/testes/ponte.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Guarda o que a música mandou tocar.
class _Tocador implements Tocador {
  final tocadas = <String>[];
  int retomadas = 0;

  @override
  Future<void> tocar(String arquivo, double volume) async =>
      tocadas.add(arquivo);
  @override
  Future<void> volume(double v) async {}
  @override
  Future<void> pausar() async {}
  @override
  Future<void> retomar() async => retomadas++;
  @override
  Future<void> parar() async {}
}

/// Correções da revisão de erros e travamentos (15/12).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fases = Fases.deJson(File('assets/fases.json').readAsStringSync());
  final ponte = PonteDeTestes.instancia;

  Future<Jogo> abrirPartida(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final armazem = await Armazem.abrir();
    final jogo = Jogo(
      fases: fases,
      progresso: Progresso()
        ..som = false
        ..musica = false,
      anuncios: AnunciosDeTeste(),
      loja: SemLoja.new,
      armazem: armazem,
    );
    await tester.pumpWidget(
      MaterialApp(home: TelaPartida(jogo: jogo, indice: 0)),
    );
    await tester.pump(const Duration(milliseconds: 50));
    return jogo;
  }

  String camada() => ponte.estadoExtra!()['camada']! as String;

  group('partida: o que não se perde', () {
    testWidgets('as mortes ficam gravadas ao sair da fase sem vencer', (
      tester,
    ) async {
      await abrirPartida(tester);
      ponte.comandos['morrer']!(3);
      await tester.pump();
      // Pausa → Início: a tela da partida sai sem passar por "salvar".
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      final salvo = (await Armazem.abrir()).ler();
      expect(salvo.mortes, 3);
    });

    testWidgets('as mortes ficam gravadas quando o jogo vai para o fundo', (
      tester,
    ) async {
      await abrirPartida(tester);
      ponte.comandos['morrer']!(2);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect((await Armazem.abrir()).ler().mortes, 2);
      // E a partida espera pausada.
      expect(camada(), 'pausa');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(const SizedBox());
    });
  });

  test('só a ida para o segundo plano pausa a partida, não a volta', () {
    const ida = [
      AppLifecycleState.resumed,
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ];
    for (var i = 1; i < ida.length; i++) {
      expect(saindoDaTela(ida[i - 1], ida[i]), isTrue, reason: '${ida[i]}');
      // A volta: o anúncio fechou, a fase seguinte já começou, e o sistema
      // ainda avisa os estados do meio.
      expect(
        saindoDaTela(ida[i], ida[i - 1]),
        isFalse,
        reason: 'volta para ${ida[i - 1]}',
      );
    }
    expect(
      saindoDaTela(AppLifecycleState.resumed, AppLifecycleState.paused),
      isTrue,
    );
  });

  testWidgets('a faixa pedida com o jogo fora da tela toca na volta', (
    tester,
  ) async {
    final t = _Tocador();
    final m = Musica(ligada: true, tocador: t);
    await tester.runAsync(() => m.tocar(Trilha.menu));
    expect(m.tocando, Trilha.menu);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    // A fase do mundo 1 começa com o anúncio ainda fechando.
    m.entrarNaPartida(0);
    await tester.pump();
    expect(m.tocando, Trilha.menu);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 2));
    expect(m.tocando, Trilha.partida1);
    expect(t.tocadas.last, Trilha.partida1.arquivo);
    m.dispose();
  });
}
