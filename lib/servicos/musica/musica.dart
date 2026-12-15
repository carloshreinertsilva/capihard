import 'dart:async';

import 'package:flutter/widgets.dart';

import 'tocador.dart';

/// As faixas de fundo (assets/musica/, veja CREDITOS.md lá).
enum Trilha {
  /// Abertura, menu e telas fora da fase.
  menu('musica/menu.mp3', 0.35),

  /// Durante as fases (mais baixas, para os sons do jogo virem na frente),
  /// alternando por mundo: uma nos ímpares, outra nos pares.
  partida1('musica/partida_1.mp3', 0.22),
  partida2('musica/partida_2.mp3', 0.22);

  const Trilha(this.arquivo, this.volume);
  final String arquivo;
  final double volume;

  /// A faixa das fases do mundo [mundo] (contado do zero).
  static Trilha daPartida(int mundo) => mundo.isEven ? partida1 : partida2;
}

/// A música de fundo: uma faixa por vez, com saída e entrada suaves quando a
/// tela troca, abaixada por um instante sob o som de vitória e pausada quando
/// o jogo sai da tela. Desliga em Ajustes → Música.
///
/// Sem [Tocador] (testes) fica muda.
class Musica {
  // Campos privados atrás de parâmetros com nome público.
  // ignore: prefer_initializing_formals
  Musica({required bool ligada, Tocador? tocador})
    // ignore: prefer_initializing_formals
    : _ligada = ligada,
      // ignore: prefer_initializing_formals
      _tocador = tocador {
    if (_tocador != null) {
      _ciclo = AppLifecycleListener(
        onHide: () => _emSegundoPlano(true),
        onShow: () => _emSegundoPlano(false),
      );
    }
  }

  bool _ligada;
  final Tocador? _tocador;
  AppLifecycleListener? _ciclo;

  static const _passo = Duration(milliseconds: 40);
  static const _saida = Duration(milliseconds: 400);
  static const _entrada = Duration(milliseconds: 700);

  /// O que a tela atual quer (guardado com a música desligada, para tocar a
  /// faixa certa quando ligar).
  Trilha? _pedida;
  Trilha? _tocando;
  double _volume = 0;
  bool _abaixada = false;
  bool _fora = false;

  /// Cada mudança soma um; uma rampa antiga que ainda corre para.
  int _vez = 0;
  Timer? _rampa;
  Completer<void>? _fimRampa;
  Timer? _volta;

  Trilha? get tocando => _tocando;

  double get _alvo {
    final t = _tocando;
    if (t == null) return 0;
    return _abaixada ? t.volume * 0.3 : t.volume;
  }

  /// A faixa da tela: nada muda se ela já está tocando.
  Future<void> tocar(Trilha trilha) async {
    _pedida = trilha;
    final tocador = _tocador;
    if (tocador == null || !_ligada || _fora) return;
    if (_tocando == trilha) return;
    final vez = ++_vez;
    try {
      if (_tocando != null) {
        await _ir(0, _saida, vez);
        if (vez != _vez) return;
      }
      _tocando = trilha;
      _volume = 0;
      await tocador.tocar(trilha.arquivo, 0);
      if (vez != _vez) return;
      await _ir(_alvo, _entrada, vez);
    } catch (e) {
      debugPrint('Música: $e');
    }
  }

  /// Uma partida pode abrir por cima de outra por um instante: a música do
  /// menu só volta quando a última fecha.
  int _partidas = 0;

  void entrarNaPartida(int mundo) {
    _partidas++;
    unawaited(tocar(Trilha.daPartida(mundo)));
  }

  /// A fase mudou de mundo sem sair da partida.
  void mundoDaPartida(int mundo) {
    if (_partidas > 0) unawaited(tocar(Trilha.daPartida(mundo)));
  }

  void sairDaPartida() {
    if (_partidas > 0) _partidas--;
    if (_partidas == 0) unawaited(tocar(Trilha.menu));
  }

  /// Abaixa por um instante, para o som de vitória aparecer sobre a música.
  void abaixar({Duration por = const Duration(milliseconds: 2500)}) {
    if (_tocador == null || _tocando == null) return;
    _abaixada = true;
    final vez = ++_vez;
    unawaited(_ir(_alvo, const Duration(milliseconds: 200), vez));
    _volta?.cancel();
    _volta = Timer(por, () {
      _abaixada = false;
      final v = ++_vez;
      unawaited(_ir(_alvo, const Duration(milliseconds: 900), v));
    });
  }

  /// Ajustes → Música.
  Future<void> ligar(bool ligada) async {
    _ligada = ligada;
    if (ligada) {
      final t = _pedida;
      if (t != null) await tocar(t);
    } else {
      await _parar();
    }
  }

  Future<void> _parar() async {
    ++_vez;
    _cancelarRampa();
    _volta?.cancel();
    _tocando = null;
    _volume = 0;
    try {
      await _tocador?.parar();
    } catch (_) {}
  }

  void _emSegundoPlano(bool fora) {
    _fora = fora;
    final tocador = _tocador;
    if (tocador == null || !_ligada) return;
    try {
      if (fora) {
        unawaited(tocador.pausar());
      } else {
        if (_tocando != null) unawaited(tocador.retomar());
        // Uma troca de faixa pedida com o jogo fora da tela (a fase que
        // começa quando o anúncio fecha) só acontece agora.
        final pedida = _pedida;
        if (pedida != null && pedida != _tocando) unawaited(tocar(pedida));
      }
    } catch (_) {}
  }

  /// Leva o volume a [alvo] em [tempo]; termina antes se outra mudança
  /// começar.
  Future<void> _ir(double alvo, Duration tempo, int vez) {
    final tocador = _tocador;
    if (tocador == null) return Future.value();
    _cancelarRampa();
    final inicio = _volume;
    final passos = (tempo.inMilliseconds / _passo.inMilliseconds).ceil();
    if (passos <= 0) {
      _volume = alvo;
      return tocador.volume(alvo);
    }
    final fim = _fimRampa = Completer<void>();
    var i = 0;
    _rampa = Timer.periodic(_passo, (t) {
      if (vez != _vez) {
        t.cancel();
        if (!fim.isCompleted) fim.complete();
        return;
      }
      i++;
      _volume = inicio + (alvo - inicio) * (i / passos);
      unawaited(tocador.volume(_volume).catchError((_) {}));
      if (i >= passos) {
        t.cancel();
        if (!fim.isCompleted) fim.complete();
      }
    });
    return fim.future;
  }

  /// Para uma rampa em andamento; quem espera por ela segue.
  void _cancelarRampa() {
    _rampa?.cancel();
    final f = _fimRampa;
    if (f != null && !f.isCompleted) f.complete();
  }

  void dispose() {
    _cancelarRampa();
    _volta?.cancel();
    _ciclo?.dispose();
  }
}
