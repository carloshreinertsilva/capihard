import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// O projeto CapiHard no Firebase (só as estatísticas), com um app por
/// plataforma. Os valores saem do `google-services.json` (Android) e do
/// `GoogleService-Info.plist` (iOS). São identificadores, não segredos: vão
/// dentro de qualquer app publicado. Vazios, o Firebase fica desligado.
abstract final class FirebaseConfig {
  static const _numero = '';
  static const _projeto = '';

  static const android = FirebaseOptions(
    apiKey: '',
    appId: '',
    messagingSenderId: _numero,
    projectId: _projeto,
  );

  static const ios = FirebaseOptions(
    apiKey: '',
    appId: '',
    messagingSenderId: _numero,
    projectId: _projeto,
    iosBundleId: 'com.capihard.app',
  );

  /// O app desta plataforma, ou nulo onde não há.
  static FirebaseOptions? get atual {
    final o = switch (defaultTargetPlatform) {
      TargetPlatform.android => android,
      TargetPlatform.iOS => ios,
      _ => null,
    };
    return o == null || o.appId.isEmpty ? null : o;
  }
}
