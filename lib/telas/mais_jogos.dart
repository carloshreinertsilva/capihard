import 'package:flutter/material.dart';

import '../core/mais_jogos.dart';
import '../jogo/jogo.dart';
import '../jogo/pintura.dart';
import '../l10n/idioma.dart';
import '../servicos/estatisticas.dart';
import 'comum.dart';

String fraseDoJogo(JogoCapi j) => switch (j) {
  JogoCapi.capiblocks => tr('Encaixe blocos, faça combos e desafie os amigos'),
  JogoCapi.capifind => tr('Ache as capivaras usando só a lógica'),
  JogoCapi.capiwisp => tr('Uma lagoa nova por dia, igual para todo mundo'),
};

/// O nome do botão: sem outro jogo na loja (o iPhone, por enquanto), a folha
/// só tem as redes.
String rotuloMaisJogos(Jogo jogo) =>
    jogo.outrosJogos.isEmpty ? tr('Siga o Capi') : tr('Mais jogos');

/// Carrega os ícones antes, para a folha e o convite não abrirem com buracos.
void prepararMaisJogos(BuildContext context, Jogo jogo) {
  for (final j in jogo.outrosJogos) {
    precacheImage(AssetImage(j.icone), context);
  }
}

/// A folha "Já conhece nossos outros jogos?", com as redes embaixo.
Future<void> abrirMaisJogos(BuildContext context, Jogo jogo) {
  Estatisticas.evento('mais_jogos_visto', {'jogo': 'todos', 'onde': 'menu'});
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Color.alphaBlend(Cores.painel, Cores.fundo),
    constraints: const BoxConstraints(maxWidth: 480),
    builder: (_) => _Folha(jogo: jogo),
  );
}

/// Abre o link fora do jogo; avisa se o aparelho não conseguir.
Future<void> _abrirLink(BuildContext context, Jogo jogo, Uri link) async {
  if (await jogo.abrirLink(link) || !context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      content: Text(tr('Não foi possível abrir o link.')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('OK'))),
      ],
    ),
  );
}

class _Folha extends StatelessWidget {
  const _Folha({required this.jogo});
  final Jogo jogo;

  @override
  Widget build(BuildContext context) {
    final outros = jogo.outrosJogos;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (outros.isNotEmpty) ...[
              _titulo(tr('Já conhece nossos outros jogos?'), 23),
              const SizedBox(height: 14),
              for (final j in outros) ...[
                Row(
                  children: [
                    Expanded(child: _Apresentacao(j)),
                    const SizedBox(width: 10),
                    Botao(
                      tr('Baixar'),
                      rotulo: '${j.nome}: ${tr('Baixar')}',
                      cor: Cores.laranja,
                      sombra: const Color(0xFFA85D00),
                      aoTocar: () {
                        jogo.tocouNoJogo(j, onde: 'menu');
                        _abrirLink(context, jogo, j.link(iphone: jogo.iphone));
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
            ],
            _titulo(tr('Siga o Capi'), outros.isEmpty ? 23 : 18),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final (i, (nome, icone, link)) in [
                  ('Instagram', Icons.photo_camera_rounded, kInstagram),
                  ('TikTok', Icons.music_note_rounded, kTikTok),
                ].indexed) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(
                    child: BotaoLeve(
                      nome,
                      icone: icone,
                      aoTocar: () {
                        Estatisticas.evento('mais_jogos_toque', {
                          'jogo': nome.toLowerCase(),
                          'onde': 'menu',
                        });
                        _abrirLink(context, jogo, link);
                      },
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            BotaoLeve(tr('Fechar'), aoTocar: () => Navigator.of(context).pop()),
          ],
        ),
      ),
    );
  }

  Widget _titulo(String s, double tamanho) => Semantics(
    container: true,
    header: true,
    child: texto(s, tamanho: tamanho, peso: FontWeight.w700),
  );
}

/// Ícone, nome e frase de um jogo.
class _Apresentacao extends StatelessWidget {
  const _Apresentacao(this.j);
  final JogoCapi j;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: '${j.nome}. ${fraseDoJogo(j)}',
    excludeSemantics: true,
    child: Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.asset(j.icone, width: 56, height: 56),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              texto(j.nome, tamanho: 17, peso: FontWeight.w700),
              texto(fraseDoJogo(j), tamanho: 13, opacidade: .8),
            ],
          ),
        ),
      ],
    ),
  );
}

/// O convite de um jogo só, dentro do cartão de vitória. [aoFechar] tira o
/// convite da tela depois de qualquer uma das respostas.
class CartaoConvite extends StatelessWidget {
  const CartaoConvite({
    super.key,
    required this.jogo,
    required this.outro,
    required this.aoFechar,
  });
  final Jogo jogo;
  final JogoCapi outro;
  final VoidCallback aoFechar;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        texto(
          tr('Já conhece nossos outros jogos?'),
          tamanho: 14,
          opacidade: .8,
        ),
        const SizedBox(height: 8),
        _Apresentacao(outro),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: BotaoLeve(
                tr('Agora não'),
                aoTocar: () {
                  jogo.recusouConvite(outro);
                  aoFechar();
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Botao(
                tr('Conhecer'),
                rotulo: '${tr('Conhecer')}: ${outro.nome}',
                aoTocar: () {
                  jogo.tocouNoJogo(outro, onde: 'resultado');
                  _abrirLink(context, jogo, outro.link(iphone: jogo.iphone));
                  aoFechar();
                },
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
