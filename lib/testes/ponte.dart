import 'dart:convert';

import 'ponte_stub.dart' if (dart.library.js_interop) 'ponte_web.dart';

/// Com --dart-define=TEST_BRIDGE=true o jogo se expõe aos testes do
/// navegador como `window.__ch`. Os botões são achados pelos rótulos de
/// acessibilidade; aqui fica o que o canvas esconde.
const kPonteDeTestes = bool.fromEnvironment('TEST_BRIDGE');

class PonteDeTestes {
  PonteDeTestes._();
  static final instancia = PonteDeTestes._();

  /// A tela que está na frente ('introducao', 'inicio', 'mundos', 'fases',
  /// 'partida', 'fimDoMundo', 'ajustes', 'loja', 'visuais').
  String tela = 'abertura';

  /// Estado extra de quem está na frente (a partida, por exemplo).
  Map<String, Object?> Function()? estadoExtra;

  /// Comandos de quem está na frente: nome -> ação com argumento.
  final comandos = <String, Object? Function(Object? arg)>{};

  /// Estado geral (progresso, anúncios, compras): preenchido pelo main.
  Map<String, Object?> Function()? estadoGeral;

  String estado() => jsonEncode({
    'tela': tela,
    ...?estadoGeral?.call(),
    ...?estadoExtra?.call(),
  });

  String comando(String nome, String argJson) {
    final f = comandos[nome];
    if (f == null) {
      return jsonEncode({'erro': 'sem comando $nome na tela $tela'});
    }
    return jsonEncode(f(argJson.isEmpty ? null : jsonDecode(argJson)));
  }

  void instalar() => instalarNoNavegador(this);
}
