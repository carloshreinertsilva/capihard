import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../core/visuais.dart';
import '../jogo/jogo.dart';
import '../jogo/capi_arte.dart';
import '../jogo/pintura.dart';
import '../l10n/idioma.dart';
import '../servicos/estatisticas.dart';
import '../testes/ponte.dart';
import 'comum.dart';
import 'mais_jogos.dart';
import 'tela_ajustes.dart';
import 'tela_loja.dart';
import 'tela_partida.dart';

/// Abre a partida.
Future<void> jogar(BuildContext context, Jogo jogo, int k) =>
    Navigator.of(context).push<void>(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => TelaPartida(jogo: jogo, indice: k),
        transitionsBuilder: (_, a, _, w) =>
            FadeTransition(opacity: a, child: w),
      ),
    );

/// Sai da partida para a grade de fases do mundo (voltar leva ao início).
void irParaFases(BuildContext context, Jogo jogo, int mundo) {
  final nav = Navigator.of(context)..popUntil((r) => r.isFirst);
  nav.push(
    PageRouteBuilder<void>(
      pageBuilder: (_, _, _) => TelaFases(jogo: jogo, mundo: mundo),
      transitionsBuilder: (_, a, _, w) => FadeTransition(opacity: a, child: w),
    ),
  );
}

/// O menu: logo, a capivara na ilhota e as ações no alcance do polegar.
class TelaInicio extends StatefulWidget {
  const TelaInicio({super.key, required this.jogo});
  final Jogo jogo;
  @override
  State<TelaInicio> createState() => _TelaInicioState();
}

class _TelaInicioState extends State<TelaInicio>
    with SingleTickerProviderStateMixin, TelaComNome {
  @override
  String get nomeDaTela => 'inicio';
  late final Ticker _t;
  final _tempo = ValueNotifier<double>(0);

  /// O espaço livre entre o nome e os botões, onde fica a Capi.
  final _palco = GlobalKey();
  Rect? _rect;

  void _medir() {
    final rb = _palco.currentContext?.findRenderObject() as RenderBox?;
    if (rb != null && rb.hasSize && rb.attached) {
      _rect = rb.localToGlobal(Offset.zero) & rb.size;
    }
  }

  @override
  void initState() {
    super.initState();
    _t = createTicker((d) {
      _medir();
      _tempo.value = d.inMicroseconds / 1e6;
    })..start();
    widget.jogo.addListener(_mudou);
    if (widget.jogo.reabrirAjustes) {
      widget.jogo.reabrirAjustes = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _ir(TelaAjustes(jogo: widget.jogo));
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    prepararMaisJogos(context, widget.jogo);
  }

  void _mudou() => setState(() {});

  @override
  void dispose() {
    _t.dispose();
    widget.jogo.removeListener(_mudou);
    super.dispose();
  }

  Future<void> _ir(Widget tela) async {
    await abrir(context, tela);
    voltouParaFrente();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final jogo = widget.jogo, pr = jogo.progresso, fs = jogo.fases;
    final k = pr.proxima(fs.total), f = fs.fases[k];
    final sub = tr('Mundo {m} · {fase} · {nome}', {
      'm': f.mundo + 1,
      'fase': f.chefe ? tr('Chefe') : tr('Fase {n}', {'n': f.numero + 1}),
      'nome': tr(f.nome),
    });
    return Scaffold(
      backgroundColor: Cores.fundo,
      body: Stack(
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: CustomPaint(
                painter: _Cena(_tempo, pr.visual, () => _rect),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                  child: Column(
                    children: [
                      SizedBox(height: MediaQuery.sizeOf(context).height * .03),
                      Semantics(
                        container: true,
                        header: true,
                        label: 'CapiHard',
                        excludeSemantics: true,
                        child: Column(
                          children: [
                            _logo('Capi', Cores.areia, 0),
                            _logo('Hard', Cores.laranja, -.05),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      // numa faixa escura, para se ler sobre as taboas
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Cores.fundo.withValues(alpha: .6),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: texto(
                          tr('o jogo mais injusto do brejo'),
                          tamanho: 17,
                          peso: FontWeight.w500,
                        ),
                      ),
                      Expanded(child: SizedBox.expand(key: _palco)),
                      Botao(
                        tr('Jogar'),
                        sub: sub,
                        aoTocar: () async {
                          await jogar(context, jogo, k);
                          voltouParaFrente();
                          setState(() {});
                        },
                        cor: Cores.laranja,
                        sombra: const Color(0xFFA85D00),
                        grande: true,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Botao(
                              tr('Mundos'),
                              icone: Icons.map_rounded,
                              aoTocar: () => _ir(TelaMundos(jogo: jogo)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Botao(
                              tr('Visuais'),
                              icone: Icons.checkroom_rounded,
                              aoTocar: () => _ir(TelaVisuais(jogo: jogo)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          if (jogo.loja.existe) ...[
                            Expanded(
                              child: BotaoLeve(
                                tr('Loja'),
                                icone: Icons.storefront_rounded,
                                aoTocar: () => _ir(TelaLoja(jogo: jogo)),
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: BotaoLeve(
                              tr('Ajustes'),
                              icone: Icons.settings_rounded,
                              aoTocar: () => _ir(TelaAjustes(jogo: jogo)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          BotaoIcone(
                            Icons.sports_esports_rounded,
                            rotulo: rotuloMaisJogos(jogo),
                            aoTocar: () => abrirMaisJogos(context, jogo),
                            lado: 48,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      texto(
                        tr(
                          '{v}/{t} fases · {d} sem morrer · {l} laranjas · {m} mortes',
                          {
                            'v': pr.totalVencidas,
                            't': fs.total,
                            'd': pr.totalDouradas,
                            'l': pr.laranjas,
                            'm': pr.mortes,
                          },
                        ),
                        tamanho: 14,
                        opacidade: .8,
                        alinhar: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _logo(String s, Color cor, double giro) => Transform.rotate(
    angle: giro,
    child: Text(
      s,
      style: kEstiloBase.copyWith(
        fontSize: 80,
        fontWeight: FontWeight.w700,
        height: .95,
        color: cor,
        shadows: const [Shadow(color: Cores.escuro, offset: Offset(0, 5))],
      ),
    ),
  );
}

class _Cena extends CustomPainter {
  _Cena(this.t, this.visual, this.palco) : super(repaint: t);
  final ValueNotifier<double> t;
  final Visual visual;
  final Rect? Function() palco;
  @override
  void paint(Canvas c, Size s) =>
      PinturaMenu(t.value, visual: visual, palco: palco()).paint(c, s);
  @override
  bool shouldRepaint(covariant _Cena old) => old.visual != visual;
}

/// Os 10 mundos, com o progresso de cada um.
class TelaMundos extends StatefulWidget {
  const TelaMundos({super.key, required this.jogo});
  final Jogo jogo;
  @override
  State<TelaMundos> createState() => _TelaMundosState();
}

class _TelaMundosState extends State<TelaMundos> with TelaComNome {
  @override
  String get nomeDaTela => 'mundos';

  @override
  Widget build(BuildContext context) {
    final jogo = widget.jogo, pr = jogo.progresso, per = jogo.fases.porMundo;
    return TelaMenu(
      nome: 'mundos',
      titulo: tr('Mundos'),
      acao: texto(
        '${pr.totalVencidas}/${jogo.fases.total}',
        peso: FontWeight.w700,
      ),
      filhos: [
        for (final (i, m) in jogo.fases.mundos.indexed)
          Builder(
            builder: (context) {
              final aberto = pr.aberta(i * per),
                  v = pr.vencidasEntre(i * per, i * per + per),
                  d = pr.douradasEntre(i * per, i * per + per);
              final cor = Color(m.cor);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Semantics(
                  container: true,
                  button: true,
                  enabled: aberto,
                  excludeSemantics: true,
                  label:
                      tr('Mundo {n}, {nome}, {v} de {t} fases', {
                        'n': i + 1,
                        'nome': tr(m.nome),
                        'v': v,
                        't': per,
                      }) +
                      (aberto ? '' : tr(', bloqueado')),
                  child: GestureDetector(
                    onTap: aberto
                        ? () async {
                            await abrir(
                              context,
                              TelaFases(jogo: jogo, mundo: i),
                            );
                            voltouParaFrente();
                            setState(() {});
                          }
                        : null,
                    child: Opacity(
                      opacity: aberto ? 1 : .42,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .08),
                          borderRadius: BorderRadius.circular(18),
                          border: Border(
                            left: BorderSide(color: cor, width: 8),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: cor,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: texto(
                                '${i + 1}',
                                tamanho: 22,
                                peso: FontWeight.w700,
                                cor: Cores.escuro,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  texto(
                                    tr(m.nome),
                                    tamanho: 19,
                                    peso: FontWeight.w700,
                                  ),
                                  texto(
                                    aberto
                                        ? tr(m.descricao)
                                        : tr('vença o chefe do mundo anterior'),
                                    tamanho: 14,
                                    opacidade: .75,
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(
                              width: 74,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  texto(
                                    '$v/$per${d > 0 ? ' · $d●' : ''}',
                                    tamanho: 15,
                                    peso: FontWeight.w700,
                                  ),
                                  const SizedBox(height: 5),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(3),
                                    child: LinearProgressIndicator(
                                      value: v / per,
                                      minHeight: 6,
                                      color: cor,
                                      backgroundColor: Colors.white.withValues(
                                        alpha: .15,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

/// As 20 fases de um mundo.
class TelaFases extends StatefulWidget {
  const TelaFases({super.key, required this.jogo, required this.mundo});
  final Jogo jogo;
  final int mundo;
  @override
  State<TelaFases> createState() => _TelaFasesState();
}

class _TelaFasesState extends State<TelaFases> with TelaComNome {
  @override
  String get nomeDaTela => 'fases';

  @override
  Widget build(BuildContext context) {
    final jogo = widget.jogo,
        per = jogo.fases.porMundo,
        m = jogo.fases.mundos[widget.mundo];
    return TelaMenu(
      nome: 'fases',
      titulo: '${widget.mundo + 1}. ${tr(m.nome)}',
      filhos: [
        texto(
          tr('{d}. A fase {n} é o chefe.', {'d': tr(m.descricao), 'n': per}),
          opacidade: .85,
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 5,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: .82,
          children: [
            for (var i = 0; i < per; i++)
              _botaoFase(jogo, widget.mundo * per + i),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 14,
          runSpacing: 6,
          children: [
            _legenda(Cores.laranja, tr('sem morrer')),
            _legenda(const Color(0xFFD7ECD0), tr('vencida')),
            _legenda(const Color(0xFFE6DCF3), tr('com ajuda')),
            _legenda(const Color(0xFFF3D9C4), tr('pulada')),
          ],
        ),
      ],
    );
  }

  Widget _legenda(Color c, String s) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 11,
        height: 11,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      ),
      const SizedBox(width: 5),
      texto(s, tamanho: 14, opacidade: .8),
    ],
  );

  Widget _botaoFase(Jogo jogo, int k) {
    final pr = jogo.progresso, f = jogo.fases.fases[k], aberta = pr.aberta(k);
    final melhor = pr.melhor[k],
        ajuda = pr.ajudadas.contains(k),
        pulada = pr.puladas.contains(k);
    final fundo = !aberta
        ? Colors.white.withValues(alpha: .08)
        : melhor != null
        ? const Color(0xFFD7ECD0)
        : ajuda
        ? const Color(0xFFE6DCF3)
        : pulada
        ? const Color(0xFFF3D9C4)
        : Cores.areia;
    final sub = !aberta
        ? '—'
        : melhor != null
        ? '$melhor ×'
        : ajuda
        ? tr('ajuda')
        : pulada
        ? tr('pulada')
        : f.chefe
        ? tr('chefe')
        : tr(f.nome);
    final rotulo = [
      tr('Fase {n}, {nome}', {'n': f.numero + 1, 'nome': tr(f.nome)}),
      if (f.chefe) tr('chefe'),
      if (melhor != null) tr('melhor: {n} mortes', {'n': melhor}),
      if (ajuda) tr('vencida com ajuda'),
      if (pulada) tr('pulada'),
      if (!aberta) tr('bloqueada'),
    ].join(', ');
    return Semantics(
      container: true,
      button: true,
      enabled: aberta,
      label: rotulo,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: aberta
            ? () async {
                await jogar(context, jogo, k);
                voltouParaFrente();
                if (mounted) setState(() {});
              }
            : null,
        child: Container(
          decoration: BoxDecoration(
            color: fundo,
            borderRadius: BorderRadius.circular(14),
            boxShadow: aberta
                ? const [
                    BoxShadow(color: Color(0xFFB9A67C), offset: Offset(0, 3)),
                  ]
                : null,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    texto(
                      f.chefe ? '★' : '${f.numero + 1}',
                      tamanho: 24,
                      peso: FontWeight.w700,
                      cor: aberta ? Cores.escuro : Colors.white,
                      opacidade: aberta ? 1 : .35,
                    ),
                    Text(
                      sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: kEstiloBase.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: (aberta ? Cores.escuro : Colors.white)
                            .withValues(alpha: .75),
                      ),
                    ),
                  ],
                ),
              ),
              if (melhor == 0)
                Positioned(
                  top: 0,
                  right: 4,
                  child: Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: Cores.laranja,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF5A2A00),
                        width: 2,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Os visuais da Capi: uns com laranjas, outros do Capi Pro.
class TelaVisuais extends StatefulWidget {
  const TelaVisuais({super.key, required this.jogo});
  final Jogo jogo;
  @override
  State<TelaVisuais> createState() => _TelaVisuaisState();
}

class _TelaVisuaisState extends State<TelaVisuais> with TelaComNome {
  @override
  String get nomeDaTela => 'visuais';

  static String nome(Visual v) => switch (v) {
    Visual.classica => tr('Clássica'),
    Visual.chapeu => tr('Chapéu de palha'),
    Visual.oculos => tr('Óculos escuros'),
    Visual.coroa => tr('Coroa'),
    Visual.noturna => tr('Noturna'),
    Visual.dourada => tr('Dourada'),
  };

  @override
  void initState() {
    super.initState();
    PonteDeTestes.instancia.comandos['laranjas'] = (a) {
      widget.jogo.progresso.laranjas = (a! as num).toInt();
      setState(() {});
      return true;
    };
  }

  @override
  Widget build(BuildContext context) {
    final jogo = widget.jogo, pr = jogo.progresso;
    return TelaMenu(
      nome: 'visuais',
      titulo: tr('Visuais'),
      acao: Semantics(
        container: true,
        label: tr('{n} laranjas', {'n': pr.laranjas}),
        excludeSemantics: true,
        child: texto(
          '${pr.laranjas} ●',
          peso: FontWeight.w700,
          cor: Cores.laranja,
        ),
      ),
      filhos: [
        texto(
          tr(
            'Junte laranjas nas fases para trocar o visual da Capi. Os visuais do Capi Pro vêm com a compra.',
          ),
          opacidade: .85,
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: .9,
          children: [for (final v in Visual.values) _cartao(jogo, v)],
        ),
      ],
    );
  }

  Widget _cartao(Jogo jogo, Visual v) {
    final pr = jogo.progresso, tem = pr.temVisual(v), usando = pr.visual == v;
    final String acao;
    VoidCallback? toque;
    if (usando) {
      acao = tr('Usando');
    } else if (tem) {
      acao = tr('Usar');
      toque = () {
        pr.visual = v;
        jogo.salvar();
        setState(() {});
      };
    } else if (v.doPro) {
      acao = tr('Capi Pro');
      toque = jogo.loja.existe
          ? () async {
              await abrir(context, TelaLoja(jogo: jogo));
              voltouParaFrente();
              setState(() {});
            }
          : null;
    } else {
      acao = tr('{n} laranjas', {'n': v.laranjas});
      toque = pr.laranjas >= v.laranjas
          ? () {
              pr.comprarVisual(v);
              Estatisticas.evento('visual_comprado', {'visual': v.name});
              pr.visual = v;
              jogo.salvar();
              setState(() {});
            }
          : null;
    }
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: usando ? .16 : .08),
        borderRadius: BorderRadius.circular(18),
        border: usando ? Border.all(color: Cores.agua, width: 2) : null,
      ),
      child: Column(
        children: [
          Expanded(
            child: ExcludeSemantics(
              child: CustomPaint(painter: _Retrato(v), size: Size.infinite),
            ),
          ),
          texto(nome(v), peso: FontWeight.w700),
          const SizedBox(height: 6),
          Botao(acao, rotulo: '${nome(v)}: $acao', aoTocar: toque),
        ],
      ),
    );
  }
}

class _Retrato extends CustomPainter {
  _Retrato(this.v);
  final Visual v;
  @override
  void paint(Canvas c, Size s) => desenharCapi(
    c,
    s.width / 2,
    s.height / 2,
    0,
    1,
    // corpo inteiro: cabe na caixa, por mais baixa que ela seja
    escala: math.min(2.4, s.height * .94 / CapiArte.altura),
    visual: v,
    humor: Humor.menu,
  );
  @override
  bool shouldRepaint(covariant _Retrato old) => old.v != v;
}
