import 'package:audioplayers/audioplayers.dart';

enum Som { laranja, morte, agua, vitoria, toque, ajuda }

/// Os efeitos sonoros (assets/sons, gerados por tool/sons/gerar.py).
class Sons {
  Sons({this.ligado = true});
  bool ligado;
  final _players = <Som, AudioPlayer>{};

  /// Nos testes do navegador fica mudo (não há caixa de som).
  static bool mudo = false;

  Future<void> tocar(Som s) async {
    if (!ligado || mudo) return;
    try {
      final p = _players[s] ??= AudioPlayer()
        ..setPlayerMode(PlayerMode.lowLatency);
      await p.stop();
      await p.play(
        AssetSource('sons/${s.name}.wav'),
        volume: s == Som.toque ? .4 : .8,
      );
    } catch (_) {
      // Sem som não é motivo para travar o jogo.
    }
  }
}
