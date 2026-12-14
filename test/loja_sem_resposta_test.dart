import 'dart:async';

import 'package:capihard/core/progresso.dart';
import 'package:capihard/servicos/loja.dart';
import 'package:capihard/servicos/loja_lojas.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';

/// Uma App Store de mentira, que responde, se cala ou demora.
class _AppStore extends InAppPurchasePlatform {
  final fluxo = StreamController<List<PurchaseDetails>>.broadcast();
  Completer<ProductDetailsResponse>? trava;
  var consultas = 0;
  var daConta = <String>[];

  ProductDetailsResponse get tudo => ProductDetailsResponse(
    productDetails: [
      for (final p in Produto.values)
        ProductDetails(
          id: p.id,
          title: p.id,
          description: '',
          price: r'$1.99',
          rawPrice: 1.99,
          currencyCode: 'USD',
        ),
    ],
    notFoundIDs: [],
  );

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => fluxo.stream;
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async {
    consultas++;
    return trava?.future ?? tudo;
  }

  @override
  Future<void> restorePurchases({String? applicationUserName}) async =>
      fluxo.add([
        for (final id in daConta)
          PurchaseDetails(
            purchaseID: '1',
            productID: id,
            status: PurchaseStatus.restored,
            transactionDate: '0',
            verificationData: PurchaseVerificationData(
              localVerificationData: '',
              serverVerificationData: '',
              source: 'teste',
            ),
          ),
      ]);
  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {}
}

/// O que o revisor da Apple encontra quando a App Store demora, se cala ou
/// responde (rejeições 2.1(b) e 3.1.1 do CapiBlocks).
void main() {
  late _AppStore apple;
  late Progresso p;
  setUpAll(() {
    // O primeiro acesso registra o plugin de verdade, que precisa de um
    // celular: aqui ele acontece fazendo de conta que é Windows.
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    InAppPurchase.instance;
    debugDefaultTargetPlatformOverride = null;
  });
  setUp(() {
    apple = _AppStore();
    InAppPurchasePlatform.instance = apple;
    p = Progresso();
  });

  LojaDoCelular loja({Future<void> Function()? sincronizar}) => LojaDoCelular(
    p,
    () async {},
    android: false,
    sincronizar: sincronizar ?? () async {},
  );

  testWidgets('a App Store calada não prende a Loja nem a compra', (t) async {
    apple.trava = Completer();
    final l = loja();
    unawaited(l.iniciar());
    await t.pump();
    expect(l.carregando, isTrue);
    await t.pump(LojaDoCelular.limiteDaConsulta);
    expect(l.carregando, isFalse);
    expect(l.disponivel, isFalse);

    // Comprar pergunta de novo e desiste com um aviso.
    ResultadoCompra? r;
    unawaited(l.comprar(Produto.pro).then((x) => r = x));
    await t.pump();
    expect(apple.consultas, 2);
    await t.pump(LojaDoCelular.limiteDaConsulta);
    expect(r, ResultadoCompra.indisponivel);

    // A resposta atrasada ainda vale.
    apple.trava!.complete(apple.tudo);
    await t.pump();
    expect(l.disponivel, isTrue);
    expect(l.preco(Produto.pro), r'$1.99');
  });

  testWidgets('restaurar entrega e conta o que a conta comprou', (t) async {
    apple.daConta = [IdsCompra.semAnuncios, IdsCompra.pro];
    var sincronizou = 0;
    final l = loja(sincronizar: () async => sincronizou++);
    int? n;
    unawaited(l.restaurar().then((x) => n = x));
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    expect(sincronizou, 1);
    expect(n, 2);
    expect(p.compras, {IdsCompra.semAnuncios, IdsCompra.pro});
  });

  testWidgets('restaurar sem resposta, ou com o login cancelado, avisa', (
    t,
  ) async {
    Object? n = 'nada';
    final calada = loja(sincronizar: () => Completer<void>().future);
    unawaited(calada.restaurar().then((x) => n = x));
    await t.pump();
    expect(calada.restaurando, isTrue);
    await t.pump(LojaDoCelular.limiteDaRestauracao);
    expect(n, isNull);
    expect(calada.restaurando, isFalse);

    n = 'nada';
    final cancelada = loja(sincronizar: () async => throw Exception());
    unawaited(cancelada.restaurar().then((x) => n = x));
    await t.pump();
    expect(n, isNull);
  });

  testWidgets('a conta sem compras devolve zero', (t) async {
    int? n;
    unawaited(loja().restaurar().then((x) => n = x));
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    expect(n, 0);
  });
}
