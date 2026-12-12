import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../jogo/pintura.dart';
import '../l10n/idioma.dart';
import 'comum.dart';

/// A tela de abertura enquanto o jogo carrega: o lago do menu, o nome em
/// cima e uma barra de carregamento embaixo, que vai ao fim quando o jogo
/// está pronto ([pronto]). Se o carregamento falhar, avisa e oferece tentar
/// de novo em vez de ficar parada.
class Abertura extends StatelessWidget {
  const Abertura({
    super.key,
    this.erro = false,
    this.aoTentarDeNovo,
    this.pronto,
  });

  final bool erro;
  final VoidCallback? aoTentarDeNovo;

  /// Fica verdadeiro quando o jogo carregou: a barra corre até o fim.
  final ValueListenable<bool>? pronto;

  static const imagem = 'assets/menu/lago.webp';

  @override
  Widget build(BuildContext context) {
    final margens = MediaQuery.paddingOf(context);
    return ColoredBox(
      color: Cores.fundo,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            imagem,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
            frameBuilder: (context, child, quadro, sincrona) => sincrona
                ? child
                : AnimatedOpacity(
                    opacity: quadro == null ? 0 : 1,
                    duration: const Duration(milliseconds: 300),
                    child: child,
                  ),
          ),
          // Sombra atrás do nome e da barra, para os dois se lerem na arte.
          const Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 280,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xB30F3B3A), Color(0x000F3B3A)],
                ),
              ),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 240,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x000F3B3A), Color(0xE60F3B3A)],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: margens.top + 36,
            child: Semantics(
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
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: margens.bottom + 40,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: erro
                      ? _Erro(aoTentarDeNovo: aoTentarDeNovo)
                      : _BarraDeCarregamento(pronto: pronto),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Sem sombra borrada: ela atrasa a primeira imagem do app.
  static Widget _logo(String s, Color cor, double giro) => Transform.rotate(
    angle: giro,
    child: Text(
      s,
      textAlign: TextAlign.center,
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

/// Enche até 90% enquanto o jogo carrega (rápido no começo, depois mais
/// devagar) e corre até 100% quando [pronto] diz que acabou.
class _BarraDeCarregamento extends StatefulWidget {
  const _BarraDeCarregamento({this.pronto});
  final ValueListenable<bool>? pronto;

  @override
  State<_BarraDeCarregamento> createState() => _BarraDeCarregamentoState();
}

class _BarraDeCarregamentoState extends State<_BarraDeCarregamento>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(vsync: this);

  @override
  void initState() {
    super.initState();
    widget.pronto?.addListener(_mudou);
    _mudou();
  }

  void _mudou() {
    if (widget.pronto?.value ?? false) {
      _anim.animateTo(
        1,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    } else {
      _anim.animateTo(
        .9,
        duration: const Duration(milliseconds: 2400),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    widget.pronto?.removeListener(_mudou);
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _anim,
    builder: (context, _) {
      final p = _anim.value;
      final pct = '${(p * 100).round()}%';
      final estilo = kEstiloBase.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w600,
      );
      return Semantics(
        label: tr('Carregando'),
        value: pct,
        child: ExcludeSemantics(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text(tr('Carregando'), style: estilo),
                  const Spacer(),
                  Text(pct, style: estilo),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                height: 20,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: const Color(0x66000000),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0x55FFFFFF),
                    width: 1.5,
                  ),
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: p.clamp(.04, 1),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(7),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFF7A1F), Color(0xFFFFC24D)],
                        ),
                      ),
                      foregroundDecoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(7),
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x66FFFFFF), Color(0x00FFFFFF)],
                          stops: [0, .6],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _Erro extends StatelessWidget {
  const _Erro({this.aoTentarDeNovo});
  final VoidCallback? aoTentarDeNovo;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
    decoration: BoxDecoration(
      color: Cores.painel,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          tr('Ops! O jogo não conseguiu abrir.'),
          textAlign: TextAlign.center,
          style: kEstiloBase.copyWith(fontSize: 18),
        ),
        const SizedBox(height: 16),
        Botao(
          tr('Tentar de novo'),
          aoTocar: aoTentarDeNovo,
          cor: Cores.laranja,
          sombra: const Color(0xFFA85D00),
        ),
      ],
    ),
  );
}
