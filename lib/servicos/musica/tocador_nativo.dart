import 'package:audioplayers/audioplayers.dart';

import 'tocador.dart';

class TocadorDaPlataforma implements Tocador {
  /// A música se mistura com o que já estiver tocando no celular em vez de
  /// pará-lo; quem não quiser desliga em Ajustes → Música.
  static final _contexto = AudioContextConfig(
    focus: AudioContextConfigFocus.mixWithOthers,
  ).build();

  AudioPlayer? _player;

  Future<AudioPlayer> _pronto() async {
    final atual = _player;
    if (atual != null) return atual;
    final novo = AudioPlayer();
    await novo.setAudioContext(_contexto);
    await novo.setReleaseMode(ReleaseMode.loop);
    return _player = novo;
  }

  @override
  Future<void> tocar(String arquivo, double volume) async {
    final p = await _pronto();
    await p.stop();
    await p.setVolume(volume);
    await p.play(AssetSource(arquivo), volume: volume);
  }

  @override
  Future<void> volume(double v) async => _player?.setVolume(v);

  @override
  Future<void> pausar() async => _player?.pause();

  @override
  Future<void> retomar() async => _player?.resume();

  @override
  Future<void> parar() async => _player?.stop();
}
