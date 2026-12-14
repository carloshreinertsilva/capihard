import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/idioma.dart';
import 'admob_stub.dart' if (dart.library.io) 'admob.dart' as impl;

/// Os anúncios do jogo: o de intervalo (entre fases, quando as regras
/// deixam) e o recompensado (a ajuda, sempre escolha do jogador). Nunca há
/// banner nem anúncio durante a partida.
abstract class ServicoAnuncios {
  /// Pede o consentimento onde a lei exige e começa a carregar os vídeos.
  Future<void> iniciar() async {}

  /// Há anúncios de verdade neste aparelho. Sem eles (a versão web), as
  /// ajudas saem de graça e não há intervalo.
  bool get temAnuncios;

  /// O jogador pode rever a escolha de privacidade dos anúncios (Europa).
  bool get privacidadeNecessaria => false;
  Future<void> mostrarPrivacidade() async {}

  /// Mostra o anúncio de intervalo. Verdadeiro se passou um.
  Future<bool> intervalo(BuildContext context);

  /// O último recompensado não abriu por falta de vídeo (não foi o jogador
  /// que desistiu).
  bool faltouVideo = false;

  /// Mostra o recompensado. Verdadeiro se o jogador ganhou a recompensa.
  Future<bool> recompensado(BuildContext context, String rotulo);

  /// AdMob no Android e no iPhone; nulo em outros lugares.
  static ServicoAnuncios? admob() => impl.criarAdMob();
}

/// A versão web: sem anúncios; as ajudas saem de graça.
class SemAnunciosWeb extends ServicoAnuncios {
  @override
  bool get temAnuncios => false;
  @override
  Future<bool> intervalo(BuildContext context) async => false;
  @override
  Future<bool> recompensado(BuildContext context, String rotulo) async => true;
}

/// Testes do navegador: um anúncio de mentira, com contagem, no lugar do
/// AdMob. Mostra a mesma sequência que o jogador veria.
class AnunciosDeTeste extends ServicoAnuncios {
  AnunciosDeTeste({this.segundos = 2});
  final int segundos;
  int intervalos = 0, recompensados = 0;

  /// Finge que o AdMob não tem vídeo para mostrar.
  bool semVideo = false;

  @override
  bool get temAnuncios => true;

  @override
  Future<bool> intervalo(BuildContext context) async {
    final ok = await _mostrar(context, null);
    if (ok) intervalos++;
    return ok;
  }

  @override
  Future<bool> recompensado(BuildContext context, String rotulo) async {
    faltouVideo = semVideo;
    if (semVideo) return false;
    final ok = await _mostrar(context, rotulo);
    if (ok) recompensados++;
    return ok;
  }

  Future<bool> _mostrar(BuildContext context, String? rotulo) async =>
      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _AnuncioDeTeste(rotulo: rotulo, segundos: segundos),
      ) ??
      false;
}

class _AnuncioDeTeste extends StatefulWidget {
  const _AnuncioDeTeste({required this.rotulo, required this.segundos});
  final String? rotulo;
  final int segundos;
  @override
  State<_AnuncioDeTeste> createState() => _AnuncioDeTesteState();
}

class _AnuncioDeTesteState extends State<_AnuncioDeTeste> {
  late int _faltam = widget.segundos;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _faltam--);
      if (_faltam <= 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rec = widget.rotulo != null;
    return AlertDialog(
      title: Text(
        rec
            ? tr('Anúncio de teste: {r}', {'r': widget.rotulo})
            : tr('Anúncio de teste: intervalo'),
      ),
      content: Text(
        _faltam > 0 ? tr('Aguarde {n} s', {'n': _faltam}) : tr('Pronto'),
      ),
      actions: [
        if (rec)
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Desistir da recompensa')),
          ),
        FilledButton(
          onPressed: _faltam > 0 ? null : () => Navigator.pop(context, true),
          child: Text(rec ? tr('Pegar a recompensa') : tr('Fechar anúncio')),
        ),
      ],
    );
  }
}
