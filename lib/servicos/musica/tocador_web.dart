import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'tocador.dart';

class TocadorDaPlataforma implements Tocador {
  web.HTMLAudioElement? _audio;

  @override
  Future<void> tocar(String arquivo, double volume) async {
    _pausado = false;
    _audio?.pause();
    final a = web.HTMLAudioElement()
      // O Flutter serve o asset `assets/x` em `assets/assets/x`.
      ..src = 'assets/assets/$arquivo'
      ..loop = true
      ..volume = volume;
    _audio = a;
    await _iniciar(a);
  }

  /// O navegador recusa som antes do primeiro toque: tenta de novo no
  /// próximo toque na página.
  Future<void> _iniciar(web.HTMLAudioElement a) async {
    try {
      await a.play().toDart;
    } catch (_) {
      _esperarToque();
    }
  }

  bool _esperando = false;

  void _esperarToque() {
    if (_esperando) return;
    _esperando = true;
    late final JSFunction ouvinte;
    ouvinte = ((web.Event _) {
      _esperando = false;
      web.document.removeEventListener('pointerdown', ouvinte);
      final a = _audio;
      if (a != null && a.paused && !_pausado) a.play();
    }).toJS;
    web.document.addEventListener('pointerdown', ouvinte);
  }

  /// O jogo saiu da tela: não volta a tocar sozinho.
  bool _pausado = false;

  @override
  Future<void> volume(double v) async {
    final a = _audio;
    if (a == null) return;
    a.volume = v.clamp(0, 1);
    // Um toque que muda a música é a chance de destravar o som.
    if (a.paused && v > 0) await _iniciar(a);
  }

  @override
  Future<void> pausar() async {
    _pausado = true;
    _audio?.pause();
  }

  @override
  Future<void> retomar() async {
    _pausado = false;
    final a = _audio;
    if (a != null) await _iniciar(a);
  }

  @override
  Future<void> parar() async {
    _audio?.pause();
    _audio = null;
  }
}
