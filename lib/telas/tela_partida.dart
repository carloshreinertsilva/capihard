import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import '../core/fases.dart';
import '../core/mais_jogos.dart';
import '../core/motor.dart';
import '../core/regras.dart';
import '../jogo/jogo.dart';
import '../jogo/pintura.dart';
import '../l10n/idioma.dart';
import '../servicos/estatisticas.dart';
import '../servicos/sons.dart';
import '../testes/ponte.dart';
import 'comum.dart';
import 'mais_jogos.dart';
import 'tela_fim_do_mundo.dart';
import 'telas_menu.dart';

enum _Camada { nenhuma, pausa, ajuda, vitoria }

/// O app está indo para o segundo plano (e não voltando dele)? Na ida os
/// estados vêm nesta ordem: resumed, inactive, hidden, paused; na volta, ao
/// contrário.
@visibleForTesting
bool saindoDaTela(AppLifecycleState antes, AppLifecycleState agora) =>
    agora != AppLifecycleState.detached &&
    agora != AppLifecycleState.resumed &&
    agora.index > antes.index;

/// A partida: a fase desenhada, o joystick flutuante (ou o arrasto) e o
/// placar de cima. Pausa, ajuda e vitória aparecem por cima.
class TelaPartida extends StatefulWidget {
  const TelaPartida({super.key, required this.jogo, required this.indice});
  final Jogo jogo;
  final int indice;

  @override
  State<TelaPartida> createState() => _TelaPartidaState();
}

class _TelaPartidaState extends State<TelaPartida>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver, TelaComNome {
  @override
  String get nomeDaTela => 'partida';

  Jogo get jogo => widget.jogo;
  late int indice = widget.indice;
  late Partida p;
  late final Ticker _ticker;
  Duration _antes = Duration.zero;
  final _redesenho = ValueNotifier<int>(0);
  final _particulas = <Particula>[];
  double _tremor = 0;
  _Camada _camada = _Camada.nenhuma;
  double _esperaVitoria = 0;

  /// O jogo do convite nesta vitória, e se ele ainda está na tela.
  JogoCapi? _convite;
  bool _conviteAberto = false;
  DateTime _inicio = DateTime.now();
  int _pulsoAjuda = 0;

  // Aviso grande no meio da tela.
  String? _aviso, _avisoSub;
  Timer? _avisoTimer;

  // Dedo: base do joystick e posição atual (coordenadas da área).
  Offset? _base, _dedo;
  int? _dedoId;
  final _teclas = <LogicalKeyboardKey>{};
  double _escala = 1;
  final _foco = FocusNode();

  Fase get fase => p.fase;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    jogo.musica.entrarNaPartida(jogo.fases.fases[indice].mundo);
    _carregar(indice);
    _ticker = createTicker(_tique)..start();
    final ponte = PonteDeTestes.instancia;
    ponte.estadoExtra = _estadoParaTestes;
    _meusComandos
      ..['morrer'] = (a) {
        for (var i = 0; i < ((a as num?) ?? 1); i++) {
          _morreu(p.morrer());
          p.morta = 1e-6;
          p.passo(1e-3);
        }
        setState(() {});
        return p.mortes;
      }
      ..['vencer'] = (_) {
        for (final l in p.laranjas) {
          l.pega = true;
        }
        final e = fase.mapa.indexWhere((r) => r.contains('E'));
        p.x = centro(fase.mapa[e].indexOf('E'));
        p.y = centro(e);
        return true;
      }
      ..['teleportar'] = (a) {
        final l = a! as List;
        p.x = (l[0] as num).toDouble();
        p.y = (l[1] as num).toDouble();
        return true;
      }
      ..['seguirFantasma'] = (a) =>
          _seguirFantasma(ate: (a as num?)?.toDouble());
    ponte.comandos.addAll(_meusComandos);
  }

  /// Os comandos que esta partida pôs na ponte. Ao sair, só eles saem: a
  /// tela seguinte (ou a próxima partida) já pode ter posto os seus, e os
  /// comandos gerais (como `progresso`) ficam.
  final _meusComandos = <String, Object? Function(Object?)>{};

  @override
  void dispose() {
    _contarFim('saiu');
    // As mortes e o tempo desde a última gravação (quem sai pela pausa não
    // passa por nenhuma outra).
    _guardar();
    _dica?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    jogo.musica.sairDaPartida();
    _ticker.dispose();
    _avisoTimer?.cancel();
    _foco.dispose();
    final ponte = PonteDeTestes.instancia;
    if (ponte.estadoExtra == _estadoParaTestes) ponte.estadoExtra = null;
    _meusComandos.forEach((nome, f) {
      if (identical(ponte.comandos[nome], f)) ponte.comandos.remove(nome);
    });
    super.dispose();
  }

  /// O último estado do app que esta tela viu.
  AppLifecycleState _estadoDoApp =
      WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Só conta a ida para o segundo plano (resumed → inactive → hidden →
    // paused). Na volta o app passa pelos mesmos estados ao contrário: se um
    // anúncio acabou de fechar e a fase seguinte (ou a ajuda) já começou,
    // esses estados de passagem não podem pausar a partida de novo.
    final saindo = saindoDaTela(_estadoDoApp, state);
    _estadoDoApp = state;
    if (!saindo) return;
    // O sistema pode fechar o jogo enquanto ele está fora da tela: as mortes
    // e o tempo desta fase ficam guardados já.
    _guardar();
    if (_camada == _Camada.nenhuma && !p.vencida) _pausar();
  }

  /// Grava o progresso sem avisar as outras telas (serve também ao sair,
  /// quando a árvore de telas está sendo desmontada).
  void _guardar() {
    unawaited(() async {
      try {
        await jogo.armazem?.gravar(jogo.progresso);
      } catch (_) {
        // Fica para a próxima gravação.
      }
    }());
  }

  /// Uma fase começou e ainda não contou como terminou.
  bool _contando = false;

  /// Estatísticas: como a fase terminou (venceu, pulou, recomecou, saiu).
  void _contarFim(String como) {
    if (!_contando) return;
    _contando = false;
    Estatisticas.evento('level_end', {
      'level': indice + 1,
      'success': como == 'venceu',
      'fim': como,
      'ajuda': p.ajudada,
      'mortes': p.mortes,
      'seconds': DateTime.now().difference(_inicio).inSeconds,
    });
  }

  void _carregar(int k) {
    _contarFim('recomecou');
    indice = k;
    _contando = true;
    Estatisticas.evento('level_start', {'level': k + 1});
    p = Partida(jogo.fases.fases[k]);
    final f = p.fase;
    if (f.numero == 0 || jogo.rodadaMundo != f.mundo) {
      jogo.rodada.clear();
      jogo.rodadaMundo = f.mundo;
    }
    jogo.musica.mundoDaPartida(f.mundo);
    jogo.progresso.ultima = k;
    jogo.salvar();
    _camada = _Camada.nenhuma;
    _convite = null;
    _esperaVitoria = 0;
    _inicio = DateTime.now();
    _particulas.clear();
    _avisar('${jogo.rotuloFase(f)} · ${tr(f.nome)}', tr(f.dica), 1500);
  }

  void _avisar(String titulo, String? sub, int ms) {
    _avisoTimer?.cancel();
    setState(() {
      _aviso = titulo;
      _avisoSub = sub;
    });
    _avisoTimer = Timer(Duration(milliseconds: ms), () {
      if (mounted) setState(() => _aviso = null);
    });
  }

  double get _raio =>
      const [40.0, 50.0, 62.0][jogo.progresso.joystick.clamp(0, 2)];

  (double, double) _vetor() {
    var x = 0.0, y = 0.0;
    if (_teclas.contains(LogicalKeyboardKey.arrowLeft) ||
        _teclas.contains(LogicalKeyboardKey.keyA)) {
      x--;
    }
    if (_teclas.contains(LogicalKeyboardKey.arrowRight) ||
        _teclas.contains(LogicalKeyboardKey.keyD)) {
      x++;
    }
    if (_teclas.contains(LogicalKeyboardKey.arrowUp) ||
        _teclas.contains(LogicalKeyboardKey.keyW)) {
      y--;
    }
    if (_teclas.contains(LogicalKeyboardKey.arrowDown) ||
        _teclas.contains(LogicalKeyboardKey.keyS)) {
      y++;
    }
    final mk = math.sqrt(x * x + y * y);
    if (mk > 0) return (x / mk, y / mk);
    final b = _base, d = _dedo;
    if (b == null || d == null || jogo.progresso.controle.name != 'joystick') {
      return (0, 0);
    }
    var jx = (d.dx - b.dx) / _raio, jy = (d.dy - b.dy) / _raio;
    final m = math.sqrt(jx * jx + jy * jy);
    if (m < .12) return (0, 0);
    if (m > 1) {
      jx /= m;
      jy /= m;
    }
    return (jx, jy);
  }

  void _tique(Duration agora) {
    final dt = math.min(.033, (agora - _antes).inMicroseconds / 1e6);
    _antes = agora;
    if (dt <= 0) return;
    Particula.andar(_particulas, dt);
    _tremor = math.max(0, _tremor - dt / .18);
    if (_camada != _Camada.nenhuma) {
      _redesenho.value++;
      return;
    }
    if (p.vencida) {
      _esperaVitoria -= dt;
      if (_esperaVitoria <= 0) {
        setState(() {
          _camada = _Camada.vitoria;
          // Depois do chefe vem o mundo vencido, que já tem o seu anúncio.
          _convite = fase.chefe ? null : jogo.convidar(p.mortes);
          _conviteAberto = _convite != null;
        });
      }
      _redesenho.value++;
      return;
    }
    jogo.progresso.tempoJogo += dt;
    final (jx, jy) = _vetor();
    _tratar(p.passo(dt, jx: jx, jy: jy));
    _redesenho.value++;
  }

  void _tratar(List<Acontecimento> ev) {
    for (final e in ev) {
      switch (e) {
        case Acontecimento.pegouLaranja:
          jogo.sons.tocar(Som.laranja);
          setState(() {});
        case Acontecimento.salvouNaAgua:
          jogo.sons.tocar(Som.agua);
          _avisar(tr('Água!'), tr('ponto salvo'), 900);
        case Acontecimento.salvouNaBoia:
          jogo.sons.tocar(Som.agua);
          _avisar(tr('Boia!'), tr('ponto salvo'), 900);
        case Acontecimento.venceu:
          _venceu();
        case Acontecimento.renasceu:
          setState(() {});
        case Acontecimento.morreu ||
            Acontecimento.fantasmaFoiEmbora ||
            Acontecimento.lentidaoAcabou:
          break;
      }
    }
    if (ev.contains(Acontecimento.morreu)) _morreu(ev);
  }

  void _morreu(List<Acontecimento> ev) {
    jogo.progresso.mortes++;
    _tremor = 1;
    _particulas.addAll(
      Particula.explosao(
        p.x,
        p.y,
        16,
        const [Color(0xFFB07240), Color(0xFFB07240), Cores.espinho],
        min: 60,
        max: 200,
      ),
    );
    jogo.sons.tocar(Som.morte);
    if (jogo.progresso.vibrar) HapticFeedback.lightImpact();
    if (ev.contains(Acontecimento.fantasmaFoiEmbora)) {
      _avisar(tr('A Capi-fantasma foi embora'), null, 900);
    }
    if (ev.contains(Acontecimento.lentidaoAcabou)) {
      _avisar(tr('Espinhos de volta ao normal'), null, 900);
    }
    final a = ajudaLiberadaAgora(p);
    if (a != null) {
      jogo.sons.tocar(Som.ajuda);
      Estatisticas.evento('ajuda_oferta', {
        'ajuda': a.name,
        'level': indice + 1,
      });
      _avisar(tr('Ajuda liberada'), _nomeAjuda(a), 1300);
      _pulsoAjuda++;
    }
    setState(() {});
  }

  void _venceu() {
    _contarFim('venceu');
    final seg = DateTime.now().difference(_inicio).inMilliseconds / 1000;
    jogo.rodada[fase.numero] = ResumoFase(
      p.mortes,
      seg,
      p.laranjas.length,
      p.ajudada,
    );
    jogo.progresso.venceu(
      indice,
      mortesNaFase: p.mortes,
      comAjuda: p.ajudada,
      laranjasPegas: p.laranjas.length,
    );
    jogo.salvar();
    jogo.sons.tocar(Som.vitoria);
    jogo.musica.abaixar();
    _particulas.addAll(
      Particula.explosao(
        p.x,
        p.y,
        12,
        const [Cores.laranja, Cores.tinta],
        min: 40,
        max: 130,
      ),
    );
    _esperaVitoria = .9;
    setState(() {});
  }

  /// Testes: segue a fantasma até o fim, como o teste de unidade. Com [ate]
  /// (segundos), para no meio do caminho e a fantasma some: é assim que as
  /// capturas das lojas pegam a Capi no meio da fase.
  bool _seguirFantasma({double? ate}) {
    // Do começo, com a fantasma junto (ela anda pelo relógio da partida).
    p.ligarFantasma();
    const dt = 1 / 60;
    while (!p.vencida && p.t < (ate ?? 120)) {
      final g = p.posFantasma!;
      final dx = g.$1 - p.x, dy = g.$2 - p.y, d = math.sqrt(dx * dx + dy * dy);
      final m = math.min(1.0, d / (kVelocidade * dt));
      _tratar(
        p.passo(dt, jx: d > .01 ? dx / d * m : 0, jy: d > .01 ? dy / d * m : 0),
      );
    }
    if (ate != null) p.fantasma = 0;
    return p.vencida;
  }

  void _pausar() {
    _dedoId = null;
    _dedo = null;
    _base = null;
    _teclas.clear();
    setState(() => _camada = _Camada.pausa);
  }

  void _continuar() => setState(() => _camada = _Camada.nenhuma);

  String _nomeAjuda(Ajuda a) => switch (a) {
    Ajuda.fantasma => tr('Caminho da Capi'),
    Ajuda.boia => tr('Boia'),
    Ajuda.lentidao => tr('Lentidão'),
    Ajuda.pular => tr('Pular fase'),
  };

  String _descAjuda(Ajuda a) => switch (a) {
    Ajuda.fantasma => tr(
      'Uma Capi-fantasma faz o caminho certo na sua frente por 3 tentativas. Você volta ao começo da fase, e o jacaré cochila.',
    ),
    Ajuda.boia => tr('Um ponto de água extra no meio da fase.'),
    Ajuda.lentidao => tr(
      'Os espinhos andam a 75% da velocidade por 3 tentativas.',
    ),
    Ajuda.pular => tr(
      'Segue para a próxima. Esta fica marcada como pulada, para voltar depois.',
    ),
  };

  /// Um toque em "Próxima fase" ou numa ajuda ainda em andamento (esperando
  /// o anúncio, salvando): um segundo toque não pula outra fase.
  bool _indo = false;

  Future<void> _soUmaVez(Future<void> Function() f) async {
    if (_indo) return;
    _indo = true;
    try {
      await f();
    } finally {
      _indo = false;
    }
  }

  Future<void> _usarAjuda(Ajuda a) => _soUmaVez(() => _aplicarAjuda(a));

  Future<void> _aplicarAjuda(Ajuda a) async {
    final ok = await jogo.pagarAjuda(context, _nomeAjuda(a));
    if (!mounted || !ok) return;
    Estatisticas.evento('ajuda_uso', {'ajuda': a.name, 'level': indice + 1});
    switch (a) {
      case Ajuda.fantasma:
        p.ligarFantasma();
        _continuar();
        _avisar(tr('Siga a Capi-fantasma'), tr('de volta ao começo'), 1500);
      case Ajuda.boia:
        p.ligarBoia();
        _continuar();
        _avisar(
          tr('Boia no meio da fase'),
          tr('encoste nela para salvar'),
          1500,
        );
      case Ajuda.lentidao:
        p.ligarLentidao();
        _continuar();
        _avisar(tr('Lentidão'), tr('por 3 tentativas'), 1300);
      case Ajuda.pular:
        _contarFim('pulou');
        jogo.progresso.puladas.add(indice);
        await jogo.salvar();
        setState(() => _carregar(indice + 1));
    }
  }

  Future<void> _proxima() => _soUmaVez(_irParaProxima);

  Future<void> _irParaProxima() async {
    if (fase.chefe) {
      final w = fase.mundo;
      await Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => TelaFimDoMundo(jogo: jogo, mundo: w),
          transitionsBuilder: (_, a, _, c) =>
              FadeTransition(opacity: a, child: c),
        ),
      );
      return;
    }
    final mortes = p.mortes;
    // Quem viu o convite não vê também o anúncio nesta vitória.
    if (_convite == null) await jogo.talvezIntervalo(context, mortes);
    if (!mounted) return;
    voltouParaFrente();
    setState(() => _carregar(indice + 1));
  }

  // A dica de baixo da fase é pintada a cada quadro: o texto só é medido de
  // novo quando muda (ou a largura).
  TextPainter? _dica;
  String? _dicaTexto;
  double _dicaLargura = 0;

  TextPainter _textoDaDica(String texto, double largura) {
    final pronta = _dica;
    if (pronta != null && texto == _dicaTexto && largura == _dicaLargura) {
      return pronta;
    }
    pronta?.dispose();
    _dicaTexto = texto;
    _dicaLargura = largura;
    return _dica = TextPainter(
      text: TextSpan(
        text: texto,
        style: kEstiloBase.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: Colors.white.withValues(alpha: .3),
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: largura);
  }

  Map<String, Object?> _estadoParaTestes() {
    final (jx, jy) = _vetor();
    return {
      'fase': indice,
      'nome': fase.nome,
      'chefe': fase.chefe,
      'mortes': p.mortes,
      'laranjas': p.pegas,
      'laranjasTotal': p.laranjas.length,
      'x': p.x,
      'y': p.y,
      't': p.t,
      'fantasma': p.fantasma,
      'boia': p.boia,
      'lentidao': p.lentidao,
      'ajudada': p.ajudada,
      'salvo': p.salvo,
      'pontoSalvo': [p.pontoSalvo.$1, p.pontoSalvo.$2],
      'boiaPos': fase.boia == null ? null : [fase.boia!.$1, fase.boia!.$2],
      'vencida': p.vencida,
      'camada': _camada.name,
      'convite': _conviteAberto && _camada == _Camada.vitoria
          ? _convite?.name
          : null,
      'botaoAjuda': mostrarBotaoAjuda(p),
      'joystick': [jx, jy],
      'escala': _escala,
    };
  }

  // ---------- dedo e teclado ----------

  void _dedoDesce(PointerDownEvent e) {
    if (_camada != _Camada.nenhuma || _dedoId != null) return;
    _dedoId = e.pointer;
    _base = e.localPosition;
    _dedo = e.localPosition;
  }

  void _dedoMove(PointerMoveEvent e) {
    final antes = _dedo;
    if (e.pointer != _dedoId || antes == null) return;
    _dedo = e.localPosition;
    if (jogo.progresso.controle.name == 'arrasto') {
      final d = e.localPosition - antes;
      p.arrastar(
        d.dx / _escala * jogo.progresso.sensibilidade,
        d.dy / _escala * jogo.progresso.sensibilidade,
      );
    } else {
      final b = _base!, v = e.localPosition - b;
      if (v.distance > _raio) _base = e.localPosition - v / v.distance * _raio;
    }
  }

  void _dedoSobe(PointerEvent e) {
    if (e.pointer != _dedoId) return;
    _dedoId = null;
    _dedo = null;
    _base = null;
  }

  KeyEventResult _tecla(FocusNode _, KeyEvent e) {
    if (e is KeyDownEvent && e.logicalKey == LogicalKeyboardKey.escape) {
      if (_camada == _Camada.nenhuma) _pausar();
      return KeyEventResult.handled;
    }
    if (e is KeyDownEvent) _teclas.add(e.logicalKey);
    if (e is KeyUpEvent) _teclas.remove(e.logicalKey);
    return KeyEventResult.ignored;
  }

  // ---------- telas ----------

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (pop, _) {
        if (!pop && _camada == _Camada.nenhuma) _pausar();
      },
      child: Scaffold(
        backgroundColor: Cores.fundo,
        body: SafeArea(
          child: Focus(
            focusNode: _foco,
            autofocus: true,
            onKeyEvent: _tecla,
            child: Column(
              children: [
                _placar(),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, c) {
                      _escala = math.min(
                        (c.maxWidth - 8) / kLargura,
                        (c.maxHeight - 8) / kAltura,
                      );
                      final abaixo = c.maxHeight - (4 + kAltura * _escala);
                      return Stack(
                        children: [
                          Positioned.fill(
                            child: Listener(
                              behavior: HitTestBehavior.opaque,
                              onPointerDown: _dedoDesce,
                              onPointerMove: _dedoMove,
                              onPointerUp: _dedoSobe,
                              onPointerCancel: _dedoSobe,
                              child: Semantics(
                                container: true,
                                label: tr(
                                  'Área do jogo: encoste o dedo e incline para mover a Capi',
                                ),
                                // A fase repinta a cada quadro; o placar e
                                // os avisos por cima, não.
                                child: RepaintBoundary(
                                  child: CustomPaint(
                                    painter: _PinturaArea(this, abaixo),
                                    size: Size.infinite,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (_aviso != null) _avisoGrande(c),
                          if (_camada == _Camada.pausa) _pausa(),
                          if (_camada == _Camada.ajuda) _ajuda(),
                          if (_camada == _Camada.vitoria) _vitoria(),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _placar() {
    final ajuda = mostrarBotaoAjuda(p) && _camada == _Camada.nenhuma;
    final mortes = tr('Mortes {n}', {'n': p.mortes});
    // Com o botão Ajuda, a palavra "Mortes" não cabe nas telas estreitas:
    // fica só o número, no mesmo lugar e na mesma cor.
    final curto = ajuda && MediaQuery.sizeOf(context).width < 420;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      child: SizedBox(
        height: 44,
        child: Row(
          children: [
            BotaoIcone(
              Icons.pause_rounded,
              rotulo: tr('Pausar'),
              aoTocar: _pausar,
            ),
            const SizedBox(width: 6),
            _chip(
              jogo.rotuloFase(fase),
              rotulo: tr('Fase {f}', {'f': jogo.rotuloFase(fase)}),
            ),
            const Spacer(),
            if (ajuda)
              TweenAnimationBuilder<double>(
                key: ValueKey(_pulsoAjuda),
                tween: Tween(begin: 1.25, end: 1),
                duration: const Duration(milliseconds: 600),
                curve: Curves.elasticOut,
                builder: (_, s, w) => Transform.scale(scale: s, child: w),
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Botao(
                    tr('Ajuda'),
                    aoTocar: () => setState(() => _camada = _Camada.ajuda),
                    cor: Cores.ajuda,
                    sombra: const Color(0xFF5D4FA0),
                    icone: Icons.lightbulb_rounded,
                  ),
                ),
              ),
            if (p.laranjas.isNotEmpty) ...[
              _chip(
                '${p.pegas}/${p.laranjas.length}',
                laranja: true,
                rotulo: tr('Laranjas: {a} de {b}', {
                  'a': p.pegas,
                  'b': p.laranjas.length,
                }),
              ),
              const SizedBox(width: 6),
            ],
            _chip(
              curto ? '${p.mortes}' : mortes,
              vermelho: true,
              rotulo: mortes,
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(
    String s, {
    bool laranja = false,
    bool vermelho = false,
    String? rotulo,
  }) => Semantics(
    container: true,
    label: rotulo ?? s,
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: vermelho ? Cores.espinho : Colors.black.withValues(alpha: .28),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (laranja) ...[
            Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                color: Cores.laranja,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            s,
            style: kEstiloBase.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: vermelho ? Colors.white : Cores.tinta,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _avisoGrande(BoxConstraints c) => Positioned(
    left: 12,
    right: 12,
    top: c.maxHeight * .30,
    child: IgnorePointer(
      child: Semantics(
        container: true,
        liveRegion: true,
        label: [_aviso!, ?_avisoSub].join('. '),
        excludeSemantics: true,
        child: Column(
          children: [
            Text(
              _aviso!,
              textAlign: TextAlign.center,
              style: kEstiloBase.copyWith(
                fontSize: 34,
                fontWeight: FontWeight.w700,
                shadows: const [
                  Shadow(color: Cores.escuro, offset: Offset(0, 3)),
                  Shadow(color: Colors.black54, blurRadius: 18),
                ],
              ),
            ),
            if (_avisoSub != null)
              Text(
                _avisoSub!,
                textAlign: TextAlign.center,
                style: kEstiloBase.copyWith(
                  fontSize: 19,
                  fontWeight: FontWeight.w500,
                  shadows: const [
                    Shadow(color: Cores.escuro, offset: Offset(0, 2)),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );

  Widget _cartao(List<Widget> filhos) => Positioned.fill(
    child: Container(
      color: Colors.black.withValues(alpha: .45),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Cores.painel,
            borderRadius: BorderRadius.circular(22),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: filhos,
            ),
          ),
        ),
      ),
    ),
  );

  Widget _pausa() => _cartao([
    Semantics(
      container: true,
      header: true,
      child: texto(tr('Pausa'), tamanho: 28, peso: FontWeight.w700),
    ),
    const SizedBox(height: 6),
    texto(
      '${jogo.rotuloFase(fase)} · ${tr(fase.nome)} · ${trN(p.mortes, '{n} morte nesta fase', '{n} mortes nesta fase')}',
      opacidade: .8,
    ),
    const SizedBox(height: 14),
    Botao(tr('Continuar'), aoTocar: _continuar),
    const SizedBox(height: 10),
    Botao(
      tr('Ajuda'),
      aoTocar: () => setState(() => _camada = _Camada.ajuda),
      cor: Cores.ajuda,
      sombra: const Color(0xFF5D4FA0),
      icone: Icons.lightbulb_rounded,
    ),
    const SizedBox(height: 10),
    BotaoLeve(
      tr('Recomeçar a fase'),
      aoTocar: () => setState(() => _carregar(indice)),
    ),
    const SizedBox(height: 10),
    BotaoLeve(
      tr('Escolher fase'),
      aoTocar: () => irParaFases(context, jogo, fase.mundo),
    ),
    const SizedBox(height: 10),
    BotaoLeve(
      tr('Início'),
      aoTocar: () => Navigator.of(context).popUntil((r) => r.isFirst),
    ),
  ]);

  Widget _ajuda() {
    String rotulo(EstadoAjuda e, Ajuda a) => switch (e) {
      EstadoAjuda.liberada => jogo.rotuloUsarAjuda(),
      EstadoAjuda.ativa => tr('Ativa'),
      EstadoAjuda.bloqueada => tr('Depois de {n} mortes', {'n': a.mortes}),
      EstadoAjuda.chefe => tr('O chefe não pode ser pulado'),
      EstadoAjuda.indisponivel => tr('Indisponível nesta fase'),
    };
    return _cartao([
      Semantics(
        container: true,
        header: true,
        child: texto(tr('Ajuda'), tamanho: 28, peso: FontWeight.w700),
      ),
      const SizedBox(height: 6),
      texto(
        '${trN(p.mortes, '{n} morte nesta fase.', '{n} mortes nesta fase.')} ${tr('Vencer com ajuda não dá a laranja dourada, mas a fase conta como vencida.')}',
        tamanho: 14,
        opacidade: .8,
      ),
      for (final a in Ajuda.values)
        Builder(
          builder: (_) {
            final e = estadoAjuda(a, p);
            return Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withValues(alpha: .12),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        texto(
                          _nomeAjuda(a),
                          tamanho: 17,
                          peso: FontWeight.w700,
                        ),
                        texto(_descAjuda(a), tamanho: 13, opacidade: .75),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 150,
                    child: Botao(
                      rotulo(e, a),
                      rotulo: '${_nomeAjuda(a)}: ${rotulo(e, a)}',
                      aoTocar: e == EstadoAjuda.liberada
                          ? () => _usarAjuda(a)
                          : null,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      const SizedBox(height: 12),
      BotaoLeve(tr('Voltar ao jogo'), aoTocar: _continuar),
    ]);
  }

  /// Dobra as laranjas desta vitória com um anúncio recompensado. Enquanto o
  /// anúncio não fecha, "Próxima fase" espera (_soUmaVez).
  Future<void> _dobrarLaranjas() => _soUmaVez(() async {
    final resumo = jogo.rodada[fase.numero];
    if (resumo == null || resumo.dobrada) return;
    final ok =
        !jogo.anuncios.temAnuncios ||
        await jogo.recompensado(
          context,
          tr('Dobrar laranjas'),
          onde: 'dobrar_laranjas',
        );
    if (!ok || resumo.dobrada) return;
    resumo.dobrada = true;
    jogo.progresso.laranjas += resumo.laranjas;
    await jogo.salvar();
    if (mounted) setState(() {});
  });

  Widget _vitoria() {
    final resumo = jogo.rodada[fase.numero];
    final (titulo, sub) = p.ajudada
        ? (tr('Passou!'), tr('com ajuda'))
        : p.mortes == 0
        ? (tr('Sem morrer!'), tr('laranja dourada'))
        : (tr('Passou!'), trN(p.mortes, '{n} morte', '{n} mortes'));
    return _cartao([
      Semantics(
        container: true,
        header: true,
        child: texto(
          titulo,
          tamanho: 32,
          peso: FontWeight.w700,
          alinhar: TextAlign.center,
        ),
      ),
      texto(sub, tamanho: 18, alinhar: TextAlign.center, opacidade: .85),
      const SizedBox(height: 16),
      Botao(
        fase.chefe ? tr('Ver o mundo vencido') : tr('Próxima fase'),
        aoTocar: _proxima,
        cor: Cores.laranja,
        sombra: const Color(0xFFA85D00),
        grande: true,
      ),
      if (resumo != null && resumo.laranjas > 0) ...[
        const SizedBox(height: 10),
        Botao(
          resumo.dobrada
              ? tr('Laranjas dobradas: +{n}', {'n': resumo.laranjas})
              : jogo.anuncios.temAnuncios
              ? tr('Dobrar laranjas (+{n}) com anúncio', {'n': resumo.laranjas})
              : tr('Dobrar laranjas (+{n})', {'n': resumo.laranjas}),
          cor: Cores.ajuda,
          sombra: const Color(0xFF5D4FA0),
          aoTocar: resumo.dobrada ? null : _dobrarLaranjas,
        ),
      ],
      const SizedBox(height: 10),
      BotaoLeve(
        tr('Jogar de novo'),
        aoTocar: () => setState(() => _carregar(indice)),
      ),
      const SizedBox(height: 10),
      BotaoLeve(
        tr('Escolher fase'),
        aoTocar: () => irParaFases(context, jogo, fase.mundo),
      ),
      if (_convite case final outro? when _conviteAberto) ...[
        const SizedBox(height: 16),
        CartaoConvite(
          jogo: jogo,
          outro: outro,
          aoFechar: () => setState(() => _conviteAberto = false),
        ),
      ],
    ]);
  }
}

/// Pinta a fase, o joystick e a dica embaixo, em coordenadas da tela.
class _PinturaArea extends CustomPainter {
  _PinturaArea(this.s, this.abaixo) : super(repaint: s._redesenho);
  final _TelaPartidaState s;
  final double abaixo;

  @override
  void paint(Canvas c, Size size) {
    final e = s._escala, w = kLargura * e, h = kAltura * e;
    c.save();
    c.translate((size.width - w) / 2, 4);
    PinturaFase(
      s.p,
      visual: s.jogo.progresso.visual,
      marcas: s.jogo.progresso.marcas,
      tremor: s._tremor,
      particulas: s._particulas,
    ).paint(c, Size(w, h));
    c.restore();
    final joy = s.jogo.progresso.controle.name == 'joystick';
    if (s._dedo == null && s._camada == _Camada.nenhuma && abaixo > 70) {
      final dica = s.p.fantasma > 0
          ? trN(
              s.p.fantasma,
              'Siga a Capi-fantasma ({n} tentativa)',
              'Siga a Capi-fantasma ({n} tentativas)',
            )
          : s.p.lentidao > 0
          ? trN(
              s.p.lentidao,
              'Lentidão: {n} tentativa',
              'Lentidão: {n} tentativas',
            )
          : joy
          ? tr('Encoste o dedo e incline')
          : tr('Arraste o dedo aqui');
      final tp = s._textoDaDica(dica, size.width - 20);
      tp.paint(
        c,
        Offset((size.width - tp.width) / 2, 4 + h + abaixo / 2 - tp.height / 2),
      );
    }
    final b = s._base, d = s._dedo;
    if (b != null && d != null && s._camada == _Camada.nenhuma) {
      if (joy) {
        final r = s._raio;
        final (jx, jy) = s._vetor();
        c.drawCircle(
          b,
          r,
          Paint()..color = Colors.black.withValues(alpha: .18),
        );
        c.drawCircle(
          b,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = Colors.white.withValues(alpha: .4),
        );
        c.drawCircle(
          b + Offset(jx, jy) * r,
          r * .42,
          Paint()..color = Colors.white.withValues(alpha: .55),
        );
      } else {
        c.drawCircle(
          d,
          22,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = Colors.white.withValues(alpha: .3),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PinturaArea old) => true;
}
