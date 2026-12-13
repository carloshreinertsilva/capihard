import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../core/progresso.dart';
import '../jogo/jogo.dart';
import '../jogo/pintura.dart';
import '../l10n/idioma.dart';
import '../servicos/estatisticas.dart';
import 'comum.dart';
import 'mais_jogos.dart';
import 'tela_introducao.dart';
import 'tela_loja.dart';

/// Ajustes: controle, sons, vibração, idioma, anúncios, compras e dados.
class TelaAjustes extends StatefulWidget {
  const TelaAjustes({super.key, required this.jogo});
  final Jogo jogo;
  @override
  State<TelaAjustes> createState() => _TelaAjustesState();
}

class _TelaAjustesState extends State<TelaAjustes> with TelaComNome {
  @override
  String get nomeDaTela => 'ajustes';
  String _versao = '';

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform()
        .then((i) {
          if (mounted) {
            setState(() => _versao = '${i.version} (${i.buildNumber})');
          }
        })
        .catchError((_) {});
  }

  Jogo get jogo => widget.jogo;
  Progresso get pr => jogo.progresso;

  void _mudar(VoidCallback f) {
    f();
    jogo.salvar();
    setState(() {});
  }

  Widget _rotulo(String s) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 6),
    child: texto(s, tamanho: 15, opacidade: .85),
  );

  /// Escolha entre opções; cada opção é um botão com "selecionado".
  Widget _seg<T>(
    String grupo,
    List<(T, String)> ops,
    T atual,
    ValueChanged<T> mudar,
  ) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: .3),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Wrap(
      children: [
        for (final (v, s) in ops)
          Semantics(
            container: true,
            button: true,
            selected: v == atual,
            label: '$grupo: $s',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => mudar(v),
              child: Container(
                constraints: const BoxConstraints(minHeight: 42),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: v == atual ? Cores.agua : null,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: texto(
                  s,
                  peso: FontWeight.w700,
                  cor: v == atual ? Cores.escuro : Cores.tinta,
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _simNao(String grupo, bool v, ValueChanged<bool> mudar) =>
      _seg(grupo, [(true, tr('Sim')), (false, tr('Não'))], v, mudar);

  @override
  Widget build(BuildContext context) {
    final idiomaAtual = pr.idioma ?? 'auto';
    return TelaMenu(
      nome: 'ajustes',
      titulo: tr('Ajustes'),
      filhos: [
        _rotulo(tr('Controle')),
        _seg(
          tr('Controle'),
          [
            (Controle.joystick, tr('Joystick')),
            (Controle.arrasto, tr('Arrastar')),
          ],
          pr.controle,
          (v) => _mudar(() => pr.controle = v),
        ),
        if (pr.controle == Controle.joystick) ...[
          _rotulo(tr('Tamanho do joystick')),
          _seg(
            tr('Tamanho do joystick'),
            [(0, tr('Pequeno')), (1, tr('Médio')), (2, tr('Grande'))],
            pr.joystick,
            (v) => _mudar(() => pr.joystick = v),
          ),
        ] else ...[
          _rotulo(tr('Sensibilidade do arrasto')),
          _seg(
            tr('Sensibilidade do arrasto'),
            [(1.0, tr('Normal')), (1.2, tr('Alta')), (1.5, tr('Muito alta'))],
            pr.sensibilidade,
            (v) => _mudar(() => pr.sensibilidade = v),
          ),
        ],
        _rotulo(tr('Sons')),
        _simNao(tr('Sons'), pr.som, (v) => _mudar(() => jogo.mudarSom(v))),
        _rotulo(tr('Música')),
        _simNao(
          tr('Música'),
          pr.musica,
          (v) => _mudar(() => jogo.mudarMusica(v)),
        ),
        _rotulo(tr('Vibrar ao morrer')),
        _simNao(
          tr('Vibrar ao morrer'),
          pr.vibrar,
          (v) => _mudar(() => pr.vibrar = v),
        ),
        _rotulo(tr('Marcas onde a Capi morreu')),
        _simNao(
          tr('Marcas onde a Capi morreu'),
          pr.marcas,
          (v) => _mudar(() => pr.marcas = v),
        ),
        _rotulo(tr('Idioma')),
        _seg(
          tr('Idioma'),
          [
            ('auto', tr('Do celular')),
            ('pt', 'Português'),
            ('en', 'English'),
            ('es', 'Español'),
          ],
          idiomaAtual,
          (v) => _mudar(() => jogo.mudarIdioma(v == 'auto' ? null : v)),
        ),
        if (Estatisticas.existe) ...[
          _rotulo(tr('Estatísticas de uso')),
          _simNao(
            tr('Estatísticas de uso'),
            pr.estatisticas,
            (v) => _mudar(() => jogo.mudarEstatisticas(v)),
          ),
          const SizedBox(height: 4),
          texto(
            tr('Anônimas: ajudam a achar as fases em que as pessoas travam.'),
            tamanho: 13,
            opacidade: .7,
          ),
        ],
        _rotulo(tr('Anúncios')),
        texto(jogo.situacaoAnuncios(), tamanho: 14, opacidade: .8),
        if (jogo.anuncios.privacidadeNecessaria) ...[
          const SizedBox(height: 8),
          BotaoLeve(
            tr('Privacidade dos anúncios'),
            icone: Icons.privacy_tip_rounded,
            aoTocar: jogo.anuncios.mostrarPrivacidade,
          ),
        ],
        if (jogo.loja.existe) ...[
          _rotulo(tr('Compras')),
          BotaoLeve(
            tr('Restaurar compras'),
            icone: Icons.restore_rounded,
            rotulo: tr(
              'Restaurar compras: traz de volta o que você já comprou',
            ),
            aoTocar: jogo.loja.restaurando
                ? null
                : () => restaurarCompras(context, jogo).then((_) {
                    if (mounted) setState(() {});
                  }),
          ),
          const SizedBox(height: 4),
          texto(
            tr('Traz de volta o que você já comprou.'),
            tamanho: 13,
            opacidade: .7,
          ),
        ],
        _rotulo(tr('Mais')),
        BotaoLeve(
          rotuloMaisJogos(jogo),
          icone: Icons.sports_esports_rounded,
          aoTocar: () => abrirMaisJogos(context, jogo),
        ),
        const SizedBox(height: 10),
        BotaoLeve(
          tr('Ver a introdução de novo'),
          icone: Icons.school_rounded,
          aoTocar: () => abrir(
            context,
            TelaIntroducao(jogo: jogo, deNovo: true),
            depois: voltouParaFrente,
          ),
        ),
        const SizedBox(height: 10),
        BotaoLeve(
          tr('Política de privacidade'),
          icone: Icons.policy_rounded,
          aoTocar: () =>
              abrir(context, const TelaPrivacidade(), depois: voltouParaFrente),
        ),
        const SizedBox(height: 10),
        BotaoLeve(
          tr('Apagar progresso'),
          icone: Icons.delete_outline_rounded,
          aoTocar: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (c) => AlertDialog(
                title: Text(tr('Apagar progresso?')),
                content: Text(
                  tr(
                    'Apaga as fases vencidas, as laranjas, os visuais comprados com laranjas e as mortes. As compras da loja continuam.',
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: Text(tr('Cancelar')),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(tr('Apagar')),
                  ),
                ],
              ),
            );
            if (ok == true) _mudar(pr.apagarJogo);
          },
        ),
        const SizedBox(height: 18),
        texto(
          'CapiHard $_versao · CHS TECH',
          tamanho: 13,
          opacidade: .6,
          alinhar: TextAlign.center,
        ),
      ],
    );
  }
}

/// A política de privacidade, dentro do jogo (também publicada no site).
class TelaPrivacidade extends StatefulWidget {
  const TelaPrivacidade({super.key});
  @override
  State<TelaPrivacidade> createState() => _TelaPrivacidadeState();
}

class _TelaPrivacidadeState extends State<TelaPrivacidade> with TelaComNome {
  @override
  String get nomeDaTela => 'privacidade';

  @override
  Widget build(BuildContext context) => TelaMenu(
    nome: 'privacidade',
    titulo: tr('Política de privacidade'),
    filhos: [
      for (final p in [
        tr(
          'O CapiHard é feito pela CHS CONSULTORIA LTDA (CHS TECH). Não pedimos cadastro, nome, e-mail nem localização.',
        ),
        tr(
          'Seu progresso, suas laranjas e seus ajustes ficam guardados só neste aparelho.',
        ),
        tr(
          'Os anúncios são do Google AdMob. Na Europa, o Google pede seu consentimento antes; no iPhone os anúncios não são personalizados e o jogo não rastreia você. O AdMob pode coletar dados do aparelho para mostrar e medir os anúncios, conforme a política do Google.',
        ),
        tr(
          'O Google Firebase Analytics registra de forma anônima como o jogo é usado (fases, mortes, ajudas, telas abertas, modelo do aparelho e país), para sabermos o que melhorar. Isso não serve para personalizar anúncios. Dá para desligar em Ajustes → Estatísticas de uso.',
        ),
        tr(
          'As compras passam pela Google Play ou pela App Store; nós não recebemos os dados do seu pagamento.',
        ),
        tr('Dúvidas: contato@chstech.dev.br'),
      ]) ...[texto(p, opacidade: .9), const SizedBox(height: 12)],
    ],
  );
}
