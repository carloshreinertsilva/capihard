import 'package:flutter/material.dart';

import '../jogo/pintura.dart';
import '../servicos/estatisticas.dart';
import '../testes/ponte.dart';

const kEstiloBase = TextStyle(fontFamily: 'Fredoka', color: Cores.tinta);

/// Botão claro com sombra (o padrão do jogo).
class Botao extends StatelessWidget {
  const Botao(
    this.texto, {
    super.key,
    required this.aoTocar,
    this.cor = Cores.tinta,
    this.sombra = const Color(0xFFB9AD90),
    this.sub,
    this.grande = false,
    this.icone,
    this.rotulo,
  });
  final String texto;
  final String? sub;
  final VoidCallback? aoTocar;
  final Color cor, sombra;
  final bool grande;
  final IconData? icone;

  /// Rótulo de acessibilidade (padrão: o texto, mais o subtítulo).
  final String? rotulo;

  @override
  Widget build(BuildContext context) {
    final ativo = aoTocar != null;
    return Semantics(
      container: true,
      button: true,
      enabled: ativo,
      label: rotulo ?? (sub == null ? texto : '$texto · $sub'),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: aoTocar,
        child: Container(
          constraints: BoxConstraints(minHeight: grande ? 68 : 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: ativo ? cor : Colors.white.withValues(alpha: .1),
            borderRadius: BorderRadius.circular(16),
            boxShadow: ativo
                ? [BoxShadow(color: sombra, offset: const Offset(0, 4))]
                : null,
          ),
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icone != null) ...[
                    Icon(
                      icone,
                      color: ativo ? Cores.escuro : Colors.white54,
                      size: grande ? 30 : 22,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      texto,
                      textAlign: TextAlign.center,
                      style: kEstiloBase.copyWith(
                        color: ativo ? Cores.escuro : Colors.white54,
                        fontWeight: FontWeight.w700,
                        fontSize: grande ? 28 : 17,
                        height: 1.05,
                      ),
                    ),
                  ),
                ],
              ),
              if (sub != null)
                Text(
                  sub!,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: kEstiloBase.copyWith(
                    color: Cores.escuro.withValues(alpha: .8),
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Botão transparente (ações secundárias).
class BotaoLeve extends StatelessWidget {
  const BotaoLeve(
    this.texto, {
    super.key,
    required this.aoTocar,
    this.icone,
    this.rotulo,
  });
  final String texto;
  final VoidCallback? aoTocar;
  final IconData? icone;
  final String? rotulo;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    enabled: aoTocar != null,
    label: rotulo ?? texto,
    excludeSemantics: true,
    child: GestureDetector(
      onTap: aoTocar,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .13),
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icone != null) ...[
              Icon(icone, color: Cores.tinta, size: 20),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                texto,
                textAlign: TextAlign.center,
                style: kEstiloBase.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Botão redondo de ícone (voltar, pausar), sempre com rótulo.
class BotaoIcone extends StatelessWidget {
  const BotaoIcone(
    this.icone, {
    super.key,
    required this.rotulo,
    required this.aoTocar,
    this.lado = 44,
  });
  final IconData icone;
  final String rotulo;
  final VoidCallback aoTocar;
  final double lado;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: rotulo,
    excludeSemantics: true,
    child: GestureDetector(
      onTap: aoTocar,
      child: Container(
        width: lado,
        height: lado,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .13),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icone, color: Cores.tinta),
      ),
    ),
  );
}

/// Esqueleto das telas de menu: título com voltar e conteúdo rolável.
class TelaMenu extends StatefulWidget {
  const TelaMenu({
    super.key,
    required this.nome,
    required this.titulo,
    required this.filhos,
    this.acao,
  });
  final String nome;
  final String titulo;
  final List<Widget> filhos;
  final Widget? acao;

  @override
  State<TelaMenu> createState() => _TelaMenuState();
}

class _TelaMenuState extends State<TelaMenu> {
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Cores.fundo,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Row(
                children: [
                  BotaoIcone(
                    Icons.arrow_back_rounded,
                    rotulo: tituloVoltar(),
                    aoTocar: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Semantics(
                      container: true,
                      header: true,
                      child: Text(
                        widget.titulo,
                        style: kEstiloBase.copyWith(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
                  ?widget.acao,
                ],
              ),
              const SizedBox(height: 12),
              ...widget.filhos,
            ],
          ),
        ),
      ),
    ),
  );
}

/// Nome do botão de voltar (traduzido em quem chama; aqui só o padrão).
String Function() tituloVoltar = () => 'Voltar';

/// Marca a tela da frente para os testes do navegador.
mixin TelaComNome<T extends StatefulWidget> on State<T> {
  String get nomeDaTela;

  @override
  void initState() {
    super.initState();
    PonteDeTestes.instancia.tela = nomeDaTela;
    // A partida conta com level_start.
    if (nomeDaTela != 'partida') {
      Estatisticas.evento('screen_open', {'screen': nomeDaTela});
    }
  }

  /// Chamado quando a tela volta para a frente (depois de um pop).
  void voltouParaFrente() => PonteDeTestes.instancia.tela = nomeDaTela;
}

Text texto(
  String s, {
  double tamanho = 16,
  FontWeight peso = FontWeight.w400,
  double opacidade = 1,
  TextAlign? alinhar,
  Color? cor,
}) => Text(
  s,
  textAlign: alinhar,
  style: kEstiloBase.copyWith(
    fontSize: tamanho,
    fontWeight: peso,
    color: (cor ?? Cores.tinta).withValues(alpha: opacidade),
  ),
);

/// Abre uma tela e, ao voltar, chama [depois].
Future<void> abrir(
  BuildContext context,
  Widget tela, {
  VoidCallback? depois,
}) async {
  await Navigator.of(context).push(
    PageRouteBuilder<void>(
      pageBuilder: (_, _, _) => tela,
      transitionsBuilder: (_, a, _, w) => FadeTransition(opacity: a, child: w),
      transitionDuration: const Duration(milliseconds: 160),
    ),
  );
  depois?.call();
}
