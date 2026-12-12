import 'dart:convert';
import 'dart:io';

import 'package:capihard/core/fases.dart';
import 'package:capihard/core/progresso.dart';
import 'package:capihard/jogo/jogo.dart';
import 'package:capihard/l10n/idioma.dart';
import 'package:capihard/servicos/anuncios.dart';
import 'package:capihard/servicos/loja.dart';
import 'package:capihard/servicos/musica/musica.dart';
import 'package:capihard/servicos/musica/tocador.dart';
import 'package:flutter_test/flutter_test.dart';

/// Guarda o que a música mandou tocar.
class TocadorFalso implements Tocador {
  final tocadas = <String>[];
  double ultimoVolume = 0;
  bool parado = false;

  @override
  Future<void> tocar(String arquivo, double volume) async {
    tocadas.add(arquivo);
    parado = false;
  }

  @override
  Future<void> volume(double v) async => ultimoVolume = v;
  @override
  Future<void> pausar() async {}
  @override
  Future<void> retomar() async {}
  @override
  Future<void> parar() async => parado = true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fases = Fases.deJson(File('assets/fases.json').readAsStringSync());

  group('progresso salvo', () {
    test('um campo estragado não apaga as compras nem o resto', () {
      final p = Progresso()
        ..compras.add(IdsCompra.semAnuncios)
        ..laranjas = 42
        ..melhor[3] = 1;
      final j = p.toJson()
        ..['ajudadas'] = ['estragado']
        ..['visuais'] = 7;
      final lido = Progresso.ler(jsonEncode(j));
      expect(lido.semAnuncios, isTrue);
      expect(lido.laranjas, 42);
      expect(lido.melhor[3], 1);
      expect(lido.ajudadas, isEmpty);
    });

    test('a música começa ligada e fica salva', () {
      expect(Progresso().musica, isTrue);
      final p = Progresso()..musica = false;
      expect(Progresso.ler(p.codificar()).musica, isFalse);
    });

    test('um idioma desconhecido não fecha o jogo', () {
      expect(Idioma.porCodigo('en'), Idioma.en);
      expect(Idioma.values, contains(Idioma.porCodigo('fr')));
    });
  });

  test('o Capi Pro vê só "Usar", sem contador de grátis', () {
    final p = Progresso()..compras.add(IdsCompra.pro);
    final jogo = Jogo(
      fases: fases,
      progresso: p,
      anuncios: AnunciosDeTeste(),
      loja: SemLoja.new,
    );
    expect(jogo.rotuloUsarAjuda(), 'Usar');
  });

  test('sem resposta da loja, o preço em reais só aparece em português', () {
    final loja = SemLoja(Progresso(), () async {});
    Lingua.atual.value = Idioma.pt;
    expect(loja.preco(Produto.pro), Produto.pro.precoBase);
    Lingua.atual.value = Idioma.en;
    expect(loja.preco(Produto.pro), isNull);
    Lingua.atual.value = Idioma.pt;
  });

  group('música', () {
    test('menu, partida e de volta ao menu', () async {
      final t = TocadorFalso();
      final m = Musica(ligada: true, tocador: t);
      await m.tocar(Trilha.menu);
      expect(m.tocando, Trilha.menu);
      m.entrarNaPartida(0);
      // Uma fase nova abre por cima da anterior por um instante.
      m.entrarNaPartida(0);
      m.sairDaPartida();
      await Future<void>.delayed(const Duration(milliseconds: 1300));
      expect(m.tocando, Trilha.partida1);
      // O mundo 2 tem a outra faixa.
      m.mundoDaPartida(1);
      await Future<void>.delayed(const Duration(milliseconds: 1300));
      expect(m.tocando, Trilha.partida2);
      m.sairDaPartida();
      await Future<void>.delayed(const Duration(milliseconds: 1300));
      expect(m.tocando, Trilha.menu);
      expect(t.tocadas, [
        Trilha.menu.arquivo,
        Trilha.partida1.arquivo,
        Trilha.partida2.arquivo,
        Trilha.menu.arquivo,
      ]);
      m.dispose();
    });

    test('desligada não toca; ao ligar, toca a faixa da tela', () async {
      final t = TocadorFalso();
      final m = Musica(ligada: false, tocador: t);
      await m.tocar(Trilha.menu);
      expect(t.tocadas, isEmpty);
      await m.ligar(true);
      expect(t.tocadas, [Trilha.menu.arquivo]);
      await m.ligar(false);
      expect(t.parado, isTrue);
      expect(m.tocando, isNull);
      m.dispose();
    });

    test('o lago do menu e da abertura existe nos assets', () {
      expect(File('assets/menu/lago.webp').existsSync(), isTrue);
    });

    test('as faixas existem nos assets', () {
      for (final t in Trilha.values) {
        expect(
          File('assets/${t.arquivo}').existsSync(),
          isTrue,
          reason: t.arquivo,
        );
      }
    });
  });
}
