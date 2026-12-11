import 'package:flutter/foundation.dart';

import '../core/progresso.dart';
import '../l10n/idioma.dart';
import 'loja_stub.dart' if (dart.library.io) 'loja_lojas.dart' as impl;

enum ResultadoCompra { ok, cancelada, pendente, erro, indisponivel }

/// O que se compra com dinheiro. Ambas são compras de uma vez só
/// (restauráveis).
enum Produto {
  semAnuncios(IdsCompra.semAnuncios, 'R\$ 9,90'),
  pro(IdsCompra.pro, 'R\$ 19,90');

  const Produto(this.id, this.precoBase);
  final String id;

  /// Preço mostrado enquanto a loja do celular não responde (só em
  /// português: fora do Brasil o botão diz só "Comprar").
  final String precoBase;

  static Produto? porId(String id) {
    for (final p in values) {
      if (p.id == id) return p;
    }
    return null;
  }
}

/// Vende os [Produto]s e entrega no [Progresso]. Google Play no Android, App
/// Store no iPhone, simulada nos testes do navegador, nenhuma na web.
abstract class ServicoLoja extends ChangeNotifier {
  ServicoLoja(this.progresso, this.salvar);
  final Progresso progresso;
  final Future<void> Function() salvar;

  /// Este aparelho tem loja (mesmo que ainda não tenha respondido): o botão
  /// da Loja aparece sempre, desde a primeira tela.
  bool get existe;

  /// Os produtos chegaram da loja (preços na moeda do jogador).
  bool get disponivel;

  bool get carregando => false;

  Future<void> iniciar();

  /// O preço na moeda do jogador, ou nulo enquanto a loja não responde e o
  /// jogo não está em português.
  String? preco(Produto p) => Lingua.idioma == Idioma.pt ? p.precoBase : null;

  /// "Restaurar compras" em andamento (o botão espera).
  bool get restaurando => false;
  Future<ResultadoCompra> comprar(Produto p);

  /// Traz de volta as compras desta conta: quantas, ou nulo se a loja não
  /// pôde ser consultada.
  Future<int?> restaurar();

  Future<void> entregar(Produto p) async {
    if (progresso.compras.add(p.id)) await salvar();
    notifyListeners();
  }

  static ServicoLoja? lojas(Progresso p, Future<void> Function() salvar) =>
      impl.criarLoja(p, salvar);
}

/// A versão web: não vende nada (o botão da Loja não aparece).
class SemLoja extends ServicoLoja {
  SemLoja(super.progresso, super.salvar);
  @override
  bool get existe => false;
  @override
  bool get disponivel => false;
  @override
  Future<void> iniciar() async {}
  @override
  Future<ResultadoCompra> comprar(Produto p) async =>
      ResultadoCompra.indisponivel;
  @override
  Future<int?> restaurar() async => null;
}

/// Testes do navegador: toda compra passa na hora; restaurar devolve o que
/// a "conta" comprou (mesmo depois de apagar o jogo do aparelho).
class LojaDeTeste extends ServicoLoja {
  LojaDeTeste(super.progresso, super.salvar);

  /// O que esta conta de teste já comprou.
  final conta = <String>{};

  @override
  bool get existe => true;
  @override
  bool get disponivel => true;
  @override
  Future<void> iniciar() async {}

  /// Uma loja que respondeu: sempre com preço, em qualquer idioma.
  @override
  String preco(Produto p) => p.precoBase;

  @override
  Future<ResultadoCompra> comprar(Produto p) async {
    conta.add(p.id);
    await entregar(p);
    return ResultadoCompra.ok;
  }

  @override
  Future<int?> restaurar() async {
    for (final id in conta) {
      await entregar(Produto.porId(id)!);
    }
    return conta.length;
  }
}
