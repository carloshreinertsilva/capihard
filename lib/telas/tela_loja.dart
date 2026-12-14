import 'package:flutter/material.dart';

import '../jogo/jogo.dart';
import '../jogo/pintura.dart';
import '../l10n/idioma.dart';
import '../servicos/estatisticas.dart';
import '../servicos/loja.dart';
import '../testes/ponte.dart';
import 'comum.dart';

/// Mostra o resultado de "Restaurar compras" numa janela por cima de tudo
/// (lição da revisão da Apple: o aviso no rodapé ficava escondido).
Future<void> restaurarCompras(BuildContext context, Jogo jogo) async {
  if (jogo.loja.restaurando) return;
  final n = await jogo.loja.restaurar();
  if (!context.mounted) return;
  final msg = n == null
      ? tr(
          'Não deu para consultar suas compras agora. Confira a conexão e tente de novo.',
        )
      : n == 0
      ? tr('Nenhuma compra para restaurar nesta conta.')
      : trN(
          n,
          'Pronto! {n} compra restaurada.',
          'Pronto! {n} compras restauradas.',
        );
  await showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(tr('Restaurar compras')),
      content: Text(msg),
      actions: [
        FilledButton(onPressed: () => Navigator.pop(c), child: Text(tr('OK'))),
      ],
    ),
  );
}

/// A Loja: "Sem anúncios" e "Capi Pro", com "Restaurar compras" logo abaixo
/// do título. Aparece mesmo se a loja do celular ainda não respondeu.
class TelaLoja extends StatefulWidget {
  const TelaLoja({super.key, required this.jogo});
  final Jogo jogo;
  @override
  State<TelaLoja> createState() => _TelaLojaState();
}

class _TelaLojaState extends State<TelaLoja> with TelaComNome {
  @override
  String get nomeDaTela => 'loja';
  Produto? _comprando;

  ServicoLoja get loja => widget.jogo.loja;

  @override
  void initState() {
    super.initState();
    loja.addListener(_mudou);
    loja.iniciar();
    PonteDeTestes.instancia.comandos['apagarCompras'] = (_) {
      widget.jogo.progresso.compras.clear();
      widget.jogo.salvar();
      setState(() {});
      return true;
    };
  }

  void _mudou() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    loja.removeListener(_mudou);
    super.dispose();
  }

  Future<void> _comprar(Produto p) async {
    setState(() => _comprando = p);
    final r = await loja.comprar(p);
    Estatisticas.evento('compra', {'produto': p.name, 'resultado': r.name});
    if (!mounted) return;
    setState(() => _comprando = null);
    final msg = switch (r) {
      ResultadoCompra.ok => tr('Compra feita. Obrigado por apoiar a Capi!'),
      ResultadoCompra.pendente => tr(
        'Pagamento pendente. Assim que for aprovado, a compra chega sozinha.',
      ),
      ResultadoCompra.cancelada => null,
      ResultadoCompra.erro => tr(
        'A compra não foi concluída. Nada foi cobrado.',
      ),
      ResultadoCompra.indisponivel => tr(
        'A loja não respondeu. Tente de novo daqui a pouco.',
      ),
    };
    if (msg == null) return;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(msg),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(c),
            child: Text(tr('OK')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pr = widget.jogo.progresso;
    return TelaMenu(
      nome: 'loja',
      titulo: tr('Loja'),
      filhos: [
        Align(
          alignment: Alignment.centerLeft,
          child: Semantics(
            container: true,
            button: true,
            label: tr('Restaurar compras'),
            excludeSemantics: true,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Cores.laranja,
                side: const BorderSide(color: Cores.laranja, width: 2),
                minimumSize: const Size(0, 44),
                textStyle: kEstiloBase.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              onPressed: loja.restaurando
                  ? null
                  : () => restaurarCompras(context, widget.jogo),
              icon: const Icon(Icons.restore_rounded),
              label: Text(tr('Restaurar compras')),
            ),
          ),
        ),
        if (loja.carregando) ...[
          const SizedBox(height: 8),
          texto(tr('Conectando à loja...'), tamanho: 14, opacidade: .75),
        ],
        if (!loja.carregando && !loja.disponivel) ...[
          const SizedBox(height: 8),
          texto(
            [
              tr('A loja não respondeu.'),
              if (loja.preco(Produto.pro) != null)
                tr('Os preços abaixo são de referência.'),
            ].join(' '),
            tamanho: 14,
            opacidade: .75,
          ),
          BotaoLeve(tr('Tentar de novo'), aoTocar: loja.iniciar),
        ],
        const SizedBox(height: 14),
        _cartao(Produto.semAnuncios, tr('Sem anúncios'), [
          tr('Acaba o anúncio de intervalo entre as fases.'),
          tr('3 ajudas grátis por dia; depois, por anúncio.'),
        ], pr.semAnuncios),
        const SizedBox(height: 12),
        _cartao(Produto.pro, tr('Capi Pro'), [
          tr('Sem anúncio de intervalo.'),
          tr('Ajudas à vontade, sem anúncio.'),
          tr('Os visuais Noturna e Dourada.'),
        ], pr.pro),
        const SizedBox(height: 14),
        texto(
          tr(
            'Compras de uma vez só, sem assinatura. Elas voltam em outro aparelho com a mesma conta da loja, por "Restaurar compras".',
          ),
          tamanho: 13,
          opacidade: .7,
        ),
      ],
    );
  }

  Widget _cartao(Produto p, String nome, List<String> itens, bool tem) {
    final preco = loja.preco(p);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          texto(nome, tamanho: 21, peso: FontWeight.w700),
          const SizedBox(height: 6),
          for (final i in itens) texto('• $i', tamanho: 15, opacidade: .85),
          const SizedBox(height: 12),
          Botao(
            tem
                ? tr('Comprado')
                : (_comprando == p
                      ? tr('Comprando...')
                      : preco == null
                      ? tr('Comprar')
                      : tr('Comprar por {p}', {'p': preco})),
            rotulo: tem
                ? tr('{n}: comprado', {'n': nome})
                : preco == null
                ? tr('Comprar {n}', {'n': nome})
                : tr('Comprar {n} por {p}', {'n': nome, 'p': preco}),
            cor: Cores.laranja,
            sombra: const Color(0xFFA85D00),
            aoTocar: tem || _comprando != null ? null : () => _comprar(p),
          ),
        ],
      ),
    );
  }
}
