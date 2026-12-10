import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../core/visuais.dart';

/// A cara da Capi em cada momento.
enum Humor {
  /// Jogando: preocupada, com uma gotinha de suor.
  jogo,

  /// Já morreu muito nesta fase (8 ou mais).
  morte,

  /// Venceu a fase.
  vitoria,

  /// Menus, introdução e retratos.
  menu,
}

/// O busto pintado da Capi (assets/capi/, feito por tool/capi/gerar.py a
/// partir das pinturas do CapiBlocks): uma imagem por humor e visual, com o
/// acessório já encaixado. Carregado por main() antes de abrir o jogo; nos
/// testes de unidade fica desligado e vale o desenho em código.
abstract final class CapiArte {
  static final _imagens = <String, ui.Image>{};

  static String _nome(Humor h, Visual v) => '${h.name}_${v.name}';

  static ui.Image? imagem(Humor h, Visual v) => _imagens[_nome(h, v)];

  /// Onde ficam os olhos na imagem (frações do lado): a Capi é desenhada
  /// com esse ponto no centro dela.
  static const centro = Offset(.5, .6);

  /// Lado da imagem em pixels lógicos, na escala 1.
  static const lado = 38.0;

  static Future<void> carregar() async {
    await Future.wait([
      for (final h in Humor.values)
        for (final v in Visual.values) _carregar(h, v),
    ]);
  }

  static Future<void> _carregar(Humor h, Visual v) async {
    try {
      final dados = await rootBundle.load('assets/capi/${_nome(h, v)}.webp');
      final codec = await ui.instantiateImageCodec(dados.buffer.asUint8List());
      _imagens[_nome(h, v)] = (await codec.getNextFrame()).image;
    } catch (_) {
      // Sem a imagem, vale o desenho em código.
    }
  }
}
