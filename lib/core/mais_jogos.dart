import 'progresso.dart';

/// Os outros jogos do Capi, para o "Mais jogos" e o cartão de convite.
enum JogoCapi {
  capiblocks('CapiBlocks', 'com.capiblocks.app'),
  capifind('CapiFind!', 'com.capifind.app', idAppStore: '6845125037'),
  capiwisp('CapiWisp!', 'br.dev.chstech.wisp', idAppStore: '6844103334');

  // O CapiBlocks ainda não está na App Store: o id entra quando sair.
  const JogoCapi(this.nome, this.pacote, {this.idAppStore});
  final String nome, pacote;

  /// O número do jogo na App Store; nulo enquanto ele não estiver lá (e
  /// então o jogo não aparece no iPhone).
  final String? idAppStore;

  String get icone => 'assets/jogos/$name.webp';

  /// Os jogos que já estão na loja deste aparelho. No iPhone não pode haver
  /// link nem menção à Play Store.
  static List<JogoCapi> naLoja({required bool iphone}) => [
    for (final j in values)
      if (!iphone || j.idAppStore != null) j,
  ];

  Uri link({required bool iphone}) => iphone
      ? Uri.parse('https://apps.apple.com/app/id$idAppStore')
      : Uri.https('play.google.com', '/store/apps/details', {
          'id': pacote,
          'referrer':
              'utm_source=capihard&utm_medium=app&utm_campaign=mais_jogos',
        });
}

final kInstagram = Uri.parse('https://www.instagram.com/playcapigames/');
final kTikTok = Uri.parse('https://www.tiktok.com/@playcapigames');

/// Quando o cartão de convite aparece depois de uma vitória: um jogo só, em
/// rodízio, no máximo uma vez por dia. Os dias são 'aaaa-mm-dd'.
abstract final class RegrasConvite {
  static const fasesVencidas = 5;
  static const diasDepoisDoNao = 7;

  /// O jogo do convite de [hoje], ou nulo se hoje não tem.
  static JogoCapi? escolher(Progresso p, String hoje, {required bool iphone}) {
    if (p.semAnuncios || p.totalVencidas < fasesVencidas) return null;
    if ((_dias(p.primeiroDia, hoje) ?? 0) < 1) return null;
    if (p.conviteDia == hoje) return null;
    final doNao = _dias(p.conviteNao, hoje);
    if (doNao != null && doNao < diasDepoisDoNao) return null;

    // Rodízio: o primeiro depois do último mostrado que ele ainda não tocou.
    final ultimo = JogoCapi.values.indexWhere((j) => j.name == p.conviteUltimo);
    final naLoja = JogoCapi.naLoja(iphone: iphone);
    for (var i = 1; i <= JogoCapi.values.length; i++) {
      final j = JogoCapi.values[(ultimo + i) % JogoCapi.values.length];
      if (naLoja.contains(j) && !p.jogosTocados.contains(j.name)) return j;
    }
    return null;
  }

  /// Dias de [de] até [ate]; nulo se [de] estiver vazio ou estragado.
  static int? _dias(String de, String ate) {
    final a = DateTime.tryParse('${de}T00:00:00Z'),
        b = DateTime.tryParse('${ate}T00:00:00Z');
    return a == null || b == null ? null : b.difference(a).inDays;
  }
}
