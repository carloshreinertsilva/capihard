import 'dart:convert';

import 'visuais.dart';

/// Ids das compras nas lojas (iguais na Play e na App Store).
abstract final class IdsCompra {
  static const semAnuncios = 'capihard_sem_anuncios';
  static const pro = 'capihard_pro';
}

enum Controle { joystick, arrasto }

/// Tudo o que o jogo guarda no aparelho: fases vencidas, laranjas, compras,
/// contagem dos anúncios e os ajustes.
class Progresso {
  Progresso();

  /// Menos mortes em cada fase vencida sem ajuda (0 = laranja dourada).
  final melhor = <int, int>{};

  /// Fases vencidas só com ajuda.
  final ajudadas = <int>{};

  /// Fases puladas (voltam no "Jogar" quando não houver outra).
  final puladas = <int>{};

  int mortes = 0;
  int ultima = 0;
  int laranjas = 0;

  /// Fases vencidas desde o último anúncio de tela cheia.
  int desdeAnuncio = 0;

  /// Quando foi o último anúncio de tela cheia (ms desde 1970).
  int ultimoAnuncio = 0;

  /// Segundos jogados, somados.
  double tempoJogo = 0;

  /// Ajudas grátis do dia (quem comprou "Sem anúncios").
  String gratisDia = '';
  int gratisUsadas = 0;

  /// Ajudas dadas hoje porque não havia vídeo para mostrar.
  String cortesiaDia = '';
  int cortesiasUsadas = 0;

  final compras = <String>{};
  final visuais = <String>{Visual.classica.name};
  Visual visual = Visual.classica;

  // Ajustes.
  Controle controle = Controle.joystick;

  /// Tamanho do joystick: 0 pequeno, 1 médio, 2 grande.
  int joystick = 1;
  double sensibilidade = 1.2;
  bool vibrar = true;
  bool marcas = true;
  bool som = true;

  /// A música de fundo (Ajustes → Música).
  bool musica = true;

  /// Estatísticas anônimas de uso (Ajustes → Estatísticas de uso).
  bool estatisticas = true;

  /// Idioma escolhido ('pt', 'en', 'es') ou nulo para o do celular.
  String? idioma;

  /// Já viu (ou pulou) a introdução.
  bool introVista = false;

  // Convite para os outros jogos (lib/core/mais_jogos.dart); os dias são
  // 'aaaa-mm-dd'.
  /// O primeiro dia em que o jogo abriu neste aparelho.
  String primeiroDia = '';

  /// O último dia em que o convite apareceu e o do último "Agora não".
  String conviteDia = '', conviteNao = '';

  /// O último jogo convidado e os que o jogador já tocou.
  String conviteUltimo = '';
  final jogosTocados = <String>{};

  bool get pro => compras.contains(IdsCompra.pro);
  bool get semAnuncios => pro || compras.contains(IdsCompra.semAnuncios);

  bool vencida(int k) => melhor.containsKey(k) || ajudadas.contains(k);

  /// A fase pode ser jogada: a primeira, ou a anterior vencida ou pulada.
  bool aberta(int k) => k == 0 || vencida(k - 1) || puladas.contains(k - 1);

  int vencidasEntre(int de, int ate) {
    var n = 0;
    for (var k = de; k < ate; k++) {
      if (vencida(k)) n++;
    }
    return n;
  }

  int douradasEntre(int de, int ate) {
    var n = 0;
    for (var k = de; k < ate; k++) {
      if (melhor[k] == 0) n++;
    }
    return n;
  }

  int get totalVencidas =>
      melhor.length + ajudadas.where((k) => !melhor.containsKey(k)).length;
  int get totalDouradas => melhor.values.where((v) => v == 0).length;

  /// A fase do botão "Jogar": a primeira aberta ainda não vencida; depois as
  /// puladas; por fim a última jogada.
  int proxima(int total) {
    for (var k = 0; k < total; k++) {
      if (!vencida(k) && !puladas.contains(k) && aberta(k)) return k;
    }
    for (var k = 0; k < total; k++) {
      if (puladas.contains(k)) return k;
    }
    return ultima.clamp(0, total - 1);
  }

  /// Guarda o resultado de uma fase vencida.
  void venceu(
    int k, {
    required int mortesNaFase,
    required bool comAjuda,
    required int laranjasPegas,
  }) {
    if (!comAjuda) {
      final b = melhor[k];
      if (b == null || mortesNaFase < b) melhor[k] = mortesNaFase;
      ajudadas.remove(k);
    } else if (!melhor.containsKey(k)) {
      ajudadas.add(k);
    }
    puladas.remove(k);
    laranjas += laranjasPegas;
    desdeAnuncio++;
  }

  /// Ajudas grátis que ainda restam hoje (só para quem comprou).
  int gratisRestantes(String hoje, int porDia) {
    if (!semAnuncios) return 0;
    if (gratisDia != hoje) {
      gratisDia = hoje;
      gratisUsadas = 0;
    }
    return (porDia - gratisUsadas).clamp(0, porDia);
  }

  /// Ajudas sem vídeo que ainda restam hoje.
  int cortesiasRestantes(String hoje, int porDia) {
    if (cortesiaDia != hoje) {
      cortesiaDia = hoje;
      cortesiasUsadas = 0;
    }
    return (porDia - cortesiasUsadas).clamp(0, porDia);
  }

  /// Um anúncio de tela cheia acabou de passar (intervalo ou recompensado).
  void anuncioVisto(DateTime agora) {
    desdeAnuncio = 0;
    ultimoAnuncio = agora.millisecondsSinceEpoch;
  }

  bool temVisual(Visual v) =>
      v == Visual.classica || (v.doPro ? pro : visuais.contains(v.name));

  /// Compra um visual com laranjas. Falso se faltarem laranjas.
  bool comprarVisual(Visual v) {
    if (temVisual(v)) return true;
    if (v.doPro || laranjas < v.laranjas) return false;
    laranjas -= v.laranjas;
    visuais.add(v.name);
    return true;
  }

  /// Apaga as fases, as laranjas e as mortes (as compras e os ajustes ficam).
  void apagarJogo() {
    melhor.clear();
    ajudadas.clear();
    puladas.clear();
    mortes = 0;
    ultima = 0;
    laranjas = 0;
    visuais
      ..clear()
      ..add(Visual.classica.name);
    if (!temVisual(visual)) visual = Visual.classica;
  }

  Map<String, Object?> toJson() => {
    'v': 1,
    'melhor': {for (final e in melhor.entries) '${e.key}': e.value},
    'ajudadas': ajudadas.toList(),
    'puladas': puladas.toList(),
    'mortes': mortes,
    'ultima': ultima,
    'laranjas': laranjas,
    'desdeAnuncio': desdeAnuncio,
    'ultimoAnuncio': ultimoAnuncio,
    'tempoJogo': tempoJogo,
    'gratisDia': gratisDia,
    'gratisUsadas': gratisUsadas,
    'cortesiaDia': cortesiaDia,
    'cortesiasUsadas': cortesiasUsadas,
    'compras': compras.toList(),
    'visuais': visuais.toList(),
    'visual': visual.name,
    'controle': controle.name,
    'joystick': joystick,
    'sensibilidade': sensibilidade,
    'vibrar': vibrar,
    'marcas': marcas,
    'som': som,
    'musica': musica,
    'estatisticas': estatisticas,
    'idioma': idioma,
    'introVista': introVista,
    'primeiroDia': primeiroDia,
    'conviteDia': conviteDia,
    'conviteNao': conviteNao,
    'conviteUltimo': conviteUltimo,
    'jogosTocados': jogosTocados.toList(),
  };

  String codificar() => jsonEncode(toJson());

  /// Lê o que foi salvo; um texto estragado vira um progresso novo, e um
  /// campo estragado volta ao padrão.
  static Progresso ler(String? texto) {
    final p = Progresso();
    if (texto == null || texto.isEmpty) return p;
    void campo(void Function() f) {
      try {
        f();
      } catch (_) {}
    }

    try {
      final j = jsonDecode(texto) as Map<String, dynamic>;
      T v<T>(String k, T padrao) => j[k] is T ? j[k] as T : padrao;
      // Cada campo por si: um valor estragado volta ao padrão sem levar
      // junto o resto (as compras, por exemplo).
      campo(() {
        for (final e in v<Map<String, dynamic>>('melhor', {}).entries) {
          p.melhor[int.parse(e.key)] = (e.value as num).toInt();
        }
      });
      campo(() {
        p.ajudadas.addAll(v<List<dynamic>>('ajudadas', []).cast<int>());
      });
      campo(() {
        p.puladas.addAll(v<List<dynamic>>('puladas', []).cast<int>());
      });
      campo(() {
        p.mortes = v('mortes', 0);
      });
      campo(() {
        p.ultima = v('ultima', 0);
      });
      campo(() {
        p.laranjas = v('laranjas', 0);
      });
      campo(() {
        p.desdeAnuncio = v('desdeAnuncio', 0);
      });
      campo(() {
        p.ultimoAnuncio = v('ultimoAnuncio', 0);
      });
      campo(() {
        p.tempoJogo = v<num>('tempoJogo', 0).toDouble();
      });
      campo(() {
        p.gratisDia = v('gratisDia', '');
      });
      campo(() {
        p.gratisUsadas = v('gratisUsadas', 0);
      });
      campo(() {
        p.cortesiaDia = v('cortesiaDia', '');
      });
      campo(() {
        p.cortesiasUsadas = v('cortesiasUsadas', 0);
      });
      campo(() {
        p.compras.addAll(v<List<dynamic>>('compras', []).cast<String>());
      });
      campo(() {
        p.visuais.addAll(v<List<dynamic>>('visuais', []).cast<String>());
      });
      campo(() {
        p.visual = Visual.porNome(v<String?>('visual', null));
      });
      campo(() {
        p.controle = Controle.values.firstWhere(
          (c) => c.name == j['controle'],
          orElse: () => Controle.joystick,
        );
      });
      campo(() {
        p.joystick = v('joystick', 1);
      });
      campo(() {
        p.sensibilidade = v<num>('sensibilidade', 1.2).toDouble();
      });
      campo(() {
        p.vibrar = v('vibrar', true);
      });
      campo(() {
        p.marcas = v('marcas', true);
      });
      campo(() {
        p.som = v('som', true);
      });
      campo(() {
        p.musica = v('musica', true);
      });
      campo(() {
        p.estatisticas = v('estatisticas', true);
      });
      campo(() {
        p.idioma = v<String?>('idioma', null);
      });
      campo(() {
        p.introVista = v('introVista', false);
      });
      campo(() {
        p.primeiroDia = v('primeiroDia', '');
      });
      campo(() {
        p.conviteDia = v('conviteDia', '');
      });
      campo(() {
        p.conviteNao = v('conviteNao', '');
      });
      campo(() {
        p.conviteUltimo = v('conviteUltimo', '');
      });
      campo(() {
        p.jogosTocados.addAll(
          v<List<dynamic>>('jogosTocados', []).cast<String>(),
        );
      });
    } catch (_) {
      return Progresso();
    }
    return p;
  }
}
