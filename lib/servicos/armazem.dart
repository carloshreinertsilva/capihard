import 'package:shared_preferences/shared_preferences.dart';

import '../core/progresso.dart';

/// Guarda o [Progresso] no aparelho.
class Armazem {
  Armazem(this._prefs);
  final SharedPreferences _prefs;
  static const _chave = 'capihard.progresso';

  static Future<Armazem> abrir() async =>
      Armazem(await SharedPreferences.getInstance());

  Progresso ler() => Progresso.ler(_prefs.getString(_chave));
  Future<void> gravar(Progresso p) => _prefs.setString(_chave, p.codificar());
}
