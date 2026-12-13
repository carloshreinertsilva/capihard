import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// O projeto CapiHard no Firebase (só as estatísticas), com um app por
/// plataforma. Os valores saem do `google-services.json` (Android) e do
/// `GoogleService-Info.plist` (iOS). São identificadores, não segredos: vão
/// dentro de qualquer app publicado. Vazios, o Firebase fica desligado.
abstract final class FirebaseConfig {
  static const _numero = '420251090701';
  static const _projeto = 'capihard-2b1aa';

  static const android = FirebaseOptions(
    apiKey: 'AIzaSyD9MEkbcVvEb9jO1gnEx-IANXPkfVulBU8',
    appId: '1:420251090701:android:d208e1c845a4b99632fa44',
    messagingSenderId: _numero,
    projectId: _projeto,
  );

  static const ios = FirebaseOptions(
    apiKey: 'AIzaSyArvVrMijVlf0TuzpFHoiBqT80I-lpzDhE',
    appId: '1:420251090701:ios:03e518b6277a436b32fa44',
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
