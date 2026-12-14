import 'motor.dart';

/// Quando o anúncio de intervalo pode aparecer. Os números vêm do Remote
/// Config no jogo publicado; estes são os padrões.
class RegrasAnuncio {
  const RegrasAnuncio({
    this.aCada = 3,
    this.intervaloMinimo = const Duration(seconds: 150),
    this.carenciaFases = 5,
    this.carenciaTempo = const Duration(minutes: 10),
    this.faseSofrida = 30,
    this.ajudasGratisPorDia = 3,
    this.cortesiasPorDia = 3,
  });

  /// Um intervalo a cada tantas fases vencidas.
  final int aCada;

  /// Tempo mínimo entre dois anúncios de tela cheia (recompensados contam).
  final Duration intervaloMinimo;

  /// Nada de intervalo antes de vencer tantas fases...
  final int carenciaFases;

  /// ...e antes de tanto tempo de jogo.
  final Duration carenciaTempo;

  /// Depois de uma fase com tantas mortes, o intervalo fica para depois.
  final int faseSofrida;

  /// Quem comprou "Sem anúncios" usa tantas ajudas grátis por dia.
  final int ajudasGratisPorDia;

  /// Sem vídeo para mostrar, tantas ajudas por dia saem de graça.
  final int cortesiasPorDia;

  /// Pode mostrar o intervalo agora, ao tocar em "Próxima" depois de vencer?
  /// Nunca depois de uma morte nem ao sair para o menu: a tela só pergunta
  /// aqui ao seguir para a próxima fase.
  bool podeIntervalo({
    required bool semAnuncios,
    required int vencidasDesdeAnuncio,
    required int fasesVencidas,
    required Duration tempoDeJogo,
    required Duration desdeUltimoAnuncio,
    required int mortesNaFase,
  }) =>
      !semAnuncios &&
      vencidasDesdeAnuncio >= aCada &&
      fasesVencidas >= carenciaFases &&
      tempoDeJogo >= carenciaTempo &&
      desdeUltimoAnuncio >= intervaloMinimo &&
      mortesNaFase < faseSofrida;
}

/// As ajudas, liberadas pelo número de mortes na fase. Cada uma custa um
/// anúncio recompensado (ou uma das grátis do dia, para quem comprou).
enum Ajuda {
  fantasma(8),
  boia(15),
  lentidao(25),
  pular(40);

  const Ajuda(this.mortes);

  /// Mortes na fase que liberam esta ajuda.
  final int mortes;
}

enum EstadoAjuda {
  /// Esta fase não tem (sem caminho gravado ou sem lugar seguro para a boia).
  indisponivel,

  /// O chefe não pode ser pulado.
  chefe,

  /// Já está valendo.
  ativa,

  /// Ainda não morreu o bastante.
  bloqueada,

  /// Pode usar.
  liberada,
}

EstadoAjuda estadoAjuda(Ajuda a, Partida p) {
  switch (a) {
    case Ajuda.fantasma when p.fase.fantasma.isEmpty:
    case Ajuda.boia when p.fase.boia == null:
      return EstadoAjuda.indisponivel;
    case Ajuda.pular when p.fase.chefe:
      return EstadoAjuda.chefe;
    case Ajuda.fantasma when p.fantasma > 0:
    case Ajuda.boia when p.boia:
    case Ajuda.lentidao when p.lentidao > 0:
      return EstadoAjuda.ativa;
    default:
      return p.mortes >= a.mortes
          ? EstadoAjuda.liberada
          : EstadoAjuda.bloqueada;
  }
}

/// A ajuda que acabou de ser liberada por esta morte (para o aviso).
Ajuda? ajudaLiberadaAgora(Partida p) {
  for (final a in Ajuda.values) {
    if (a.mortes == p.mortes && estadoAjuda(a, p) == EstadoAjuda.liberada) {
      return a;
    }
  }
  return null;
}

/// O botão "Ajuda" aparece na partida a partir da primeira ajuda liberada.
bool mostrarBotaoAjuda(Partida p) =>
    p.mortes >= Ajuda.fantasma.mortes &&
    Ajuda.values.any((a) {
      final e = estadoAjuda(a, p);
      return e == EstadoAjuda.liberada || e == EstadoAjuda.ativa;
    });
