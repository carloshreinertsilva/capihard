import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/fases.dart';
import '../core/mais_jogos.dart';
import '../core/progresso.dart';
import '../core/regras.dart';
import '../l10n/idioma.dart';
import '../servicos/anuncios.dart';
import '../servicos/armazem.dart';
import '../servicos/estatisticas.dart';
import '../servicos/loja.dart';
import '../servicos/musica/musica.dart';
import '../servicos/sons.dart';

/// O estado do jogo todo: as fases, o progresso salvo, os anúncios, a loja
/// e os sons. As telas leem daqui e avisam quando algo muda.
class Jogo extends ChangeNotifier {
  Jogo({
    required this.fases,
    required this.progresso,
    required this.anuncios,
    required ServicoLoja Function(Progresso, Future<void> Function()) loja,
    this.armazem,
    this.regras = const RegrasAnuncio(),
    DateTime Function()? relogio,
    Musica? musica,
  }) : relogio = relogio ?? DateTime.now,
       sons = Sons(ligado: progresso.som),
       musica = musica ?? Musica(ligada: progresso.musica) {
    this.loja = loja(progresso, salvar)..addListener(notifyListeners);
    if (progresso.primeiroDia.isEmpty) progresso.primeiroDia = hoje;
  }

  final Fases fases;
  final Progresso progresso;
  final ServicoAnuncios anuncios;
  late final ServicoLoja loja;
  final Armazem? armazem;
  RegrasAnuncio regras;
  final Sons sons;
  final Musica musica;

  /// O que aconteceu em cada fase do mundo que está sendo jogado (para a
  /// tela de mundo vencido).
  final rodada = <int, ResumoFase>{};
  int? rodadaMundo;
  DateTime Function() relogio;

  String get hoje {
    final d = relogio();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  Future<void> salvar() async {
    await armazem?.gravar(progresso);
    notifyListeners();
  }

  /// O nome traduzido de uma fase, mundo ou dica (vêm em português do arquivo).
  String texto(String pt) => tr(pt);

  /// "1-5" ou "Chefe".
  String rotuloFase(Fase f) =>
      f.chefe ? tr('Chefe') : '${f.mundo + 1}-${f.numero + 1}';

  int get ajudasGratis =>
      progresso.gratisRestantes(hoje, regras.ajudasGratisPorDia);

  /// O texto do botão de uma ajuda liberada.
  String rotuloUsarAjuda() {
    if (!anuncios.temAnuncios || progresso.pro) return tr('Usar');
    final g = ajudasGratis;
    if (g > 0) return tr('Usar (grátis, {n} hoje)', {'n': g});
    return tr('Assistir anúncio');
  }

  /// Paga uma ajuda: o Capi Pro usa à vontade; "Sem anúncios" usa as grátis
  /// do dia; os outros assistem a um anúncio recompensado. Verdadeiro se pode
  /// dar a ajuda.
  Future<bool> pagarAjuda(BuildContext context, String rotulo) async {
    if (!anuncios.temAnuncios || progresso.pro) return true;
    if (ajudasGratis > 0) {
      progresso.gratisUsadas++;
      await salvar();
      return true;
    }
    final cortesia =
        progresso.cortesiasRestantes(hoje, regras.cortesiasPorDia) > 0;
    final ok = await recompensado(
      context,
      rotulo,
      onde: 'ajuda',
      avisar: !cortesia,
    );
    if (ok || !cortesia || !anuncios.faltouVideo) return ok;
    // Não há vídeo para mostrar: a ajuda sai de graça, algumas vezes por dia.
    progresso.cortesiasUsadas++;
    await salvar();
    Estatisticas.evento('ajuda_cortesia');
    if (context.mounted) {
      await _recado(
        context,
        tr('Sem vídeo agora: esta ajuda é por nossa conta.'),
      );
    }
    return true;
  }

  /// Anúncio recompensado (também zera a contagem do intervalo).
  Future<bool> recompensado(
    BuildContext context,
    String rotulo, {
    required String onde,
    bool avisar = true,
  }) async {
    final ok = await anuncios.recompensado(context, rotulo);
    Estatisticas.evento('reward_ad', {'onde': onde, 'success': ok});
    if (ok) {
      progresso.anuncioVisto(relogio());
      await salvar();
    } else if (avisar && anuncios.faltouVideo && context.mounted) {
      await _recado(
        context,
        tr('Nenhum vídeo disponível agora. Tente de novo daqui a pouco.'),
      );
    }
    return ok;
  }

  static Future<void> _recado(BuildContext context, String texto) =>
      showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          content: Text(texto),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(c),
              child: Text(tr('OK')),
            ),
          ],
        ),
      );

  /// O intervalo pode passar agora, depois de uma fase com [mortesNaFase]?
  bool podeIntervalo(int mortesNaFase) =>
      anuncios.temAnuncios &&
      regras.podeIntervalo(
        semAnuncios: progresso.semAnuncios,
        vencidasDesdeAnuncio: progresso.desdeAnuncio,
        fasesVencidas: progresso.totalVencidas,
        tempoDeJogo: Duration(seconds: progresso.tempoJogo.round()),
        desdeUltimoAnuncio: relogio().difference(
          DateTime.fromMillisecondsSinceEpoch(progresso.ultimoAnuncio),
        ),
        mortesNaFase: mortesNaFase,
      );

  /// Ao tocar em "Próxima": mostra o intervalo se as regras deixarem.
  Future<void> talvezIntervalo(BuildContext context, int mortesNaFase) async {
    if (!podeIntervalo(mortesNaFase)) return;
    if (await anuncios.intervalo(context)) {
      Estatisticas.evento('interstitial_ad');
      progresso.anuncioVisto(relogio());
      await salvar();
    }
  }

  /// Por que o intervalo ainda não aparece (para os Ajustes).
  String situacaoAnuncios() {
    if (progresso.semAnuncios) {
      return progresso.pro
          ? tr('Capi Pro: sem anúncios e ajudas à vontade.')
          : tr(
              'Sem anúncios: o intervalo não aparece; as ajudas são grátis {n} vezes por dia, depois por anúncio.',
              {'n': regras.ajudasGratisPorDia},
            );
    }
    if (!anuncios.temAnuncios) {
      return tr('Esta versão não tem anúncios: as ajudas são grátis.');
    }
    return tr(
      'Um intervalo a cada {n} fases vencidas, nunca depois de uma morte. Assistir a um anúncio de ajuda adia o próximo.',
      {'n': regras.aCada},
    );
  }

  // ---------- os outros jogos do Capi ----------

  /// No iPhone só aparecem jogos da App Store, sem link nem menção à Play.
  bool iphone = defaultTargetPlatform == TargetPlatform.iOS;

  List<JogoCapi> get outrosJogos => JogoCapi.naLoja(iphone: iphone);

  /// Abre um link fora do jogo (os testes do navegador só anotam).
  Future<bool> Function(Uri) abrirLink = _abrirFora;

  static Future<bool> _abrirFora(Uri link) async {
    try {
      return await launchUrl(link, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  /// O convite para outro jogo nesta vitória, ou nulo. Nunca junto com um
  /// anúncio: nem o intervalo que viria ao tocar em "Próxima", nem um que
  /// acabou de passar. Quem chama mostra o convite, que já conta como o do
  /// dia.
  JogoCapi? convidar(int mortesNaFase) {
    if (podeIntervalo(mortesNaFase)) return null;
    final desde = relogio().millisecondsSinceEpoch - progresso.ultimoAnuncio;
    if (desde < const Duration(minutes: 2).inMilliseconds) return null;
    final j = RegrasConvite.escolher(progresso, hoje, iphone: iphone);
    if (j == null) return null;
    progresso
      ..conviteDia = hoje
      ..conviteUltimo = j.name;
    salvar();
    Estatisticas.evento('mais_jogos_visto', {
      'jogo': j.name,
      'onde': 'resultado',
    });
    return j;
  }

  void recusouConvite(JogoCapi j) {
    Estatisticas.evento('mais_jogos_nao', {
      'jogo': j.name,
      'onde': 'resultado',
    });
    progresso.conviteNao = hoje;
    salvar();
  }

  void tocouNoJogo(JogoCapi j, {required String onde}) {
    Estatisticas.evento('mais_jogos_toque', {'jogo': j.name, 'onde': onde});
    progresso.jogosTocados.add(j.name);
    salvar();
  }

  void mudarSom(bool v) {
    progresso.som = v;
    sons.ligado = v;
    salvar();
  }

  void mudarMusica(bool v) {
    progresso.musica = v;
    musica.ligar(v);
    salvar();
  }

  void mudarEstatisticas(bool v) {
    progresso.estatisticas = v;
    Estatisticas.ligar(v);
    salvar();
  }

  /// Trocar o idioma refaz o app inteiro (e volta ao Início): o Início
  /// reabre os Ajustes, onde o jogador estava.
  bool reabrirAjustes = false;

  void mudarIdioma(String? codigo) {
    progresso.idioma = codigo;
    reabrirAjustes = true;
    Lingua.atual.value = codigo == null
        ? Idioma.doCelular(
            WidgetsBinding.instance.platformDispatcher.locale.languageCode,
          )
        : Idioma.porCodigo(codigo);
    salvar();
  }
}

class ResumoFase {
  ResumoFase(this.mortes, this.segundos, this.laranjas, this.ajuda);
  final int mortes, laranjas;
  final double segundos;
  final bool ajuda;

  /// As laranjas desta fase já foram dobradas no cartão de vitória: o fim do
  /// mundo não as dobra de novo.
  bool dobrada = false;
}
