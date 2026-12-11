import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../l10n/idioma.dart';
import 'anuncios.dart';

ServicoAnuncios? criarAdMob() =>
    (Platform.isAndroid || Platform.isIOS) && IdsAdMob.ligado ? AdMob() : null;

/// Ids do AdMob. Em depuração (ou com --dart-define=ADMOB_TEST=true) usa os
/// ids de teste do Google, que mostram "Test Ad"; na versão de lançamento,
/// os de verdade. Sem ids, não haveria anúncio nenhum (ajudas de graça).
abstract final class IdsAdMob {
  static const _forcarTeste = bool.fromEnvironment('ADMOB_TEST');
  static bool get teste => kDebugMode || _forcarTeste;
  static bool get _ios => Platform.isIOS;

  static const _testeRecompensadoAndroid =
      'ca-app-pub-3940256099942544/5224354917';
  static const _testeIntervaloAndroid =
      'ca-app-pub-3940256099942544/1033173712';
  static const _testeRecompensadoIos = 'ca-app-pub-3940256099942544/1712485313';
  static const _testeIntervaloIos = 'ca-app-pub-3940256099942544/4411468910';

  // Conta pub-2477171262502738; apps CapiHard ~2053073294 (Android) e
  // ~8811274522 (iOS), criados em 10/12/2026.
  static const recompensadoAndroid = 'ca-app-pub-2477171262502738/1982976444';
  static const intervaloAndroid = 'ca-app-pub-2477171262502738/4592827910';
  static const recompensadoIos = 'ca-app-pub-2477171262502738/9945226941';
  static const intervaloIos = 'ca-app-pub-2477171262502738/7898803050';

  static bool get ligado =>
      teste ||
      (_ios ? recompensadoIos.isNotEmpty : recompensadoAndroid.isNotEmpty);
  static String get recompensado => teste
      ? (_ios ? _testeRecompensadoIos : _testeRecompensadoAndroid)
      : (_ios ? recompensadoIos : recompensadoAndroid);
  static String get intervalo => teste
      ? (_ios ? _testeIntervaloIos : _testeIntervaloAndroid)
      : (_ios ? intervaloIos : intervaloAndroid);
}

/// Anúncios do Google AdMob. Primeiro a mensagem de consentimento do Google
/// (onde a lei exige), depois um recompensado e um intervalo sempre
/// carregados. No iPhone os anúncios não são personalizados: o jogo não
/// rastreia ninguém, então não pede a permissão de rastreamento da Apple.
class AdMob extends ServicoAnuncios {
  static const _validade = Duration(minutes: 55);
  static const _esperaVideo = Duration(seconds: 8);

  bool _pode = false, _iniciado = false, _privacidade = false;

  /// A consulta do consentimento falhou (sem internet na hora, ou mensagem
  /// não publicada no AdMob). Lição do Wisp: nesse caso o jogo segue com
  /// anúncios não personalizados, em vez de ficar sem anúncio nenhum.
  bool _consultaFalhou = false;
  RewardedAd? _rec;
  DateTime? _recEm;
  Completer<void>? _carregandoRec;
  InterstitialAd? _int;
  DateTime? _intEm;
  bool _carregandoInt = false;

  AdRequest get _pedido =>
      AdRequest(nonPersonalizedAds: Platform.isIOS || _consultaFalhou);

  @override
  bool get temAnuncios => true;

  @override
  bool get privacidadeNecessaria => _privacidade;

  @override
  Future<void> iniciar() async {
    await _depoisDoConsentimento();
    final feito = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => ConsentForm.loadAndShowConsentFormIfRequired((_) {
        if (!feito.isCompleted) feito.complete();
      }),
      (_) {
        _consultaFalhou = true;
        if (!feito.isCompleted) feito.complete();
      },
    );
    await feito.future;
    await _depoisDoConsentimento();
  }

  Future<void> _depoisDoConsentimento() async {
    _privacidade =
        await ConsentInformation.instance
            .getPrivacyOptionsRequirementStatus() ==
        PrivacyOptionsRequirementStatus.required;
    _pode =
        await ConsentInformation.instance.canRequestAds() || _consultaFalhou;
    if (!_pode) return;
    if (!_iniciado) {
      _iniciado = true;
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(maxAdContentRating: MaxAdContentRating.t),
      );
      await MobileAds.instance.initialize();
    }
    _carregarRec();
    _carregarInt();
  }

  @override
  Future<void> mostrarPrivacidade() async {
    final feito = Completer<void>();
    await ConsentForm.showPrivacyOptionsForm((_) => feito.complete());
    await feito.future;
    await _depoisDoConsentimento();
  }

  static bool _novo(DateTime? em) =>
      em != null && DateTime.now().difference(em) < _validade;

  void _carregarRec() {
    if (!_pode || _carregandoRec != null) return;
    if (_rec != null) {
      if (_novo(_recEm)) return;
      _rec!.dispose();
      _rec = null;
    }
    final c = _carregandoRec = Completer<void>();
    RewardedAd.load(
      adUnitId: IdsAdMob.recompensado,
      request: _pedido,
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rec = ad;
          _recEm = DateTime.now();
          _carregandoRec = null;
          c.complete();
        },
        onAdFailedToLoad: (_) {
          _carregandoRec = null;
          c.complete();
        },
      ),
    );
  }

  void _carregarInt() {
    if (!_pode || _carregandoInt) return;
    if (_int != null) {
      if (_novo(_intEm)) return;
      _int!.dispose();
      _int = null;
    }
    _carregandoInt = true;
    InterstitialAd.load(
      adUnitId: IdsAdMob.intervalo,
      request: _pedido,
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _int = ad;
          _intEm = DateTime.now();
          _carregandoInt = false;
        },
        onAdFailedToLoad: (_) => _carregandoInt = false,
      ),
    );
  }

  @override
  Future<bool> recompensado(BuildContext context, String rotulo) async {
    _carregarRec();
    final c = _carregandoRec;
    if (c != null) await _esperar(context, c.future);
    final ad = _rec;
    if (ad == null) {
      if (context.mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(
              tr('Nenhum vídeo disponível agora. Tente de novo daqui a pouco.'),
            ),
          ),
        );
      }
      return false;
    }
    _rec = null;
    var ganhou = false;
    final fechou = Completer<bool>();
    void fim(RewardedAd ad) {
      ad.dispose();
      if (!fechou.isCompleted) fechou.complete(ganhou);
      _carregarRec();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: fim,
      onAdFailedToShowFullScreenContent: (ad, _) => fim(ad),
    );
    await ad.show(onUserEarnedReward: (_, _) => ganhou = true);
    return fechou.future;
  }

  Future<void> _esperar(BuildContext context, Future<void> carregando) async {
    final nav = Navigator.of(context);
    var aberto = true;
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => Center(
          child: Semantics(
            label: tr('Carregando vídeo'),
            child: const CircularProgressIndicator(),
          ),
        ),
      ).whenComplete(() => aberto = false),
    );
    await carregando.timeout(_esperaVideo, onTimeout: () {});
    if (aberto) nav.pop();
  }

  @override
  Future<bool> intervalo(BuildContext context) async {
    final ad = _int;
    if (ad == null || !_novo(_intEm)) {
      _carregarInt();
      return false;
    }
    _int = null;
    final fechou = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        fechou.complete(true);
        _carregarInt();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        fechou.complete(false);
        _carregarInt();
      },
    );
    await ad.show();
    return fechou.future;
  }
}
