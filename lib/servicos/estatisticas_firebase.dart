import 'dart:io';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';

import 'estatisticas.dart';
import 'firebase_config.dart';

/// Abre o Firebase num celular de verdade (o `flutter test` também se diz
/// Android). Uma falha aqui nunca para o jogo: ele segue sem estatísticas.
Future<DestinoEstatisticas?> criarFirebase() async {
  final opcoes = FirebaseConfig.atual;
  if (opcoes == null || !(Platform.isAndroid || Platform.isIOS)) return null;
  try {
    if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: opcoes);
    final a = FirebaseAnalytics.instance;
    // Só estatística: nada alimenta anúncios.
    await a.setConsent(
      adStorageConsentGranted: false,
      adUserDataConsentGranted: false,
      adPersonalizationSignalsConsentGranted: false,
      analyticsStorageConsentGranted: true,
    );
    return _Firebase(a);
  } catch (_) {
    return null;
  }
}

class _Firebase implements DestinoEstatisticas {
  _Firebase(this._a);
  final FirebaseAnalytics _a;

  @override
  void registrar(String nome, Map<String, Object> dados) =>
      _a.logEvent(name: nome, parameters: dados).ignore();

  @override
  Future<void> ligar(bool sim) async {
    try {
      await _a.setAnalyticsCollectionEnabled(sim);
    } catch (_) {}
  }
}
