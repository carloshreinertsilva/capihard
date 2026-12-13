import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../core/motor.dart';
import '../jogo/jogo.dart';
import '../jogo/pintura.dart';
import '../l10n/idioma.dart';
import '../servicos/estatisticas.dart';
import 'comum.dart';
import 'telas_menu.dart';

/// A introdução, na primeira vez: quatro cartões curtos, com "Pular" no
/// canto de cima. Ao terminar ou pular, o jogador vai para o menu (de onde
/// chega a tudo, inclusive à Loja).
class TelaIntroducao extends StatefulWidget {
  const TelaIntroducao({super.key, required this.jogo, this.deNovo = false});
  final Jogo jogo;

  /// Aberta pelos Ajustes: ao terminar, só volta.
  final bool deNovo;
  @override
  State<TelaIntroducao> createState() => _TelaIntroducaoState();
}

class _TelaIntroducaoState extends State<TelaIntroducao>
    with SingleTickerProviderStateMixin, TelaComNome {
  @override
  String get nomeDaTela => 'introducao';
  int _pagina = 0;
  late final Ticker _t;
  final _tempo = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    _t = createTicker((d) => _tempo.value = d.inMicroseconds / 1e6)..start();
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  List<(String, String)> get _paginas => [
    (
      tr('Encoste e incline'),
      tr(
        'Encoste o dedo em qualquer lugar da tela e incline: a Capi anda para onde você inclinar.',
      ),
    ),
    (
      tr('Espinho mata'),
      tr('Encostou num espinho, morreu. Calma: a Capi renasce na hora.'),
    ),
    (
      tr('A água salva'),
      tr(
        'Chegou na água, o ponto fica salvo e as laranjas pegas ficam guardadas.',
      ),
    ),
    (
      tr('Laranjas e ajuda'),
      tr(
        'Pegue todas as laranjas e chegue à água do topo. Morreu muitas vezes? Aparece a Ajuda.',
      ),
    ),
  ];

  Future<void> _fim() async {
    if (!widget.deNovo) {
      Estatisticas.evento('introducao_fim', {
        'passo': _pagina + 1,
        'success': _pagina == _paginas.length - 1,
      });
    }
    widget.jogo.progresso.introVista = true;
    await widget.jogo.salvar();
    if (!mounted) return;
    if (widget.deNovo) {
      Navigator.of(context).pop();
    } else {
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => TelaInicio(jogo: widget.jogo)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final (titulo, corpo) = _paginas[_pagina];
    final ultima = _pagina == _paginas.length - 1;
    return Scaffold(
      backgroundColor: Cores.fundo,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      texto('${_pagina + 1}/${_paginas.length}', opacidade: .7),
                      const Spacer(),
                      BotaoLeve(
                        tr('Pular'),
                        aoTocar: _fim,
                        rotulo: tr('Pular introdução'),
                      ),
                    ],
                  ),
                  Expanded(
                    child: ExcludeSemantics(
                      child: CustomPaint(
                        painter: _Desenho(_tempo, _pagina),
                        size: Size.infinite,
                      ),
                    ),
                  ),
                  Semantics(
                    container: true,
                    header: true,
                    child: texto(
                      titulo,
                      tamanho: 30,
                      peso: FontWeight.w700,
                      alinhar: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 8),
                  texto(
                    corpo,
                    tamanho: 18,
                    opacidade: .9,
                    alinhar: TextAlign.center,
                  ),
                  const SizedBox(height: 22),
                  Botao(
                    ultima ? tr('Começar') : tr('Próximo'),
                    cor: Cores.laranja,
                    sombra: const Color(0xFFA85D00),
                    grande: true,
                    aoTocar: ultima ? _fim : () => setState(() => _pagina++),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Desenho extends CustomPainter {
  _Desenho(this.t, this.pagina) : super(repaint: t);
  final ValueNotifier<double> t;
  final int pagina;

  @override
  void paint(Canvas c, Size s) {
    final tt = t.value,
        cx = s.width / 2,
        cy = s.height / 2,
        e = math.min(s.width, s.height) / 220;
    c.save();
    c.translate(cx, cy);
    c.scale(e);
    final areia = Paint()..color = Cores.areia;
    c.drawRRect(
      RRect.fromLTRBR(-100, -80, 100, 80, const Radius.circular(16)),
      areia,
    );
    switch (pagina) {
      case 0:
        final a = tt * 1.4, jx = math.cos(a) * .8, jy = math.sin(a) * .8;
        // anda em círculo: a vista segue a direção do passo
        final dx = -math.sin(a), dy = math.cos(a);
        desenharCapi(
          c,
          jx * 50,
          jy * 40 - 10,
          tt * 18,
          dx >= 0 ? 1 : -1,
          escala: 1.6,
          rumo: rumoDe(dx, dy, dx.abs() > dy.abs() ? Rumo.lado : Rumo.baixo),
          andando: true,
        );
        c.drawCircle(
          const Offset(0, 50),
          22,
          Paint()..color = Colors.black.withValues(alpha: .2),
        );
        c.drawCircle(
          Offset(jx * 22, 50 + jy * 22),
          9,
          Paint()..color = Colors.white.withValues(alpha: .8),
        );
      case 1:
        final x = math.sin(tt * 2) * 70;
        desenharEspinho(c, x, 0, tt * 3, escala: 1.5);
        desenharCapi(c, 0, 45, 0, 1, escala: 1.4, rumo: Rumo.cima);
      case 2:
        c.drawRect(
          const Rect.fromLTRB(-100, -20, 100, 20),
          Paint()..color = Cores.aguaSalva,
        );
        desenharCapi(
          c,
          math.sin(tt) * 40,
          0,
          tt * 10,
          math.cos(tt) >= 0 ? 1 : -1,
          escala: 1.5,
          rumo: Rumo.lado,
          andando: true,
        );
        desenharLaranja(c, -60, -55);
        desenharLaranja(c, 60, 55);
      default:
        c.drawRect(
          const Rect.fromLTRB(-100, -80, 100, -50),
          Paint()..color = Cores.agua,
        );
        for (final (x, y) in const [
          (-50.0, -10.0),
          (0.0, 20.0),
          (50.0, -10.0),
        ]) {
          desenharLaranja(c, x, y + math.sin(tt * 4 + x) * 2);
        }
        desenharCapi(c, 0, 60, tt * 18, 1, escala: 1.4, rumo: Rumo.cima);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(covariant _Desenho old) => old.pagina != pagina;
}
