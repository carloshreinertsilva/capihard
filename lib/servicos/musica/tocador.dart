import 'tocador_nativo.dart' if (dart.library.js_interop) 'tocador_web.dart';

/// Uma faixa de fundo em loop por vez, de `assets/musica/`.
///
/// No celular quem toca é o player de mídia (lendo o arquivo aos poucos); no
/// navegador, um elemento de áudio (decodificar a música inteira no Web Audio
/// gastaria dezenas de megabytes).
abstract class Tocador {
  factory Tocador() = TocadorDaPlataforma;

  /// Carrega [arquivo] e começa em loop no [volume].
  Future<void> tocar(String arquivo, double volume);

  Future<void> volume(double v);

  Future<void> pausar();

  Future<void> retomar();

  Future<void> parar();
}
