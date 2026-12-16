import 'package:flutter/material.dart';

import '../jogo/jogo.dart';
import '../jogo/pintura.dart';
import '../l10n/idioma.dart';
import 'comum.dart';
import 'tela_partida.dart';

String _tempo(double s) => s < 60
    ? '${s.toStringAsFixed(1)} s'
    : '${(s / 60).floor()} min ${(s % 60).round()} s';

/// O mundo foi vencido: o resumo de cada fase e o próximo mundo. As
/// laranjas do mundo podem ser dobradas com um anúncio recompensado.
class TelaFimDoMundo extends StatefulWidget {
  const TelaFimDoMundo({super.key, required this.jogo, required this.mundo});
  final Jogo jogo;
  final int mundo;
  @override
  State<TelaFimDoMundo> createState() => _TelaFimDoMundoState();
}

class _TelaFimDoMundoState extends State<TelaFimDoMundo> with TelaComNome {
  @override
  String get nomeDaTela => 'fimDoMundo';
  bool _dobrou = false, _dobrando = false;

  /// O resumo deste mundo fica com a tela, e a rodada do jogo recomeça: jogar
  /// o chefe de novo não traz de volta as laranjas do mundo inteiro (nem
  /// outro "Dobrar laranjas").
  late final Map<int, ResumoFase> _rodada;

  @override
  void initState() {
    super.initState();
    _rodada = Map.of(widget.jogo.rodada);
    widget.jogo.rodada.clear();
  }

  @override
  Widget build(BuildContext context) {
    final jogo = widget.jogo,
        w = widget.mundo,
        fs = jogo.fases,
        ultimo = w == fs.mundos.length - 1;
    final r = _rodada;
    final mortes = r.values.fold<int>(0, (a, x) => a + x.mortes);
    final seg = r.values.fold<double>(0, (a, x) => a + x.segundos);
    // Só as que ainda não foram dobradas no cartão de vitória de cada fase.
    final laranjas = r.values
        .where((x) => !x.dobrada)
        .fold<int>(0, (a, x) => a + x.laranjas);
    final per = fs.porMundo;
    final titulo = ultimo
        ? tr('O brejo foi vencido!')
        : tr('{m}: vencido!', {'m': tr(fs.mundos[w].nome)});
    final sub = ultimo
        ? tr('Duzentas fases. A capivara nem suou.')
        : tr('{d} de {t} fases sem morrer. Agora: {m}.', {
            'd': jogo.progresso.douradasEntre(w * per, w * per + per),
            't': per,
            'm': tr(fs.mundos[w + 1].nome),
          });
    TableRow linha(String a, String b, String c, {bool negrito = false}) =>
        TableRow(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Colors.white.withValues(alpha: .14)),
            ),
          ),
          children: [
            for (final (i, s) in [a, b, c].indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                child: texto(
                  s,
                  tamanho: 15,
                  peso: negrito ? FontWeight.w700 : FontWeight.w400,
                  alinhar: i == 0 ? TextAlign.left : TextAlign.right,
                ),
              ),
          ],
        );
    return TelaMenu(
      nome: 'fimDoMundo',
      titulo: titulo,
      filhos: [
        texto(
          '$sub ${tr('Laranjas neste mundo: {n}.', {'n': laranjas})}',
          opacidade: .85,
        ),
        const SizedBox(height: 10),
        Table(
          columnWidths: const {
            0: FlexColumnWidth(),
            1: IntrinsicColumnWidth(),
            2: IntrinsicColumnWidth(),
          },
          children: [
            linha(tr('Fase'), tr('Mortes'), tr('Tempo')),
            for (final e
                in (r.entries.toList()..sort((a, b) => a.key.compareTo(b.key))))
              linha(
                '${e.key + 1}. ${tr(fs.doMundo(w, e.key).nome)}${e.value.ajuda ? ' (${tr('ajuda')})' : ''}',
                '${e.value.mortes}',
                _tempo(e.value.segundos),
              ),
            linha(tr('Total'), '$mortes', _tempo(seg), negrito: true),
          ],
        ),
        const SizedBox(height: 16),
        if (laranjas > 0) ...[
          Botao(
            _dobrou
                ? tr('Laranjas dobradas: +{n}', {'n': laranjas})
                : (jogo.anuncios.temAnuncios
                      ? tr('Dobrar laranjas (+{n}) com anúncio', {
                          'n': laranjas,
                        })
                      : tr('Dobrar laranjas (+{n})', {'n': laranjas})),
            cor: Cores.ajuda,
            sombra: const Color(0xFF5D4FA0),
            aoTocar: _dobrou || _dobrando
                ? null
                : () async {
                    setState(() => _dobrando = true);
                    final ok = jogo.anuncios.temAnuncios
                        ? await jogo.recompensado(
                            context,
                            tr('Dobrar laranjas'),
                            onde: 'dobrar_laranjas',
                          )
                        : true;
                    if (!mounted) return;
                    if (!ok) {
                      setState(() => _dobrando = false);
                      return;
                    }
                    jogo.progresso.laranjas += laranjas;
                    await jogo.salvar();
                    setState(() => _dobrou = true);
                  },
          ),
          const SizedBox(height: 10),
        ],
        if (!ultimo)
          Botao(
            tr('Próximo mundo'),
            cor: Cores.laranja,
            sombra: const Color(0xFFA85D00),
            grande: true,
            aoTocar: () async {
              await jogo.talvezIntervalo(context, 0);
              if (!context.mounted) return;
              await Navigator.of(context).pushReplacement(
                PageRouteBuilder<void>(
                  pageBuilder: (_, _, _) =>
                      TelaPartida(jogo: jogo, indice: (w + 1) * per),
                  transitionsBuilder: (_, a, _, c) =>
                      FadeTransition(opacity: a, child: c),
                ),
              );
            },
          ),
        const SizedBox(height: 10),
        BotaoLeve(
          tr('Início'),
          aoTocar: () => Navigator.of(context).popUntil((r) => r.isFirst),
        ),
      ],
    );
  }
}
