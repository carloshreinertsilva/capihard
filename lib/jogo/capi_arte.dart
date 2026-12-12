import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../core/motor.dart';
import '../core/visuais.dart';

/// A cara da Capi em cada momento.
enum Humor {
  /// Jogando: preocupada.
  jogo,

  /// Já morreu muito nesta fase (8 ou mais): triste quando para.
  morte,

  /// Venceu a fase: comemora.
  vitoria,

  /// Menus, introdução e retratos.
  menu,
}

/// A Capi pintada de corpo inteiro, feliz, para os menus (assets/capi/, feita
/// por tool/capi/gerar.py a partir das pinturas do CapiBlocks), com o
/// acessório do visual já encaixado.
abstract final class CapiArte {
  static final _imagens = <Visual, ui.Image>{};

  static ui.Image? imagem(Visual v) => _imagens[v];

  /// O lago do menu, pintado em 3D como a Capi (assets/menu/lago.webp).
  static ui.Image? lago;

  /// Altura do desenho em pixels lógicos, na escala 1.
  static const altura = 52.0;

  static Future<void> carregar() async {
    await Future.wait([
      _imagem('assets/menu/lago.webp').then((i) => lago = i),
      for (final v in Visual.values)
        _imagem('assets/capi/menu_${v.name}.webp').then((i) {
          if (i != null) _imagens[v] = i;
        }),
    ]);
  }
}

/// A Capi 3D vista de cima, dentro da fase (assets/capi3d/, renderizada por
/// tool/capi3d/): uma folha por animação e vista, para cada visual.
abstract final class Capi3D {
  static Map<String, Object?>? _info;
  static final _folhas = <String, ui.Image>{};
  static final _pedidos = <Visual, Future<void>>{};

  /// As animações correm no relógio de verdade (a comemoração continua
  /// depois que o tempo da fase para).
  static final _relogio = Stopwatch()..start();

  /// Lado do quadro em pixels lógicos, na escala 1.
  static double lado = 56;

  /// Lê a descrição das folhas e as folhas do [visual] (as dos outros
  /// visuais vêm depois, sem segurar a abertura do jogo).
  static Future<void> carregar(Visual visual) async {
    try {
      _info = jsonDecode(
        await rootBundle.loadString('assets/capi3d/capi3d.json'),
      ) as Map<String, Object?>;
    } catch (_) {
      return; // sem as folhas (testes de unidade): vale o desenho em código
    }
    // O corpo da Capi parada ocupa ~34 px lógicos, como o desenho antigo.
    lado = 34 / (_info!['corpo'] as num);
    await preparar(visual);
    for (final v in Visual.values) {
      preparar(v);
    }
  }

  static Future<void> preparar(Visual v) {
    if (_info == null) return Future.value();
    return _pedidos[v] ??= Future.wait([
      for (final nome in (_info!['anims'] as Map).keys)
        _imagem('assets/capi3d/${v.name}/$nome.webp').then((i) {
          if (i != null) _folhas['${v.name}/$nome'] = i;
        }),
    ]);
  }

  static Offset get centro {
    final c = _info!['centro'] as List;
    return Offset((c[0] as num).toDouble(), (c[1] as num).toDouble());
  }

  /// O quadro da animação: a folha e o retângulo dentro dela; nulo se a
  /// folha ainda não carregou.
  static (ui.Image, Rect)? quadro(
    Visual v,
    Humor humor,
    Rumo rumo,
    bool andando,
  ) {
    if (_info == null) return null;
    final nome = humor == Humor.vitoria
        ? 'comemora_baixo'
        : andando
        ? 'corre_${rumo.name}'
        : '${humor == Humor.morte ? 'triste' : 'parado'}_${rumo.name}';
    final img = _folhas['${v.name}/$nome'];
    final a = (_info!['anims'] as Map)[nome] as Map?;
    if (img == null || a == null) return null;
    final n = a['n'] as int, fps = (a['fps'] as num).toDouble();
    final cel = (_info!['cel'] as num).toDouble();
    final i = (_relogio.elapsedMicroseconds / 1e6 * fps).floor() % n;
    return (img, Rect.fromLTWH(i * cel, 0, cel, cel));
  }
}

Future<ui.Image?> _imagem(String caminho) async {
  try {
    final dados = await rootBundle.load(caminho);
    final codec = await ui.instantiateImageCodec(dados.buffer.asUint8List());
    return (await codec.getNextFrame()).image;
  } catch (_) {
    return null;
  }
}
