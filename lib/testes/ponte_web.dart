import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'ponte.dart';

/// Publica `window.__ch` com estado() e comando(nome, argJson).
void instalarNoNavegador(PonteDeTestes p) {
  final api = JSObject();
  api['estado'] = (() => p.estado().toJS).toJS;
  api['comando'] = ((
    JSString nome,
    JSString? arg,
  ) => p.comando(nome.toDart, arg?.toDart ?? '').toJS).toJS;
  (web.window as JSObject)['__ch'] = api;
}
