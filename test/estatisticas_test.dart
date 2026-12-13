import 'dart:io';

import 'package:capihard/core/progresso.dart';
import 'package:capihard/servicos/estatisticas.dart';
import 'package:capihard/servicos/firebase_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(Estatisticas.reiniciar);

  test('o que aconteceu antes de o Firebase abrir não se perde', () async {
    final d = EstatisticasDeTeste();
    Estatisticas.evento('screen_open', {'screen': 'introducao'});
    expect(Estatisticas.existe, isFalse);
    await Estatisticas.iniciar(ligada: true, criar: () async => d);
    expect(Estatisticas.existe, isTrue);
    expect(d.ligada, isTrue);
    expect(d.eventos, [
      {'evento': 'screen_open', 'screen': 'introducao'},
    ]);
  });

  test('desligadas, nada é registrado; ligar vale na hora', () async {
    final d = EstatisticasDeTeste();
    Estatisticas.evento('antes');
    await Estatisticas.iniciar(ligada: false, criar: () async => d);
    Estatisticas.evento('durante');
    expect(d.ligada, isFalse);
    expect(d.eventos, isEmpty);
    await Estatisticas.ligar(true);
    Estatisticas.evento('depois');
    expect(d.eventos.single['evento'], 'depois');
  });

  test('sem Firebase o jogo segue', () async {
    await Estatisticas.iniciar(ligada: true, criar: () async => null);
    Estatisticas.evento('x');
    expect(Estatisticas.existe, isFalse);
  });

  test('categorias vão como texto, medidas como número', () {
    expect(
      Estatisticas.paraFirebase({
        'level': 12,
        'success': true,
        'mortes': 7,
        'fim': 'venceu',
      }),
      {'level': '12', 'success': '1', 'mortes': 7, 'fim': 'venceu'},
    );
  });

  test('a escolha do jogador fica salva', () {
    expect(Progresso().estatisticas, isTrue);
    final p = Progresso()..estatisticas = false;
    expect(Progresso.ler(p.codificar()).estatisticas, isFalse);
  });

  // Sem o google_app_id nos recursos, o Analytics do Android se desliga
  // sozinho, sem aviso (aconteceu no CapiBlocks até a 1.15.2).
  test('os recursos do Android batem com FirebaseConfig.android', () {
    final xml = File('android/app/src/main/res/values/firebase.xml')
        .readAsStringSync();
    String? valor(String nome) =>
        RegExp('<string name="$nome"[^>]*>([^<]*)</string>')
            .firstMatch(xml)?[1];
    const o = FirebaseConfig.android;
    expect(o.appId, isNotEmpty);
    expect(valor('google_app_id'), o.appId);
    expect(valor('google_api_key'), o.apiKey);
    expect(valor('gcm_defaultSenderId'), o.messagingSenderId);
    expect(valor('project_id'), o.projectId);
  });

  test('a coleta só começa quando o jogo liga', () {
    expect(
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
      matches(
        RegExp(
          r'android:name="firebase_analytics_collection_enabled"\s+'
          r'android:value="false"',
        ),
      ),
    );
    expect(
      File('ios/Runner/Info.plist').readAsStringSync(),
      matches(
        RegExp(r'<key>FIREBASE_ANALYTICS_COLLECTION_ENABLED</key>\s+<false/>'),
      ),
    );
  });
}
