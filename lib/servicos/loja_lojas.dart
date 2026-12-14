import 'dart:async';
import 'dart:io';

import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';

import '../core/progresso.dart';
import 'loja.dart';

ServicoLoja? criarLoja(Progresso p, Future<void> Function() salvar) =>
    Platform.isAndroid || Platform.isIOS ? LojaDoCelular(p, salvar) : null;

/// Google Play Billing no Android e StoreKit no iPhone (pelo
/// in_app_purchase, com os mesmos ids). As compras chegam pelo fluxo de
/// compras, inclusive as restauradas e as que terminaram com o jogo fechado.
/// Lições da revisão da Apple no CapiBlocks: a Loja aparece mesmo se a App
/// Store não responder, e "Restaurar compras" chama AppStore.sync().
class LojaDoCelular extends ServicoLoja {
  LojaDoCelular(
    super.progresso,
    super.salvar, {
    bool? android,
    Future<void> Function()? sincronizar,
  }) : _android = android ?? Platform.isAndroid,
       _sincronizar = sincronizar ?? _sincronizarAppStore;

  final bool _android;
  final Future<void> Function() _sincronizar;
  static Future<void> _sincronizarAppStore() => InAppPurchase.instance
      .getPlatformAddition<InAppPurchaseStoreKitPlatformAddition>()
      .sync();
  static const _esperaAppStore = Duration(seconds: 20);

  /// Quanto esperar pelos produtos: sem resposta, a tela oferece "Tentar de
  /// novo" em vez de ficar em "Conectando..." para sempre.
  static const limiteDaConsulta = Duration(seconds: 12);

  /// Quanto esperar pela restauração (a pessoa pode estar digitando a senha
  /// da conta). O que chegar depois é entregue do mesmo jeito.
  static const limiteDaRestauracao = Duration(minutes: 2);
  final _iap = InAppPurchase.instance;
  final _detalhes = <String, ProductDetails>{};
  final _esperando = <String, Completer<ResultadoCompra>>{};
  final _limites = <String, Timer>{};
  Set<String>? _restauradas;
  StreamSubscription<List<PurchaseDetails>>? _assinatura;
  Future<void> _fila = Future.value();
  Future<void>? _consulta;
  bool _consultouCompras = false;

  bool get _completa =>
      Produto.values.every((p) => _detalhes.containsKey(p.id));

  @override
  bool get existe => true;
  @override
  bool get disponivel => _detalhes.isNotEmpty;
  @override
  bool get carregando => _consulta != null;

  @override
  Future<void> iniciar() {
    if (_completa) return Future.value();
    return _consulta ??= _consultar().whenComplete(() {
      _consulta = null;
      notifyListeners();
    });
  }

  Future<void> _consultar() async {
    notifyListeners();
    _assinatura ??= _iap.purchaseStream.listen(
      (compras) => _fila = _fila.then((_) => _recebidas(compras)),
      onError: (Object _) {},
    );
    try {
      await _perguntar().timeout(limiteDaConsulta);
      // No Android, uma compra aprovada com o jogo fechado só aparece
      // perguntando. No iPhone isso pediria login à toa.
      // Só fica marcado se a consulta deu certo: com a rede oscilando na
      // abertura, a próxima vez tenta de novo.
      if (disponivel && _android && !_consultouCompras) {
        await _iap.restorePurchases().timeout(limiteDaConsulta);
        _consultouCompras = true;
      }
    } catch (_) {}
  }

  /// Os produtos que a loja devolver; uma resposta atrasada também vale.
  Future<void> _perguntar() async {
    if (!await _iap.isAvailable()) return;
    final r = await _iap.queryProductDetails({
      for (final p in Produto.values) p.id,
    });
    for (final d in r.productDetails) {
      _detalhes[d.id] = d;
    }
    notifyListeners();
  }

  @override
  String? preco(Produto p) => _detalhes[p.id]?.price ?? super.preco(p);

  @override
  Future<ResultadoCompra> comprar(Produto p) async {
    final r = await _comprar(p);
    // No Android, "item já comprado" chega como erro: quem já pagou (num
    // celular novo, por exemplo) recebe a compra em vez de "Nada foi
    // cobrado".
    if (r == ResultadoCompra.erro && _android) {
      await restaurar();
      if (progresso.compras.contains(p.id)) return ResultadoCompra.ok;
    }
    return r;
  }

  Future<ResultadoCompra> _comprar(Produto p) async {
    if (!_detalhes.containsKey(p.id)) await iniciar();
    final d = _detalhes[p.id];
    if (d == null) return ResultadoCompra.indisponivel;
    final espera = _esperando[p.id] = Completer<ResultadoCompra>();
    try {
      final foi = await _iap.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: d),
      );
      if (!foi) {
        _terminar(p.id, ResultadoCompra.erro);
      } else if (!_android && !espera.isCompleted) {
        _limites[p.id]?.cancel();
        _limites[p.id] = Timer(_esperaAppStore, () {
          if (identical(_esperando[p.id], espera)) {
            _terminar(p.id, ResultadoCompra.erro);
          }
        });
      }
    } catch (_) {
      _terminar(p.id, ResultadoCompra.erro);
    }
    return espera.future;
  }

  Future<int?>? _restaurando;

  @override
  bool get restaurando => _restaurando != null;

  /// Um segundo toque enquanto a primeira restauração corre espera por ela.
  @override
  Future<int?> restaurar() {
    final r = _restaurando ??= _restaurar().whenComplete(() {
      _restaurando = null;
      notifyListeners();
    });
    notifyListeners();
    return r;
  }

  Future<int?> _restaurar() async {
    try {
      if (_assinatura == null) await iniciar();
      _restauradas = <String>{};
      if (!_android) await _sincronizar().timeout(limiteDaRestauracao);
      await _iap.restorePurchases().timeout(limiteDaRestauracao);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      Future<void> f;
      do {
        f = _fila;
        await f;
      } while (!identical(f, _fila));
      return _restauradas!.length;
    } catch (_) {
      return null;
    } finally {
      _restauradas = null;
    }
  }

  Future<void> _recebidas(List<PurchaseDetails> compras) async {
    for (final c in compras) {
      try {
        await _processar(c);
      } catch (_) {
        _terminar(c.productID, ResultadoCompra.erro);
      }
    }
    notifyListeners();
  }

  static bool _pendente(PurchaseDetails c) =>
      c.status == PurchaseStatus.pending ||
      (c is GooglePlayPurchaseDetails &&
          c.billingClientPurchase.purchaseState ==
              PurchaseStateWrapper.pending);

  Future<void> _processar(PurchaseDetails c) async {
    final id = c.productID;
    if (id.isEmpty) {
      for (final k in _esperando.keys.toList()) {
        _terminar(
          k,
          c.status == PurchaseStatus.canceled
              ? ResultadoCompra.cancelada
              : ResultadoCompra.erro,
        );
      }
      return;
    }
    if (_pendente(c)) {
      _terminar(id, ResultadoCompra.pendente);
      return;
    }
    switch (c.status) {
      case PurchaseStatus.purchased || PurchaseStatus.restored:
        final p = Produto.porId(id);
        if (p != null) {
          _restauradas?.add(id);
          await entregar(p);
        }
        _terminar(id, ResultadoCompra.ok);
        if (c.pendingCompletePurchase) await _iap.completePurchase(c);
      case PurchaseStatus.canceled:
        _terminar(id, ResultadoCompra.cancelada);
        if (c.pendingCompletePurchase) await _iap.completePurchase(c);
      case PurchaseStatus.error:
        _terminar(id, ResultadoCompra.erro);
        if (c.pendingCompletePurchase) await _iap.completePurchase(c);
      case PurchaseStatus.pending:
        break;
    }
  }

  void _terminar(String id, ResultadoCompra r) {
    _limites.remove(id)?.cancel();
    final e = _esperando.remove(id);
    if (e != null && !e.isCompleted) e.complete(r);
  }

  @override
  void dispose() {
    _assinatura?.cancel();
    for (final t in _limites.values) {
      t.cancel();
    }
    super.dispose();
  }
}
